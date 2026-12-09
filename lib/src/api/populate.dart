import 'dart:convert';

import 'package:html/parser.dart' as html_parser;
import 'package:markdown/markdown.dart' as markdown;
import 'package:searchlight/searchlight.dart';

import '../runtime/searchlight_population.dart';
import 'populate_options.dart';

/// The field types of a [DefaultSchemaElement]: `type`, `content` and
/// `path`, all strings.
///
/// This is a description, not a `Schema`. Build a `Schema` with a
/// `TypedField(SchemaType.string)` for each key to create a database that
/// [populate] can fill.
const defaultHtmlSchema = <String, String>{
  'type': 'string',
  'content': 'string',
  'path': 'string',
};

/// Parses [data] into flat records, one per text block.
///
/// [data] is a `String` or UTF-8 bytes (`List<int>`). [fileType] is exactly
/// `'html'` or `'md'`. HTML is parsed as a fragment, so paths start at
/// `root[...]`. Markdown is rendered to HTML inside `<html><body>`, so paths
/// start at `root[0].html[1].body[...]`. Text outside any element, comments
/// and whitespace-only text produce no records.
///
/// Throws an [ArgumentError] when [data] is another type or [fileType] is
/// another value, and a [FormatException] when the bytes are not valid
/// UTF-8.
///
/// ```dart
/// final records = await parseFile('<p>Hello</p>', 'html');
/// // [{type: p, content: Hello, path: root[0], properties: {}}]
/// ```
Future<List<DefaultSchemaElement>> parseFile(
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

/// Parses [data] like [parseFile] and inserts the records into [db] with
/// `Searchlight.insertMultiple`.
///
/// Returns the ids of the inserted documents in record order. [db] needs
/// string fields named `type`, `content` and `path`; see
/// [defaultHtmlSchema]. Throws what [parseFile] throws, and what
/// `insertMultiple` throws when a record does not fit the schema.
Future<List<String>> populate(
  Searchlight db,
  Object data,
  String fileType, {
  PopulateOptions options = const PopulateOptions(),
}) async {
  final records = await parseFile(data, fileType, options: options);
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
