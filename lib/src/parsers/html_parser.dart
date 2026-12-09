import 'package:html/parser.dart' as html_parser;

import '../api/populate_options.dart';
import '../models/parsed_document.dart';
import '../runtime/searchlight_population.dart';

/// Parses an HTML document into a [ParsedDocument].
///
/// The [ParsedDocument.title] is the `<title>` text with whitespace
/// collapsed, or null when it is missing or empty. Blocks come from the
/// whole document, so the `<title>` text is also a block tagged `title`.
/// Paths start at `root[0].html[...]`, or `root[1].html[...]` after a
/// doctype. Whitespace-only [source] returns a document with no blocks.
Future<ParsedDocument> parseHtmlString(
  String source, {
  PopulateOptions options = const PopulateOptions(),
}) async {
  if (source.trim().isEmpty) {
    return const ParsedDocument(format: ParsedFormat.html);
  }

  final document = html_parser.parse(source);
  final title = normalizeWhitespace(
    document.querySelector('title')?.text ?? '',
  );
  return ParsedDocument(
    format: ParsedFormat.html,
    title: title.isEmpty ? null : title,
    blocks: parseBlocks(document.nodes, options),
  );
}
