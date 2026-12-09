import 'dart:io';

import 'package:glob/glob.dart';
import 'package:glob/list_local_fs.dart';
import 'package:searchlight/searchlight.dart';

import '../api/populate.dart';
import '../api/populate_options.dart';

/// Populates [db] from every file matching the `package:glob` [pattern].
///
/// Each file is read and passed to [populate], with its `fileType` taken
/// from the extension (case-insensitive). Files are read and inserted
/// concurrently, so insertion order across files is not fixed.
/// [PopulateOptions.basePath] is replaced with `'<file path>/'` for each
/// file; the other [options] apply as given.
///
/// Throws an [ArgumentError] when a matching file's extension is not
/// `.html` or `.md`, including `.htm` and `.markdown`, which
/// `parseLocalFile` accepts. Throws a [FileSystemException] when the
/// pattern matches a directory.
///
/// ```dart
/// await populateFromGlob(db, 'content/**.{md,html}');
/// ```
Future<void> populateFromGlob(
  Searchlight db,
  String pattern, {
  PopulateOptions options = const PopulateOptions(),
}) async {
  final files = <File>[];
  await for (final entity in Glob(pattern).list()) {
    files.add(File(entity.path));
  }

  await Future.wait([
    for (final file in files) _populateFromFile(db, file, options: options),
  ]);
}

Future<List<String>> _populateFromFile(
  Searchlight db,
  File file, {
  required PopulateOptions options,
}) async {
  final bytes = await file.readAsBytes();
  final fileType = _fileTypeFor(file.path);
  return populate(
    db,
    bytes,
    fileType,
    options: PopulateOptions(
      transformFn: options.transformFn,
      mergeStrategy: options.mergeStrategy,
      context: options.context,
      basePath: '${file.path}/',
    ),
  );
}

String _fileTypeFor(String path) {
  final extensionIndex = path.lastIndexOf('.');
  if (extensionIndex == -1) {
    throw ArgumentError.value(
      path,
      'path',
      'Supported file extensions are .html and .md.',
    );
  }

  final extension = path.substring(extensionIndex + 1).toLowerCase();
  return switch (extension) {
    'html' => 'html',
    'md' => 'md',
    _ => throw ArgumentError.value(
      path,
      'path',
      'Supported file extensions are .html and .md.',
    ),
  };
}
