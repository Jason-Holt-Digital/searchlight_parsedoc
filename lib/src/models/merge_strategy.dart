/// How the pipeline combines consecutive text blocks.
///
/// Two blocks are mergeable when they have the same tag and the same path
/// up to its last `[index]`, as sibling `<li>` or `<p>` elements do. A
/// merged block joins the texts with one space, keeps the first block's
/// path, and merges attributes with the first block's keys winning.
enum MergeStrategy {
  /// Combine each run of mergeable blocks into one block. The default.
  merge,

  /// Keep one block for every text node.
  split,

  /// Keep every [split] block and add the [merge] block after each run.
  ///
  /// A block with no mergeable neighbor appears twice.
  both,
}
