import '../models/merge_strategy.dart';

/// The context map passed to every [TransformFn] call.
///
/// Each top-level node gets a shallow copy of [PopulateOptions.context], so
/// adding or replacing keys does not leak to sibling top-level nodes. Nested
/// mutable values, such as lists and maps, are shared.
typedef PopulateFnContext = Map<String, Object?>;

/// One flat record from `parseFile`.
///
/// It has four keys: `type` (the tag of the element that holds the text),
/// `content` (the text, with whitespace runs collapsed and trimmed), `path`
/// (the element's path, such as `root[0].div[1]`, prefixed with
/// [PopulateOptions.basePath]) and `properties` (the element's attributes
/// merged with any [NodeContent.additionalProperties]).
typedef DefaultSchemaElement = Map<String, Object?>;

/// An HTML element as a [TransformFn] sees it.
///
/// Return a changed copy from the transform to rewrite the element:
///
/// * A different [raw] replaces the element with the first node of the
///   markup parsed as an HTML fragment. The replacement is not passed to
///   the transform again, but its child elements are. When that node is
///   not an element, such as plain text, the element becomes one with
///   [tag], the merged properties and [content] as its only text.
/// * A different [content] (with the same [raw]) replaces the element's
///   children with one text node, so child elements are not visited.
/// * A different [tag], [properties] or [additionalProperties] applies to
///   the element's own text, and a new [tag] also renames that step in
///   the paths below it. Child elements keep their own attributes.
class NodeContent {
  /// Creates a node with the given fields.
  const NodeContent({
    required this.tag,
    required this.raw,
    required this.content,
    this.properties,
    this.additionalProperties,
  });

  /// The element's tag name, such as `p` or `h1`.
  final String tag;

  /// The element's outer HTML.
  final String raw;

  /// The element's text with whitespace runs collapsed to one space and
  /// trimmed.
  final String content;

  /// The element's attributes. The pipeline always passes a map, which
  /// may be empty.
  final Map<String, Object?>? properties;

  /// Extra keys to add to the attributes of the blocks this element
  /// produces. They override keys in [properties] with the same name.
  ///
  /// The pipeline always passes null here; a transform sets it.
  final Map<String, Object?>? additionalProperties;

  /// Returns a copy with the given fields replaced.
  ///
  /// A null argument keeps the current value, so this cannot clear
  /// [properties] or [additionalProperties].
  NodeContent copyWith({
    String? tag,
    String? raw,
    String? content,
    Map<String, Object?>? properties,
    Map<String, Object?>? additionalProperties,
  }) {
    return NodeContent(
      tag: tag ?? this.tag,
      raw: raw ?? this.raw,
      content: content ?? this.content,
      properties: properties ?? this.properties,
      additionalProperties: additionalProperties ?? this.additionalProperties,
    );
  }
}

/// Rewrites an HTML element before its text becomes blocks.
///
/// The pipeline calls it once for every element, parents before children,
/// with the element as a [NodeContent] and the shared [PopulateFnContext].
/// Return [node] unchanged to keep the element. See [NodeContent] for what
/// each changed field does.
///
/// ```dart
/// final options = PopulateOptions(
///   context: const {'section': 'docs'},
///   transformFn: (node, context) => node.tag == 'p'
///       ? node.copyWith(additionalProperties: {'section': context['section']})
///       : node,
/// );
/// ```
typedef TransformFn = NodeContent Function(
  NodeContent node,
  PopulateFnContext context,
);

/// Options for the parsing pipeline that every parser and populate helper
/// shares.
class PopulateOptions {
  /// Creates options. The defaults merge sibling blocks, apply no
  /// transform, pass an empty context and add no path prefix.
  const PopulateOptions({
    this.transformFn,
    this.mergeStrategy = MergeStrategy.merge,
    this.context = const <String, Object?>{},
    this.basePath,
  });

  /// Called on every element before its text becomes blocks, or null to
  /// keep elements as parsed.
  final TransformFn? transformFn;

  /// How consecutive text blocks are combined. Defaults to
  /// [MergeStrategy.merge].
  final MergeStrategy mergeStrategy;

  /// The map passed to [transformFn]. Defaults to an empty map.
  final PopulateFnContext context;

  /// A string put before every block path, such as `docs/intro.md/`, or
  /// null for none. `populateFromGlob` replaces it with each file's path
  /// followed by `/`.
  final String? basePath;
}
