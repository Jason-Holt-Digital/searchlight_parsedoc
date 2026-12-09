# Changelog

All notable changes to this project will be documented in this file.

## [Unreleased]

## [0.4.1] - 2026-12-09

### Changed

- Requires Dart `^3.14.0` (was `^3.11.4`).
- Every public API element has a doc comment, and the
  `public_member_api_docs` lint keeps it that way.
- The example app imports `package:material_ui` instead of the deprecated
  `package:flutter/material.dart`.

## [0.4.0] - 2026-12-09

### Changed

- **Breaking:** requires `searchlight` `^0.4.0`.
- **Breaking:** flat records (`parseFile`, `populate`, `populateFromGlob`)
  and parsed documents (`parseMarkdownString`, `parseHtmlString` and the
  file parsers) come from one pipeline with one merge, one transform and
  one options type. The parsers take `PopulateOptions`, and its
  `transformFn` (`NodeContent`) applies to both. `ParseOptions`,
  `ParsedocTransform`, `ParsedNode` and `ParsedocTransformContext` are
  removed. `PopulateOptions.basePath` now also prefixes block paths.
  Flat-record output is unchanged for every pinned case.
- **Breaking:** `ParsedBlock.attributes` is a `Map<String, Object?>`, so it
  can hold the `additionalProperties` a transform adds.
- A transform on a parsed document now works as it does for flat records:
  a changed tag or attributes apply to the text inside the element, a
  changed `content` replaces that text, and changed `raw` markup replaces the
  element. The replacement's root element is not transformed again; its
  child elements are.
- Block paths skip comments when numbering an element's children, as
  flat-record paths do, so a block after a comment inside an element has a
  lower index than before.
- **Breaking:** the file helpers `populateFromGlob`, `parseLocalFile`,
  `parseMarkdownFile`, `parseHtmlFile` and
  `UnsupportedParsedocFileTypeError` move to
  `package:searchlight_parsedoc/io.dart`. The main library no longer
  imports `dart:io`, so it compiles for the web.
- **Breaking:** `populateFromGlobFiles` is removed; call `populateFromGlob`
  from `package:searchlight_parsedoc/io.dart` instead.

## [0.3.0] - 2026-12-09

### Changed

- **Breaking:** requires `searchlight` `^0.3.0`. Searchlight 0.3.0 removes
  `search(term:)`, changes how text is tokenized, and cannot restore
  indexes saved by 0.2.x, so rebuild indexes populated with this package
  after upgrading. The parsing and population APIs are unchanged.
- The README and example app search with `query: Query.parse(...)`.
- The package URLs point to `github.com/Jason-Holt-Digital/searchlight_parsedoc`.

## [0.2.3] - 2026-04-04

### Changed

- Reduced repeated Orama emphasis in the publish-facing docs while keeping
  clear attribution.
- Updated the companion dependency range for `searchlight` `^0.2.3`.

## [0.2.2] - 2026-03-30

### Changed

- Removed a final round of extraneous companion-package wording from the docs.
- Updated the companion dependency range for `searchlight` `^0.2.2`.

## [0.2.1] - 2026-03-30

### Changed

- Simplified companion-package documentation and removed extraneous wording
  from the package relationship notes.
- Updated the companion dependency range for `searchlight` `^0.2.1`.

## [0.2.0] - 2026-03-30

### Changed

- Updated package docs to explain how `searchlight_parsedoc` combines with
  `searchlight_highlight` for post-search snippets and highlighted matches.
- Updated the companion dependency range for `searchlight` `^0.2.0`.
- Aligned the package family version with `searchlight` and
  `searchlight_highlight`.

## [0.1.0] - 2026-03-30

### Added

- Initial public release of `searchlight_parsedoc` as the HTML and Markdown
  companion package for `searchlight`.
- Parsed document and block models for additive Dart-focused parsing flows.
- Audited Orama-style helper surface:
  - `defaultHtmlSchema`
  - `parseFile(data, fileType, options: ...)`
  - `populate(db, data, fileType, options: ...)`
  - `populateFromGlob(db, pattern, options: ...)`
- Audited transform contract:
  - `NodeContent`
  - `TransformFn`
  - `PopulateFnContext`
- Searchlight-backed runtime population tests and glob tests.

### Changed

- Reworked the example app to use the public parity APIs rather than direct
  internal parser wiring.
- Clarified publish-facing docs and companion-package links for the
  `searchlight` + `searchlight_parsedoc` package pair.
