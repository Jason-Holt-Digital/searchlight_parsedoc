import 'dart:convert';

import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:markdown/markdown.dart' as markdown;
import 'package:searchlight/searchlight.dart';

import '../api/populate_options.dart';
import '../models/merge_strategy.dart';
import '../models/parsed_document.dart';

/// The text blocks of [nodes]: one per run of text, tagged with the
/// element that holds it, after [PopulateOptions.transformFn] and merged
/// by [PopulateOptions.mergeStrategy]. Paths start at
/// `${basePath}root[i]`.
List<ParsedBlock> parseBlocks(Iterable<Node> nodes, PopulateOptions options) {
  final blocks = <ParsedBlock>[];
  for (final (index, node) in nodes.indexed) {
    final converted = _toVisitedNode(node);
    if (converted == null) continue;
    _visitNode(
      converted,
      parent: null,
      path: '${options.basePath ?? ''}root[$index]',
      blocks: blocks,
      options: options,
      context: Map<String, Object?>.from(options.context),
    );
  }
  return blocks;
}

/// The text of the first block tagged [tag] that has text, or null.
String? findFirstBlockText(List<ParsedBlock> blocks, {required String tag}) {
  for (final block in blocks) {
    if (block.tag == tag && block.text.isNotEmpty) return block.text;
  }
  return null;
}

/// [value] with each run of whitespace made one space, trimmed.
String normalizeWhitespace(String value) =>
    value.replaceAll(RegExp(r'\s+'), ' ').trim();

/// The implementation of `parseFile`.
Future<List<DefaultSchemaElement>> parseParsedocData(
  Object data,
  String fileType, {
  PopulateOptions options = const PopulateOptions(),
}) async {
  final source = _coerceSource(data);
  final nodes = switch (fileType) {
    'html' => html_parser.parseFragment(source).nodes,
    'md' =>
      html_parser
          .parse(
            '<html><head></head><body>'
            '${markdown.markdownToHtml(source)}</body></html>',
          )
          .nodes,
    _ => throw ArgumentError.value(
      fileType,
      'fileType',
      'Supported values are "html" and "md".',
    ),
  };
  return [
    for (final block in parseBlocks(nodes, options))
      {
        'type': block.tag,
        'content': block.text,
        'path': block.path,
        'properties': block.attributes,
      },
  ];
}

/// The implementation of `populate`.
Future<List<String>> populateSearchlight(
  Searchlight db,
  Object data,
  String fileType, {
  PopulateOptions options = const PopulateOptions(),
}) async {
  final records = await parseParsedocData(data, fileType, options: options);
  return db.insertMultiple(records);
}

String _coerceSource(Object data) {
  if (data is String) return data;
  if (data is List<int>) return utf8.decode(data);
  throw ArgumentError.value(
    data,
    'data',
    'Supported values are String and List<int>.',
  );
}

void _visitNode(
  _VisitedNode node, {
  required _VisitedElement? parent,
  required String path,
  required List<ParsedBlock> blocks,
  required PopulateOptions options,
  required PopulateFnContext context,
}) {
  switch (node) {
    case _VisitedText(:final text):
      final normalized = normalizeWhitespace(text);
      if (normalized.isEmpty || parent == null) return;
      _addBlock(
        ParsedBlock(
          tag: parent.tag,
          text: normalized,
          path: path,
          attributes: parent.properties,
        ),
        blocks,
        options.mergeStrategy,
      );
    case _VisitedElement():
      final transformed = options.transformFn == null
          ? node
          : _applyTransform(node, options.transformFn!, context);
      for (final (index, child) in transformed.children.indexed) {
        _visitNode(
          child,
          parent: transformed,
          // Text takes its element's path; it is not a numbered step.
          path: child is _VisitedText
              ? path
              : '$path.${transformed.tag}[$index]',
          blocks: blocks,
          options: options,
          context: context,
        );
      }
  }
}

