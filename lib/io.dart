/// File helpers that read Markdown and HTML from the local file system.
///
/// They need `dart:io`, so they are not available on the web. Use
/// `package:searchlight_parsedoc/searchlight_parsedoc.dart` to parse strings
/// on every platform.
library;

export 'src/io/file_parsers.dart';
export 'src/io/populate_from_glob.dart';
