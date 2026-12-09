/// The source format of a [ParsedDocument].
enum ParsedFormat {
  /// Parsed by `parseMarkdownString`.
  markdown,

  /// Parsed by `parseHtmlString`.
  html,
}

/// One run of text from a parsed document, tagged with the element that
/// holds it.
class ParsedBlock {
  /// Creates a block.
  const ParsedBlock({
    required this.tag,
    required this.text,
    required this.path,
    this.attributes = const <String, Object?>{},
  });

  /// The tag of the element that holds the text, such as `p` or `li`.
  final String tag;

  /// The text, with whitespace runs collapsed to one space and trimmed.
  final String text;

  /// The path of the element that holds the text, such as
  /// `root[0].html[1].body[2]`, after `PopulateOptions.basePath`.
  ///
  /// Each step is a tag and the child's index among its parent's element
  /// and text children. Comments are not counted.
  final String path;

  /// The element's attributes merged with any `additionalProperties` a
  /// transform added. Values may be any type a transform returns.
  final Map<String, Object?> attributes;

  /// Returns a copy with the given fields replaced. A null argument keeps
  /// the current value.
  ParsedBlock copyWith({
    String? tag,
    String? text,
    String? path,
    Map<String, Object?>? attributes,
  }) {
    return ParsedBlock(
      tag: tag ?? this.tag,
      text: text ?? this.text,
      path: path ?? this.path,
      attributes: attributes ?? this.attributes,
    );
  }
}

/// A Markdown or HTML document as a title and a list of text blocks.
///
/// Get one from `parseMarkdownString` or `parseHtmlString`, or from the
/// file parsers in `package:searchlight_parsedoc/io.dart`.
class ParsedDocument {
  /// Creates a document.
  const ParsedDocument({
    required this.format,
    this.sourcePath,
    this.title,
    this.blocks = const <ParsedBlock>[],
  });

  /// The format the document was parsed from.
  final ParsedFormat format;

  /// The file the document was read from, or null when it was parsed from
  /// a string.
  final String? sourcePath;

  /// The document's title, or null when it has none.
  ///
  /// For Markdown it is the text of the first `h1` block. For HTML it is
  /// the `<title>` text with whitespace collapsed.
  final String? title;

  /// The text blocks in document order.
  final List<ParsedBlock> blocks;

  /// The text of every non-empty block, trimmed and joined with one space.
  ///
  /// When no block has text, this is the trimmed [title], or an empty
  /// string when there is no title.
  String get plainText {
    final segments = <String>[];
    var skippedPromotedTitle = false;

    for (final block in blocks) {
      final text = block.text.trim();
      if (text.isEmpty) {
        continue;
      }

      final isPromotedTitle =
          !skippedPromotedTitle &&
          title != null &&
          block.tag == 'h1' &&
          text == title;

      if (isPromotedTitle) {
        skippedPromotedTitle = true;
      }

      segments.add(text);
    }

    final normalizedTitle = title?.trim();
    if (segments.isEmpty &&
        normalizedTitle != null &&
        normalizedTitle.isNotEmpty) {
      return normalizedTitle;
    }

    return segments.join(' ');
  }

  /// Like [plainText], but without the first `h1` block whose text equals
  /// [title], and with no fallback to [title].
  ///
  /// For Markdown, use it as the content field when [title] is indexed
  /// separately, so the title is not counted twice. HTML keeps its block
  /// tagged `title`, so the title text stays in [bodyText].
  String get bodyText {
    final segments = <String>[];
    var skippedPromotedTitle = false;

    for (final block in blocks) {
      final text = block.text.trim();
      if (text.isEmpty) {
        continue;
      }

      final isPromotedTitle =
          !skippedPromotedTitle &&
          title != null &&
          block.tag == 'h1' &&
          text == title;

      if (isPromotedTitle) {
        skippedPromotedTitle = true;
        continue;
      }

      segments.add(text);
    }

    return segments.join(' ');
  }
}
