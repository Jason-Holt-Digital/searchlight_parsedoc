import 'package:html/parser.dart' as html_parser;
import 'package:markdown/markdown.dart' as markdown;

import '../api/populate_options.dart';
import '../models/parsed_document.dart';
import '../runtime/searchlight_population.dart';

/// Parses Markdown into a [ParsedDocument].
///
/// The Markdown is rendered to HTML and parsed as a fragment, so paths
/// start at `root[...]`. The [ParsedDocument.title] is the text of the
/// first `h1` block, or null. Whitespace-only [source] returns a document
/// with no blocks.
///
/// ```dart
/// final doc = await parseMarkdownString('# Ember\n\nA lance of heat.');
/// print(doc.title); // Ember
/// print(doc.bodyText); // A lance of heat.
/// ```
Future<ParsedDocument> parseMarkdownString(
  String source, {
  PopulateOptions options = const PopulateOptions(),
}) async {
  if (source.trim().isEmpty) {
    return const ParsedDocument(format: ParsedFormat.markdown);
  }

  final fragment = html_parser.parseFragment(markdown.markdownToHtml(source));
  final blocks = parseBlocks(fragment.nodes, options);
  return ParsedDocument(
    format: ParsedFormat.markdown,
    title: findFirstBlockText(blocks, tag: 'h1'),
    blocks: blocks,
  );
}
