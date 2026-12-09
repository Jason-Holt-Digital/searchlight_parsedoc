/// Parses HTML and Markdown into records and typed documents for
/// [Searchlight](https://pub.dev/packages/searchlight).
///
/// Two APIs share one parsing pipeline, configured by [PopulateOptions]:
///
/// * Flat records: [parseFile] returns one map per text block, and
///   [populate] inserts those maps into a `Searchlight` database.
/// * Typed documents: [parseMarkdownString] and [parseHtmlString] return a
///   [ParsedDocument], which [SearchlightDocumentRecordMapper] and
///   [SearchlightBlockRecordMapper] turn into records for your own schema.
///
/// This library does not import `dart:io` and works on every platform,
/// including the web. The file helpers live in
/// `package:searchlight_parsedoc/io.dart`.
library;

import 'src/searchlight_parsedoc_base.dart';

export 'src/searchlight_parsedoc_base.dart';
