# searchlight_parsedoc example

A Flutter desktop app that picks a folder of `.md` and `.html` files, indexes
them into a `Searchlight` database with `defaultHtmlSchema` and `populate`,
inspects extracted records with `parseFile`, and searches them with
`Query.parse`.

- Scans the chosen folder recursively for `.md` and `.html` files (other file
  types are skipped).
- Uses `populate` with `PopulateOptions(basePath: '$filePath/')` to insert
  records into a `Searchlight` database built from `defaultHtmlSchema`.
- Uses `parseFile` to display each extracted record's tag `type`, normalized
  `content`, and DOM `path` alongside a rendered Markdown or raw HTML source
  preview.
- Collects and counts per-file load errors above the results list instead of
  aborting the scan.

## Run

Desktop folder selection is supported on macOS, Windows, and Linux. This repo
checks in a macOS runner; from the `example/` directory:

```bash
flutter pub get
flutter run -d macos
```

## Use

1. Click **Choose Folder** and select a directory containing `.md` or `.html`
   files.
2. Wait for indexing to finish. With an empty search box, results show every
   extracted record sorted alphabetically by derived title.
3. Type a query to search across `type`, `content`, and `path`.
4. Click a result to inspect its title, extracted `content`, parsed `path`,
   source file path, and Markdown or raw source preview.
5. Check the `Issues:` count above the results list to see how many files
   failed to load during scanning.

## Test

```bash
flutter analyze
flutter test
```

- `test/parsedoc_record_loader_test.dart` verifies loading a Markdown file
  through `parseFile` and `populate` into a `Searchlight` database.
- `test/widget_test.dart` verifies folder selection, querying, issue counts,
  and the detail preview panel.
