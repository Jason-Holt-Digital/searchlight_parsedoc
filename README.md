# Searchlight Parsedoc

[![Pub Version](https://img.shields.io/pub/v/searchlight_parsedoc)](https://pub.dev/packages/searchlight_parsedoc)
[![License: Apache 2.0](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](LICENSE)
[![Repository](https://img.shields.io/badge/repository-Jason--Holt--Digital%2Fsearchlight__parsedoc-24292f)](https://github.com/Jason-Holt-Digital/searchlight_parsedoc)
[![Publisher](https://img.shields.io/badge/publisher-jasonholtdigital.com-2b7cff)](https://pub.dev/publishers/jasonholtdigital.com)

`searchlight_parsedoc` turns HTML and Markdown into flat records or typed block
models ready to index with [`searchlight`](https://pub.dev/packages/searchlight)
`^0.4.0`. Use the flat helpers to populate a database in one call, or use the
typed parsers to build a `ParsedDocument` and map it into your own schema. Both
APIs run through one parsing pipeline and share one options type,
`PopulateOptions`.

## Pick the Right API

| Need | API | Library | Input / Extensions |
| --- | --- | --- | --- |
| Populate a `Searchlight` database directly from HTML or Markdown | `populate`, `parseFile` | `searchlight_parsedoc.dart` | `String` or UTF-8 `List<int>`; `fileType` is `'html'` or `'md'` |
| Populate a `Searchlight` database from a folder of files | `populateFromGlob` | `io.dart` | `.html` and `.md` files only |
| Extract a typed `ParsedDocument` (`title`, `plainText`, `bodyText`, `blocks`) or map into a custom schema | `parseMarkdownString`, `parseHtmlString`, `SearchlightDocumentRecordMapper`, `SearchlightBlockRecordMapper` | `searchlight_parsedoc.dart` | `String` |
| Read local Markdown or HTML files into a `ParsedDocument` | `parseLocalFile`, `parseMarkdownFile`, `parseHtmlFile`, `UnsupportedParsedocFileTypeError` | `io.dart` | `.md`, `.markdown`, `.html`, `.htm` via `parseLocalFile` |

`package:searchlight_parsedoc/searchlight_parsedoc.dart` does not import
`dart:io` and works on every Dart platform, including the web. The file helpers
(`populateFromGlob`, `parseLocalFile`, `parseMarkdownFile`, `parseHtmlFile`, and
`UnsupportedParsedocFileTypeError`) require `dart:io` and live in
`package:searchlight_parsedoc/io.dart`.

## Installation

Requires Dart `^3.11.4` and `searchlight` `^0.4.0`. Add both packages to
`pubspec.yaml`.

```yaml
dependencies:
  searchlight: ^0.4.0
  searchlight_parsedoc: ^0.4.0
```

You can also add them from the command line.

```bash
dart pub add searchlight searchlight_parsedoc

# or in a Flutter app
flutter pub add searchlight searchlight_parsedoc
```

## Quick Start

Create a `Searchlight` database with `type`, `content`, and `path` string
fields, populate it from Markdown or HTML, and search with `Query.parse`.

```dart
import 'package:searchlight/searchlight.dart';
import 'package:searchlight_parsedoc/searchlight_parsedoc.dart';

Future<void> main() async {
  final db = Searchlight.create(
    tokenizer: Tokenizer(stemming: true, useDefaultStopWords: true),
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
  // Inserted 2 records, matched 1
}
```

Three defaults apply when setting up an index.

- **`defaultHtmlSchema`.** A `const Map<String, String>`
  (`{'type': 'string', 'content': 'string', 'path': 'string'}`) describing the
  minimal fields for `populate`. Pass a `Schema` of `TypedField` entries to
  `Searchlight.create`, rather than `defaultHtmlSchema` directly.
- **Stemming and stop words.** `Searchlight.create` defaults to `Tokenizer()`
  (English with `stemming: false` and no stop words). Pass
  `tokenizer: Tokenizer(stemming: true, useDefaultStopWords: true)` to enable
  English stemming and stop-word filtering, matching `Query.parse` and
  `DiskCollection.open` defaults.
- **Highlighting matches.** `Searchlight.search` returns UTF-16 `hit.matches`
  ranges directly on each hit. Pair with
  [`searchlight_highlight`](https://pub.dev/packages/searchlight_highlight)
  `^0.4.0` when you also want trimmed excerpts or HTML `<mark>` output.

## Flat Records (`parseFile`, `populate`, `populateFromGlob`)

### `parseFile` and `populate`

Use `parseFile` to inspect extracted records without inserting them. Use
`populate` to parse and call `db.insertMultiple` in one step, returning the
assigned `List<String>` document IDs. Both functions accept an optional
`PopulateOptions`.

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

Each returned `DefaultSchemaElement` (`Map<String, Object?>`) has this JSON
shape.

```json
{
  "type": "p",
  "content": "First Second",
  "path": "root[0].div[0]",
  "properties": {}
}
```

- **`type`.** Parent HTML tag name (`'p'`, `'h1'`, `'li'`, ...).
- **`content`.** Text with whitespace runs collapsed to single spaces and
  trimmed.
- **`path`.** Parent DOM path, prefixed with `PopulateOptions.basePath` when
  set.
- **`properties`.** Element attributes merged with any `additionalProperties`
  from `transformFn`. Searchlight stores undeclared keys on the `Document`, so
  `properties` does not need to be in your `Schema` unless you want Searchlight
  to index or filter nested keys inside it.

Input contracts and failure modes apply to both `parseFile` and `populate`.

- **`data`.** Accepts `String` or UTF-8 `List<int>`. Any other type throws
  `ArgumentError`. Invalid UTF-8 bytes throw `FormatException`.
- **`fileType`.** Accepts exact lowercase `'html'` or `'md'`. Any other value
  (including `'markdown'`, `'htm'`, or uppercase `'HTML'`) throws
  `ArgumentError`.
- **DOM wrapper.** `'html'` parses input as an HTML fragment, so paths start at
  `root[...]`. `'md'` renders Markdown to HTML inside
  `<html><head></head><body>...</body></html>`, so paths start at
  `root[0].html[1].body[...]`.
- **Skipped nodes.** Whitespace-only text nodes, HTML comments, and bare
  top-level text without an enclosing HTML element (in `'html'` mode) produce
  no records.

### Populating From a Glob (`populateFromGlob`)

`populateFromGlob` lives in `package:searchlight_parsedoc/io.dart`. It lists
files matching a `package:glob` pattern, reads them concurrently, and inserts
every file's records into `db`.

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
}
```

Two contracts apply to `populateFromGlob`.

- **Extensions.** `fileType` is inferred case-insensitively from the file
  extension, and only `.md` and `.html` are supported. Any other matched file
  (including `.markdown`, `.htm`, or extensionless files) throws
  `ArgumentError`. Matching a directory throws `FileSystemException`. Scope
  your pattern to `.md` and `.html` files instead of `*` when a folder may
  contain other files or subdirectories.
- **`basePath` override.** `populateFromGlob` sets each file's `basePath` to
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
    tokenizer: Tokenizer(stemming: true, useDefaultStopWords: true),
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
  print(result.hits.single.document.getString('title'));
  // Ember Lance
}
```

### Parsers

All parsers accept an optional `PopulateOptions` (default
`const PopulateOptions()`) and return `Future<ParsedDocument>`.

- **`parseMarkdownString(String source, {PopulateOptions options})`.** Renders
  Markdown to HTML, extracts blocks through the shared pipeline, and sets
  `title` to the first non-empty `h1` block (or `null`). Empty or
  whitespace-only input returns an empty `ParsedDocument`.
- **`parseHtmlString(String source, {PopulateOptions options})`.** Parses a full
  HTML document, extracts blocks through the shared pipeline, and sets `title`
  to the normalized `<title>` text (or `null`). Empty or whitespace-only input
  returns an empty `ParsedDocument`.
- **`parseMarkdownFile(String path, {PopulateOptions options})` and
  `parseHtmlFile(String path, {PopulateOptions options})` (`io.dart`).** Read
  the file from disk and set `ParsedDocument.sourcePath` to `path`.
- **`parseLocalFile(String path, {PopulateOptions options})` (`io.dart`).**
  Dispatches by case-insensitive file extension. `.md` and `.markdown` call
  `parseMarkdownFile`. `.html` and `.htm` call `parseHtmlFile`. Any other
  extension throws `UnsupportedParsedocFileTypeError` (also exported from
  `io.dart`, exposing `.path`).

### Models

- **`ParsedDocument`.** Holds `format` (`ParsedFormat.markdown` or
  `ParsedFormat.html`), `sourcePath` (`String?`), `title` (`String?`), `blocks`
  (`List<ParsedBlock>`), `plainText` (all non-empty block texts joined by `' '`,
  falling back to `title`), and `bodyText` (same as `plainText`, skipping the
  first `h1` block whose text equals `title`).
- **`ParsedBlock`.** Holds `tag` (`String`), `text` (`String`), `path`
  (`String`), and `attributes` (`Map<String, Object?>`), plus `copyWith`.
  `attributes` stores HTML element attributes merged with any
  `additionalProperties` returned by `transformFn`. Block paths are prefixed by
  `PopulateOptions.basePath` when set, and skip HTML comments when numbering an
  element's children.

### Record Mappers

- **`SearchlightDocumentRecordMapper().map(id: ..., document: ...)`.** Returns
  one `Map<String, Object?>` with keys `id`, `title`, `content`
  (`document.bodyText`), `sourcePath`, and `format` (`'markdown'` or `'html'`).
- **`SearchlightBlockRecordMapper().map(documentId: ..., document: ...)`.**
  Returns a `List<Map<String, Object?>>`, one per `ParsedBlock`, with keys `id`
  (`'$documentId#$index'`), `documentId`, `sourcePath`, `format`, `tag`,
  `content` (`block.text`), `path`, and `attributes`.

`title` and `sourcePath` are `null` when unavailable (for example,
`parseMarkdownString` leaves `sourcePath` as `null`). Searchlight skips `null`
fields on insert. Read nullable fields back with `document.tryGetString(...)`.

## Pipeline Options (`PopulateOptions`)

Flat helpers (`parseFile`, `populate`, `populateFromGlob`) and typed parsers
(`parseMarkdownString`, `parseHtmlString`, `parseLocalFile`,
`parseMarkdownFile`, `parseHtmlFile`) share one pipeline configured by
`PopulateOptions`.

- **`mergeStrategy` (`MergeStrategy`).** Controls sibling merging. Defaults to
  `MergeStrategy.merge`.
- **`transformFn` (`TransformFn?`).** Rewrites elements or attaches metadata
  during traversal.
- **`context` (`PopulateFnContext`, alias for `Map<String, Object?>`).** Context
  map passed to `transformFn`. Defaults to `const <String, Object?>{}`.
- **`basePath` (`String?`).** String prepended to every emitted `path` on both
  flat records and `ParsedBlock` entries (`populateFromGlob` overrides this with
  `'${file.path}/'`).

### Merge Strategies (`MergeStrategy`)

Control sibling merging with `PopulateOptions(mergeStrategy: ...)`.

- **`MergeStrategy.merge` (default).** Combines consecutive entries that share
  the same tag (`type` or `tag`) and parent path prefix (everything before the
  last `[index]`). Joins text with a single space, keeps the first entry's
  `path`, and merges `properties` or `attributes` with earlier keys winning on
  collision.
- **`MergeStrategy.split`.** Emits one record or block per non-empty text node
  without merging.
- **`MergeStrategy.both`.** Emits every individual split entry plus a cumulative
  merged companion entry. Two consecutive sibling elements emit 3 entries
  (first, second, merged). A single unmerged element emits 2 identical entries.

Run `parseFile` with all three strategies on HTML containing both inline markup
and sibling elements.

```dart
import 'dart:convert';

import 'package:searchlight_parsedoc/searchlight_parsedoc.dart';

Future<void> main() async {
  const html =
      '<div><p>One <b>two</b> three</p><p>Four</p>'
      '<ul><li>a</li><li>b</li></ul></div>';

  for (final strategy in MergeStrategy.values) {
    final records = await parseFile(
      html,
      'html',
      options: PopulateOptions(mergeStrategy: strategy),
    );
    print('${strategy.name} (${records.length})');
    print(const JsonEncoder.withIndent('  ').convert(records));
  }
}
```

With `MergeStrategy.merge`, the inline `<b>` splits the first paragraph run, so
`"One"` stays separate while `"three"` and `"Four"` merge under `root[0].div[0]`,
and the two `<li>` siblings merge into `"a b"`.

```json
[
  { "type": "p", "content": "One", "path": "root[0].div[0]", "properties": {} },
  { "type": "b", "content": "two", "path": "root[0].div[0].p[1]", "properties": {} },
  { "type": "p", "content": "three Four", "path": "root[0].div[0]", "properties": {} },
  { "type": "li", "content": "a b", "path": "root[0].div[2].ul[0]", "properties": {} }
]
```

With `MergeStrategy.split`, every text node becomes its own record.

```json
[
  { "type": "p", "content": "One", "path": "root[0].div[0]", "properties": {} },
  { "type": "b", "content": "two", "path": "root[0].div[0].p[1]", "properties": {} },
  { "type": "p", "content": "three", "path": "root[0].div[0]", "properties": {} },
  { "type": "p", "content": "Four", "path": "root[0].div[1]", "properties": {} },
  { "type": "li", "content": "a", "path": "root[0].div[2].ul[0]", "properties": {} },
  { "type": "li", "content": "b", "path": "root[0].div[2].ul[1]", "properties": {} }
]
```

With `MergeStrategy.both`, unmerged entries (`"One"`, `"two"`) appear twice,
while merged sibling runs emit each individual entry followed by the combined
entry.

```json
[
  { "type": "p", "content": "One", "path": "root[0].div[0]", "properties": {} },
  { "type": "p", "content": "One", "path": "root[0].div[0]", "properties": {} },
  { "type": "b", "content": "two", "path": "root[0].div[0].p[1]", "properties": {} },
  { "type": "b", "content": "two", "path": "root[0].div[0].p[1]", "properties": {} },
  { "type": "p", "content": "three", "path": "root[0].div[0]", "properties": {} },
  { "type": "p", "content": "Four", "path": "root[0].div[1]", "properties": {} },
  { "type": "p", "content": "three Four", "path": "root[0].div[0]", "properties": {} },
  { "type": "li", "content": "a", "path": "root[0].div[2].ul[0]", "properties": {} },
  { "type": "li", "content": "b", "path": "root[0].div[2].ul[1]", "properties": {} },
  { "type": "li", "content": "a b", "path": "root[0].div[2].ul[0]", "properties": {} }
]
```

`parseMarkdownString`, `parseHtmlString`, and the file parsers merge
`ParsedBlock` entries by the same rules.

### Transforming Nodes (`TransformFn` and `NodeContent`)

`TransformFn` has signature
`NodeContent Function(NodeContent node, PopulateFnContext context)`, where
`PopulateFnContext` is `Map<String, Object?>`. It runs top-down on every HTML
element for both flat records and typed documents. Each top-level node receives
a shallow copy of `PopulateOptions.context`. Adding or replacing keys does not
change `options.context`, while nested mutable values such as lists and maps are
shared and affect later nodes if mutated.

`NodeContent` exposes five fields, all supported in `copyWith`.

- **`tag` (`String`).** Element tag name.
- **`raw` (`String`).** Element `outerHtml`.
- **`content` (`String`).** Whitespace-normalized element text.
- **`properties` (`Map<String, Object?>?`).** Element attributes.
- **`additionalProperties` (`Map<String, Object?>?`).** Extra keys merged into
  the flat record's `properties` map or the `ParsedBlock.attributes` map
  (overriding colliding keys in `properties`).

Edits returned by `transformFn` follow three rules.

- **Changing `raw`.** Re-parses `raw` as an HTML fragment. If its first node is
  an element, that element replaces the current one with `additionalProperties`
  merged onto its attributes. The replacement root element is not passed back to
  `transformFn`, and traversal continues into its child elements. If the parsed
  fragment has no leading element (for example, plain text), a synthetic element
  is created with `tag`, merged `properties` and `additionalProperties`, and a
  single text child from `content`.
- **Changing `content` (without changing `raw`).** Replaces the element's
  children with one text node containing the new `content` and stops descending
  into original child elements.
- **Changing `tag`, `properties`, or `additionalProperties` (without changing
  `raw` or `content`).** Continues traversing original child elements with the
  updated metadata. Changing `tag` also updates the tag segment in descendant
  paths. Metadata on a parent element applies only to its direct text nodes and
  is not inherited by child elements.

The same `PopulateOptions` produces matching entries in `parseFile` and
`parseMarkdownString` (with keys `type`, `content`, `path`, `properties` on flat
records and fields `tag`, `text`, `path`, `attributes` on `ParsedBlock`).

```dart
import 'package:searchlight_parsedoc/searchlight_parsedoc.dart';

Future<void> main() async {
  final options = PopulateOptions(
    basePath: 'guides/intro/',
    context: const {'section': 'docs'},
    transformFn: (node, context) => node.tag == 'p'
        ? node.copyWith(
            content: node.content.toUpperCase(),
            additionalProperties: {'section': context['section']},
          )
        : node,
  );

  const source = '<h2>Title</h2><p>Some <b>bold</b> text</p>';
  final records = await parseFile(source, 'html', options: options);
  final doc = await parseMarkdownString(source, options: options);

  print(records);
  print([
    for (final b in doc.blocks)
      {'tag': b.tag, 'text': b.text, 'path': b.path, 'attributes': b.attributes},
  ]);
}
```

Replacing `content` on `<p>` collapses `<b>` into the paragraph text, and
`additionalProperties` populates both `record['properties']` and
`block.attributes`.

```json
[
  { "type": "h2", "content": "Title", "path": "guides/intro/root[0]", "properties": {} },
  {
    "type": "p",
    "content": "SOME BOLD TEXT",
    "path": "guides/intro/root[1]",
    "properties": { "section": "docs" }
  }
]
```

This script runs each transform edit on one HTML input using the default
`MergeStrategy.merge`.

```dart
import 'package:searchlight_parsedoc/searchlight_parsedoc.dart';

Future<void> main() async {
  const htmlCase =
      '<div><p>One <b>two</b> three</p><p>Four</p>'
      '<ul><li>a</li><li>b</li></ul></div><!-- note -->'
      '<h1>Head</h1><h2 class="x">Sub <i>title</i></h2><p>Tail</p>';

  final renamed = await parseFile(
    htmlCase,
    'html',
    options: PopulateOptions(
      transformFn: (node, context) =>
          node.tag == 'h2' ? node.copyWith(tag: 'heading') : node,
    ),
  );
  print(renamed.sublist(5, 7));

  final upper = await parseFile(
    htmlCase,
    'html',
    options: PopulateOptions(
      transformFn: (node, context) => node.tag == 'p'
          ? node.copyWith(content: node.content.toUpperCase())
          : node,
    ),
  );
  print(upper.first);

  final rawElement = await parseFile(
    htmlCase,
    'html',
    options: PopulateOptions(
      transformFn: (node, context) => node.tag == 'h1'
          ? node.copyWith(raw: '<div><p>Converted</p></div>')
          : node,
    ),
  );
  print(rawElement[4]);

  final rawText = await parseFile(
    htmlCase,
    'html',
    options: PopulateOptions(
      transformFn: (node, context) =>
          node.tag == 'li' ? node.copyWith(raw: 'item', content: 'item') : node,
    ),
  );
  print(rawText[3]);

  final withProps = await parseFile(
    htmlCase,
    'html',
    options: PopulateOptions(
      context: const {'section': 'docs'},
      transformFn: (node, context) => node.tag == 'p'
          ? node.copyWith(additionalProperties: {'section': context['section']})
          : node,
    ),
  );
  print(withProps.sublist(0, 3));
}
```

Each call prints these records.

1. Renaming `h2` to `heading` keeps `class` and updates the child `<i>` path to
   `root[3].heading[1]`.

```json
[
  { "type": "heading", "content": "Sub", "path": "root[3]", "properties": { "class": "x" } },
  { "type": "i", "content": "title", "path": "root[3].heading[1]", "properties": {} }
]
```

2. Replacing `content` on `<p>` drops `<b>`, so the two `<p>` siblings become
   consecutive and merge into one record.

```json
{ "type": "p", "content": "ONE TWO THREE FOUR", "path": "root[0].div[0]", "properties": {} }
```

3. Replacing `raw` on `<h1>` with `<div><p>Converted</p></div>` replaces the
   element once and visits its `<p>` child.

```json
{ "type": "p", "content": "Converted", "path": "root[2].div[0]", "properties": {} }
```

4. Replacing `raw` on `<li>` with plain text `'item'` creates a synthetic `<li>`
   from `content`, and the two `<li>` siblings merge.

```json
{ "type": "li", "content": "item item", "path": "root[0].div[2].ul[0]", "properties": {} }
```

5. Adding `additionalProperties` on `<p>` attaches `section` only to `<p>`'s
   direct text nodes, leaving the nested `<b>` record's `properties` empty.

```json
[
  { "type": "p", "content": "One", "path": "root[0].div[0]", "properties": { "section": "docs" } },
  { "type": "b", "content": "two", "path": "root[0].div[0].p[1]", "properties": {} },
  { "type": "p", "content": "three Four", "path": "root[0].div[0]", "properties": { "section": "docs" } }
]
```

## Upgrading from 0.3.x to 0.4.0

`searchlight_parsedoc` `0.4.0` requires `searchlight` `^0.4.0`, moves the
`dart:io` file helpers into `io.dart`, and unifies flat records and parsed
documents on `PopulateOptions`.

| 0.3.x | 0.4.0 | Notes |
| --- | --- | --- |
| `populateFromGlob`, `parseLocalFile`, `parseMarkdownFile`, `parseHtmlFile`, `UnsupportedParsedocFileTypeError` from `package:searchlight_parsedoc/searchlight_parsedoc.dart` | Import from `package:searchlight_parsedoc/io.dart` | The main library no longer imports `dart:io` and compiles for the web. |
| `ParseOptions(mergeStrategy: ..., transform: ..., context: ...)` | `PopulateOptions(mergeStrategy: ..., transformFn: ..., context: ..., basePath: ...)` | `ParseOptions`, `ParsedocTransform`, `ParsedNode`, and `ParsedocTransformContext` are removed. |
| `ParsedocTransform` with `ParsedNode` (`text`, `rawMarkup`, `attributes`) | `TransformFn` with `NodeContent` (`content`, `raw`, `properties`, `additionalProperties`) | Transforms on parsed documents now match flat records. Changing `tag` or attributes applies to text inside the element while traversing children, changing `content` replaces that text, and changing `raw` replaces the element. The replacement's root element is not transformed again, but its child elements are. |
| `ParsedBlock.attributes` as `Map<String, String>` | `Map<String, Object?>` | Holds `additionalProperties` added by `transformFn`. Update call sites that expect `String` values directly. |
| `PopulateOptions.basePath` on flat records only | Prefixes both flat-record `path` and `ParsedBlock.path` | Flat-record output is unchanged for every pinned case. |
| Block paths counted HTML comments inside elements | Block paths skip HTML comments when numbering an element's children | Matches flat-record paths. A block after a comment inside an element has a lower index than in 0.3.x. |
| `Searchlight.create(stemming: true, useDefaultStopWords: true, ...)` | `Searchlight.create(tokenizer: Tokenizer(stemming: true, useDefaultStopWords: true), ...)` | Required by `searchlight` `^0.4.0`. Text-analysis options moved onto `Tokenizer`. |
| `await db.dispose()` | Remove call | `Searchlight.dispose` was a no-op and is removed in `searchlight` `0.4.0`. |

Snapshots saved by `searchlight` `0.3.x` restore without rebuilding. Snapshots
saved by `searchlight` `0.2.x` still throw `SerializationException` and must be
rebuilt from source documents.

## Companion Packages

- **[`searchlight`](https://pub.dev/packages/searchlight) `^0.4.0`.** Pure Dart
  full-text search engine (`Query`, `Tokenizer`, `Searchlight`, `DiskCollection`,
  `SearchIndex`).
- **[`searchlight_highlight`](https://pub.dev/packages/searchlight_highlight)
  `^0.4.0`.** Excerpt trimming and HTML `<mark>` rendering on top of Searchlight
  match ranges.
- **[`searchlight_pdf`](https://github.com/Jason-Holt-Digital/searchlight_pdf)
  `^0.2.0`.** PDF text normalization, resumable page indexing, and PDF page
  match boxes.

## Example App

[`example/`](example/README.md) contains a Flutter desktop app (configured for
macOS, with desktop folder loading for macOS, Windows, and Linux) that picks a
folder of `.md` and `.html` files, populates a `Searchlight` database using
`defaultHtmlSchema`, `populate`, and `parseFile`, searches with `Query.parse`,
and previews Markdown or raw source beside each record's extracted `path`.

## License

Apache License 2.0. See [LICENSE](LICENSE).

Searchlight Parsedoc is an independent pure Dart package for Searchlight. It was
inspired by Orama's parsedoc plugin and is not affiliated with or endorsed by
the Orama project.
