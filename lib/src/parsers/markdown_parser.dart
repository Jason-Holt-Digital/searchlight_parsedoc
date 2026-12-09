import 'package:html/parser.dart' as html_parser;
import 'package:markdown/markdown.dart' as markdown;

import '../api/populate_options.dart';
import '../models/parsed_document.dart';
import '../runtime/searchlight_population.dart';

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
