import 'package:html/parser.dart' as html_parser;

import '../api/populate_options.dart';
import '../models/parsed_document.dart';
import '../runtime/searchlight_population.dart';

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
