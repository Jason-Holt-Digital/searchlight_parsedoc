import 'dart:io';

import '../searchlight_parsedoc_base.dart';

/// Thrown by [parseLocalFile] when a path has no supported extension.
class UnsupportedParsedocFileTypeError extends Error {
  /// Creates an error for [path].
  UnsupportedParsedocFileTypeError(this.path);

  /// The path that was passed to [parseLocalFile].
  final String path;

  @override
  String toString() {
    return 'UnsupportedParsedocFileTypeError: unsupported file type for "$path".';
  }
}

/// Reads the file at [path] and parses it by its extension.
///
/// The extension is matched case-insensitively: `.md` and `.markdown` go to
/// [parseMarkdownFile], `.html` and `.htm` to [parseHtmlFile]. Throws an
/// [UnsupportedParsedocFileTypeError] for any other extension, and a
/// [FileSystemException] when the file cannot be read.
Future<ParsedDocument> parseLocalFile(
  String path, {
  PopulateOptions options = const PopulateOptions(),
}) async {
  final extension = _normalizedExtension(path);

  return switch (extension) {
    '.md' || '.markdown' => parseMarkdownFile(path, options: options),
    '.html' || '.htm' => parseHtmlFile(path, options: options),
    _ => throw UnsupportedParsedocFileTypeError(path),
  };
}

/// Reads the file at [path] as UTF-8 and parses it with
/// [parseMarkdownString].
///
/// The result's [ParsedDocument.sourcePath] is [path]. Throws a
/// [FileSystemException] when the file cannot be read.
Future<ParsedDocument> parseMarkdownFile(
  String path, {
  PopulateOptions options = const PopulateOptions(),
}) async {
  final source = await File(path).readAsString();
  final document = await parseMarkdownString(source, options: options);
  return ParsedDocument(
    format: document.format,
    sourcePath: path,
    title: document.title,
    blocks: document.blocks,
  );
}

/// Reads the file at [path] as UTF-8 and parses it with [parseHtmlString].
///
/// The result's [ParsedDocument.sourcePath] is [path]. Throws a
/// [FileSystemException] when the file cannot be read.
Future<ParsedDocument> parseHtmlFile(
  String path, {
  PopulateOptions options = const PopulateOptions(),
}) async {
  final source = await File(path).readAsString();
  final document = await parseHtmlString(source, options: options);
  return ParsedDocument(
    format: document.format,
    sourcePath: path,
    title: document.title,
    blocks: document.blocks,
  );
}

String _normalizedExtension(String path) {
  final dotIndex = path.lastIndexOf('.');
  if (dotIndex == -1) {
    return '';
  }

  return path.substring(dotIndex).toLowerCase();
}
