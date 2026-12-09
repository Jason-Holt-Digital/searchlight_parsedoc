import '../models/parsed_document.dart';

/// Maps a [ParsedDocument] to one Searchlight record.
///
/// ```dart
/// final doc = await parseMarkdownString('# Ember\n\nA lance of heat.');
/// final record = const SearchlightDocumentRecordMapper().map(
///   id: 'ember',
///   document: doc,
/// );
/// // {id: ember, title: Ember, content: A lance of heat.,
/// //  sourcePath: null, format: markdown}
/// ```
class SearchlightDocumentRecordMapper {
  /// Creates a mapper.
  const SearchlightDocumentRecordMapper();

  /// Returns a record with the keys `id` ([id]), `title`, `content`
  /// ([ParsedDocument.bodyText]), `sourcePath` and `format` (`markdown` or
  /// `html`).
  ///
  /// `title` and `sourcePath` may be null; Searchlight skips null fields on
  /// insert.
  Map<String, Object?> map({
    required String id,
    required ParsedDocument document,
  }) {
    return <String, Object?>{
      'id': id,
      'title': document.title,
      'content': document.bodyText,
      'sourcePath': document.sourcePath,
      'format': document.format.name,
    };
  }
}

/// Maps each [ParsedBlock] of a [ParsedDocument] to its own Searchlight
/// record.
class SearchlightBlockRecordMapper {
  /// Creates a mapper.
  const SearchlightBlockRecordMapper();

  /// Returns one record per block, in block order, with the keys `id`
  /// (`'$documentId#<index>'`), `documentId` ([documentId]), `sourcePath`,
  /// `format`, `tag`, `content` (the block text), `path` and `attributes`.
  List<Map<String, Object?>> map({
    required String documentId,
    required ParsedDocument document,
  }) {
    return [
      for (final (index, block) in document.blocks.indexed)
        <String, Object?>{
          'id': '$documentId#$index',
          'documentId': documentId,
          'sourcePath': document.sourcePath,
          'format': document.format.name,
          'tag': block.tag,
          'content': block.text,
          'path': block.path,
          'attributes': block.attributes,
        },
    ];
  }
}