_VisitedElement _applyTransform(
  _VisitedElement node,
  TransformFn transformFn,
  PopulateFnContext context,
) {
  final prepared = NodeContent(
    tag: node.tag,
    raw: node.raw,
    content: node.content,
    properties: node.properties,
  );
  final transformed = transformFn(prepared, context);

  if (transformed.raw != prepared.raw) {
    final fragment = html_parser.parseFragment(transformed.raw);
    final replacement = fragment.nodes.isEmpty
        ? null
        : _toVisitedNode(fragment.nodes.first);
    final additionalProperties = transformed.additionalProperties;

    if (replacement case _VisitedElement()) {
      return replacement.copyWith(
        properties: {...replacement.properties, ...?additionalProperties},
      );
    }

    return _VisitedElement(
      tag: transformed.tag,
      raw: transformed.raw,
      content: transformed.content,
      properties: {...?transformed.properties, ...?additionalProperties},
      children: [_VisitedText(transformed.content)],
    );
  }

  final contentChanged = transformed.content != prepared.content;
  return _VisitedElement(
    tag: transformed.tag,
    raw: transformed.raw,
    content: transformed.content,
    properties: {
      ...?transformed.properties,
      ...?transformed.additionalProperties,
    },
    children: contentChanged
        ? [_VisitedText(transformed.content)]
        : node.children,
  );
}

// Merges [block] into the last block when both have the same tag and the
// same path up to its last index, as [MergeStrategy] describes.
void _addBlock(
  ParsedBlock block,
  List<ParsedBlock> blocks,
  MergeStrategy mergeStrategy,
) {
  final mergeable =
      blocks.isNotEmpty &&
      blocks.last.tag == block.tag &&
      _pathWithoutLastIndex(blocks.last.path) ==
          _pathWithoutLastIndex(block.path);
  switch (mergeStrategy) {
    case MergeStrategy.split:
      blocks.add(block);
    case MergeStrategy.merge when !mergeable:
      blocks.add(block);
    case MergeStrategy.merge:
      blocks.last = _combine(blocks.last, block);
    case MergeStrategy.both when !mergeable:
      blocks
        ..add(block)
        ..add(block.copyWith());
    case MergeStrategy.both:
      blocks
        ..insert(blocks.length - 1, block)
        ..last = _combine(blocks.last, block);
  }
}

ParsedBlock _combine(ParsedBlock last, ParsedBlock next) => ParsedBlock(
  tag: last.tag,
  text: '${last.text} ${next.text}'.trim(),
  path: last.path,
  attributes: {...next.attributes, ...last.attributes},
);

String _pathWithoutLastIndex(String path) {
  final bracketIndex = path.lastIndexOf('[');
  return bracketIndex == -1 ? path : path.substring(0, bracketIndex);
}

_VisitedNode? _toVisitedNode(Node node) {
  if (node is Text) return _VisitedText(node.text);
  if (node is! Element) return null;
  return _VisitedElement(
    tag: node.localName ?? 'element',
    raw: node.outerHtml,
    content: normalizeWhitespace(node.text),
    properties: {
      for (final entry in node.attributes.entries)
        entry.key.toString(): entry.value,
    },
    children: [for (final child in node.nodes) ?_toVisitedNode(child)],
  );
}

sealed class _VisitedNode {
  const _VisitedNode();
}

final class _VisitedText extends _VisitedNode {
  const _VisitedText(this.text);

  final String text;
}

final class _VisitedElement extends _VisitedNode {
  const _VisitedElement({
    required this.tag,
    required this.raw,
    required this.content,
    required this.properties,
    required this.children,
  });

  final String tag;
  final String raw;
  final String content;
  final Map<String, Object?> properties;
  final List<_VisitedNode> children;

  _VisitedElement copyWith({Map<String, Object?>? properties}) =>
      _VisitedElement(
        tag: tag,
        raw: raw,
        content: content,
        properties: properties ?? this.properties,
        children: children,
      );
}
