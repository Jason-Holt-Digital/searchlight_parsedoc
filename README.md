# Searchlight Parsedoc

[![Pub Version](https://img.shields.io/pub/v/searchlight_parsedoc)](https://pub.dev/packages/searchlight_parsedoc)
[![License: Apache 2.0](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](LICENSE)
[![Repository](https://img.shields.io/badge/repository-Jason--Holt--Digital%2Fsearchlight__parsedoc-24292f)](https://github.com/Jason-Holt-Digital/searchlight_parsedoc)
[![Publisher](https://img.shields.io/badge/publisher-jasonholtdigital.com-2b7cff)](https://pub.dev/publishers/jasonholtdigital.com)

`searchlight_parsedoc` turns HTML and Markdown into flat records or typed block
models ready to index with [`searchlight`](https://pub.dev/packages/searchlight)
`^0.3.0`. Use the flat helpers to populate a database in one call, or the typed
parsers to build a `ParsedDocument` and map it into your own schema.

## Pick the Right API

| Need | Use | Input / Extensions |
| --- | --- | --- |
| Populate a `Searchlight` database directly from HTML or Markdown | `populate`, `parseFile` | `String` or UTF-8 `List<int>`; `fileType` is `'html'` or `'md'` |
| Populate a `Searchlight` database from a folder of files | `populateFromGlob` | `.html` and `.md` files only |
| Extract a typed `ParsedDocument` (`title`, `plainText`, `bodyText`, `blocks`) or map into a custom schema | `parseMarkdownString`, `parseHtmlString`, `parseLocalFile`, `SearchlightDocumentRecordMapper`, `SearchlightBlockRecordMapper` | `String`, or `.md`, `.markdown`, `.html`, `.htm` via `parseLocalFile` |

**Platform support:** `package:searchlight_parsedoc/searchlight_parsedoc.dart`
works on every Dart platform, including the web. The file helpers
(`populateFromGlob`, `parseLocalFile`, `parseMarkdownFile`, `parseHtmlFile`)
and `UnsupportedParsedocFileTypeError` need `dart:io` and live in
`package:searchlight_parsedoc/io.dart`.

## Installation

Requires Dart `^3.11.4` and `searchlight` `^0.3.0`.

```bash
dart pub add searchlight searchlight_parsedoc

# or in a Flutter app
flutter pub add searchlight searchlight_parsedoc
```

## Quick Start

Create a `Searchlight` database with `type`, `content`, and `path` string
fields, populate it from Markdown or HTML, and search with `Query.parse`:

```dart
import 'package:searchlight/searchlight.dart';
import 'package:searchlight_parsedoc/searchlight_parsedoc.dart';

Future<void> main() async {
  final db = Searchlight.create(
    stemming: true,
    useDefaultStopWords: true,
    schema: Schema({
      'type': const TypedField(SchemaType.string),
      'content': const TypedField(SchemaType.string),
      'path': const TypedField(SchemaType.string),
    }),
  );

  final ids = await populate(
    db,
    '# Ember Lance\n\nA focused lance of heat.',
    'md',
  );

  final result = db.search(
    query: Query.parse('ember'),
    properties: const ['content'],
  );

  print('Inserted ${ids.length} records, matched ${result.count}');
  await db.dispose();
}
```

A few defaults to know up front:

- **`defaultHtmlSchema`** is a `const Map<String, String>`
  (`{'type': 'string', 'content': 'string', 'path': 'string'}`) describing the
  minimal fields for `populate`. Pass a `Schema` of `TypedField` entries to
  `Searchlight.create`, not `defaultHtmlSchema` directly.
- **Stemming and stop words:** `Searchlight.create` defaults to `stemming: false`
  and no stop words. Pass `stemming: true, useDefaultStopWords: true` to enable
  English stemming and stop-word filtering (matching `Query.parse` and
  `DiskCollection.open` defaults).
- **Highlighting matches:** `Searchlight.search` returns UTF-16 `hit.matches`
  ranges directly on each hit. Pair with
  [`searchlight_highlight`](https://pub.dev/packages/searchlight_highlight) if
  you also want trimmed excerpts or HTML `<mark>` output.

## Flat Records (`parseFile`, `populate`, `populateFromGlob`)

### `parseFile` and `populate`

Use `parseFile` to inspect extracted records without inserting them, or
`populate` to parse and call `db.insertMultiple` in one step (returning the
assigned `List<String>` document IDs).

```dart
import 'package:searchlight_parsedoc/searchlight_parsedoc.dart';

Future<void> main() async {
  final records = await parseFile(
    '<div><p>First</p><p>Second</p></div>',
    'html',
  );

  print(records);
}
```

Each returned `DefaultSchemaElement` (`Map<String, Object?>`) has this shape:

```text
{
  'type': 'p',
  'content': 'First Second',
  'path': 'root[0].div[0]',
  'properties': <String, Object?>{},
}
```

- **`type`:** parent HTML tag name (`'p'`, `'h1'`, `'li'`, ...).
- **`content`:** text with whitespace runs collapsed to single spaces and
  trimmed.
- **`path`:** parent DOM path, prefixed with `PopulateOptions.basePath` when
  set.
- **`properties`:** element attributes merged with any `additionalProperties`
  from `transformFn`. Searchlight stores undeclared keys on the `Document`, so
  `properties` does not need to be in your `Schema` unless you want Searchlight
  to index or filter nested keys inside it.

Input contracts and failure modes:

- **`data`:** accepts `String` or UTF-8 `List<int>`. Any other type throws
  `ArgumentError`; invalid UTF-8 bytes throw `FormatException`.
- **`fileType`:** accepts exact lowercase `'html'` or `'md'`. Any other value
  (including `'markdown'`, `'htm'`, or uppercase `'HTML'`) throws
  `ArgumentError`.
- **Skipped nodes:** whitespace-only text nodes, HTML comments, and bare
  top-level text without an enclosing HTML element (in `'html'` mode) produce
  no records.

### Merge Strategies (`MergeStrategy`)

Control sibling merging with `PopulateOptions(mergeStrategy: ...)` (or
`ParseOptions(mergeStrategy: ...)`). Default: `MergeStrategy.merge`.

- **`MergeStrategy.merge`** (default): combines consecutive records that share
  the same tag (`type`) and parent path prefix (everything before the last
  `[index]`). Joins `content` with a single space, keeps the first record's
  `path`, and merges `properties` with earlier keys winning on collision.
- **`MergeStrategy.split`:** emits one record per text node without merging.
- **`MergeStrategy.both`:** emits every individual split record plus a
  cumulative merged companion record. Two consecutive sibling `<p>` elements
  emit 3 records (first, second, merged); a single unmerged element emits 2
  identical records.

### Transforming Nodes (`TransformFn` and `NodeContent`)

Pass `transformFn`, `context`, and `basePath` through `PopulateOptions`:

```dart
import 'package:searchlight/searchlight.dart';
import 'package:searchlight_parsedoc/searchlight_parsedoc.dart';

Future<List<String>> populateSection(Searchlight db) {
  final options = PopulateOptions(
    mergeStrategy: MergeStrategy.split,
    basePath: 'guides/intro.html/',
    context: const {'section': 'intro'},
    transformFn: (node, context) {
      return node.copyWith(
        additionalProperties: {'section': context['section']},
      );
    },
  );

  return populate(
    db,
    '<p>First</p><p>Second</p>',
    'html',
    options: options,
  );
}
```

`TransformFn` has signature
`NodeContent Function(NodeContent node, PopulateFnContext context)`, where
`PopulateFnContext` is `Map<String, Object?>`. It runs top-down on every HTML
element, receiving a shallow copy of `PopulateOptions.context` per top-level
node: adding or replacing keys does not change `options.context`, but nested
values such as lists and maps are shared, so mutating them affects later
nodes.

`NodeContent` fields (all supported in `copyWith`):

- **`tag` (`String`):** element tag name.
- **`raw` (`String`):** element `outerHtml`.
- **`content` (`String`):** whitespace-normalized element text.
- **`properties` (`Map<String, Object?>?`):** element attributes.
- **`additionalProperties` (`Map<String, Object?>?`):** extra keys merged into
  the record's `properties` map (overriding colliding keys in `properties`).

How edits in `transformFn` behave:

- **Changing `raw`:** re-parses `raw` as an HTML fragment. If its first node is
  an element, that element replaces the current one with `additionalProperties`
  merged onto its attributes; otherwise a synthetic element is created with
  `tag`, `properties`, `additionalProperties`, and a single text child from
  `content`.
- **Changing `content` (without changing `raw`):** replaces the element's
  children with one text node containing the new `content` and stops descending
  into original child elements.
- **Changing `tag`, `properties`, or `additionalProperties` (without changing
  `raw` or `content`):** continues traversing original children with the
  updated metadata.

### Populating From a Glob (`populateFromGlob`)

`populateFromGlob` lists files matching a `package:glob` pattern, reads them
concurrently, and inserts every file's records into `db`:

```dart
import 'package:searchlight/searchlight.dart';
import 'package:searchlight_parsedoc/io.dart';

Future<void> main() async {
  final db = Searchlight.create(
    schema: Schema({
      'type': const TypedField(SchemaType.string),
      'content': const TypedField(SchemaType.string),
      'path': const TypedField(SchemaType.string),
    }),
  );

  await populateFromGlob(db, 'content/**.{md,html}');
  await db.dispose();
}
```

Watch out for two contracts on `populateFromGlob`:

- **Extensions:** `fileType` is inferred case-insensitively from the file
  extension, and only `.md` and `.html` are supported. Any other matched file
  (including `.markdown`, `.htm`, or extensionless files) throws
  `ArgumentError`, and matching a directory throws `FileSystemException`. Scope
  your pattern to `.md` and `.html` files instead of `*` when a folder may
  contain other files or subdirectories.
- **`basePath` override:** `populateFromGlob` sets each file's `basePath` to
  `'${file.path}/'`, overriding any `basePath` passed in `options`.
  `transformFn`, `mergeStrategy`, and `context` from `options` still apply.

## Typed Document Parsing and Record Mappers

Use the typed parser API when you want a `ParsedDocument` with an extracted
`title`, `plainText`, and `bodyText`, need `.markdown` or `.htm` file
extensions, or want to index one record per document (or per block) in your own
Searchlight schema.

```dart
import 'package:searchlight/searchlight.dart';
import 'package:searchlight_parsedoc/searchlight_parsedoc.dart';

Future<void> main() async {
  final doc = await parseMarkdownString(
    '# Ember Lance\n\nA focused lance of heat.',
  );

  final record = const SearchlightDocumentRecordMapper().map(
    id: 'ember-lance',
    document: doc,
  );

  final db = Searchlight.create(
    stemming: true,
    useDefaultStopWords: true,
    schema: Schema({
      'title': const TypedField(SchemaType.string),
      'content': const TypedField(SchemaType.string),
      'sourcePath': const TypedField(SchemaType.string),
      'format': const TypedField(SchemaType.enumType),
    }),
  );

  db.insert(record);

  final result = db.search(
    query: Query.parse('heat'),
    properties: const ['title', 'content'],
  );
  print(result.hits.single.document.getString('title')); // Ember Lance

  await db.dispose();
}
```

### Parsers

All parsers accept an optional `ParseOptions` (default `const ParseOptions()`)
and return `Future<ParsedDocument>`.

- **`parseMarkdownString(String source, {ParseOptions options})`:** renders
  Markdown to HTML, extracts blocks, and sets `title` to the first non-empty
  `h1` block (or `null`). Empty or whitespace-only input returns an empty
  `ParsedDocument`.
- **`parseHtmlString(String source, {ParseOptions options})`:** parses a full
  HTML document, extracts blocks, and sets `title` to the normalized `<title>`
  text (or `null`). Empty or whitespace-only input returns an empty
  `ParsedDocument`.
The file parsers below are in `package:searchlight_parsedoc/io.dart`.

- **`parseMarkdownFile(String path, {ParseOptions options})`** and
  **`parseHtmlFile(String path, {ParseOptions options})`:** read the file from
  disk and populate `ParsedDocument.sourcePath` with `path`.
- **`parseLocalFile(String path, {ParseOptions options})`:** dispatches by
  case-insensitive file extension: `.md` and `.markdown` call
  `parseMarkdownFile`; `.html` and `.htm` call `parseHtmlFile`. Any other
  extension throws `UnsupportedParsedocFileTypeError` (exposing `.path`).

### Models and `ParseOptions`

- **`ParsedDocument`:** `format` (`ParsedFormat.markdown` or
  `ParsedFormat.html`), `sourcePath` (`String?`), `title` (`String?`), `blocks`
  (`List<ParsedBlock>`), `plainText` (all non-empty block texts joined by `' '`,
  falling back to `title`), and `bodyText` (same as `plainText`, skipping the
  first `h1` block whose text equals `title`).
- **`ParsedBlock`:** `tag` (`String`), `text` (`String`), `path` (`String`),
  `attributes` (`Map<String, String>`), plus `copyWith`.
- **`ParseOptions`:** `mergeStrategy` (default `MergeStrategy.merge`),
  `transform` (`ParsedocTransform?`), and `context`
  (`ParsedocTransformContext`, alias for `Map<String, Object?>`, default
  `const {}`).
- **`ParsedocTransform` / `ParsedNode`:** signature
  `ParsedNode Function(ParsedNode node, ParsedocTransformContext context)`.
  `ParsedNode` exposes `tag`, `text`, `rawMarkup`, `attributes`
  (`Map<String, String>`), and `copyWith`. Changing `rawMarkup` re-parses and
  visits the replacement fragment; changing `tag`, `text`, or `attributes`
  without changing `rawMarkup` emits one `ParsedBlock` for that element instead
  of descending into its children.

### Record Mappers

- **`SearchlightDocumentRecordMapper().map(id: ..., document: ...)`** returns
  one `Map<String, Object?>` with keys `id`, `title`, `content`
  (`document.bodyText`), `sourcePath`, and `format` (`'markdown'` or `'html'`).
- **`SearchlightBlockRecordMapper().map(documentId: ..., document: ...)`**
  returns a `List<Map<String, Object?>>`, one per `ParsedBlock`, with keys `id`
  (`'$documentId#$index'`), `documentId`, `sourcePath`, `format`, `tag`,
  `content` (`block.text`), `path`, and `attributes`.

`title` and `sourcePath` are `null` when unavailable (for example,
`parseMarkdownString` leaves `sourcePath` as `null`). Searchlight skips `null`
fields on insert; read nullable fields back with `document.tryGetString(...)`.

## Upgrading from 0.2.x to 0.3.0

`searchlight_parsedoc` `0.3.0` requires `searchlight` `^0.3.0`. Its own parsing
and population APIs are unchanged, so only your Searchlight usage needs updates:

- Replace `db.search(term: '...')` calls with
  `db.search(query: Query.parse('...'))`. Searchlight `0.3.0` also removes the
  `exact`, `tolerance` and `threshold` parameters, fuzzy matching, and
  `SearchMode`; quote words in the query to match them whole.
- Rebuild persisted indexes saved by Searchlight `0.2.x` from source documents,
  because `searchlight` `0.3.0` updates tokenization and cannot restore `0.2.x`
  snapshots.

## Example App

[`example/`](example/README.md) contains a Flutter desktop app (configured for
macOS, with desktop folder loading for macOS, Windows, and Linux) that picks a
folder of `.md` and `.html` files, populates a `Searchlight` database using
`defaultHtmlSchema`, `populate`, and `parseFile`, searches with `Query.parse`,
and previews Markdown or raw source beside each record's extracted `path`.

## License

Apache License 2.0. See [LICENSE](LICENSE).

Searchlight Parsedoc is an independent pure Dart package for the Searchlight
ecosystem. It was inspired by Orama's parsedoc plugin and is not affiliated
with or endorsed by the Orama project.
