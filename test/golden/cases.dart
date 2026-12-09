import 'dart:io';

import 'package:searchlight_parsedoc/searchlight_parsedoc.dart';

const htmlCase =
    '<div><p>One <b>two</b> three</p><p>Four</p>'
    '<ul><li>a</li><li>b</li></ul></div><!-- note -->'
    '<h1>Head</h1><h2 class="x">Sub <i>title</i></h2><p>Tail</p>';

const markdownCase =
    '# Title\n\nPara *em* text.\n\n- a\n- b\n\n'
    '## Sub\n\nMore text.\n\n> Quote line\n';

final _transforms = <String, TransformFn?>{
  'none': null,
  'renameTag': (node, context) =>
      node.tag == 'h2' ? node.copyWith(tag: 'heading') : node,
  'upperContent': (node, context) => node.tag == 'p'
      ? node.copyWith(content: node.content.toUpperCase())
      : node,
  'rawToElement': (node, context) => node.tag == 'h1'
      ? node.copyWith(raw: '<div><p>Converted</p></div>')
      : node,
  'rawToText': (node, context) =>
      node.tag == 'li' ? node.copyWith(raw: 'item', content: 'item') : node,
  'addProperties': (node, context) => node.tag == 'p'
      ? node.copyWith(additionalProperties: {'section': context['section']})
      : node,
};

/// The flat records parseFile gives for each pinned case.
Future<Map<String, Object?>> flatOutputs() async {
  final sources = {
    'html': ('html', htmlCase),
    'markdown': ('md', markdownCase),
    'liveHtml': ('html', File('test/fixtures/live.html').readAsStringSync()),
    'liveMarkdown': ('md', File('test/fixtures/live.md').readAsStringSync()),
  };
  final out = <String, Object?>{};
  for (final MapEntry(key: name, value: (type, source)) in sources.entries) {
    for (final strategy in MergeStrategy.values) {
      for (final MapEntry(key: transform, value: fn) in _transforms.entries) {
        out['$name/${strategy.name}/$transform'] = await parseFile(
          source,
          type,
          options: PopulateOptions(
            mergeStrategy: strategy,
            transformFn: fn,
            context: const {'section': 'docs'},
          ),
        );
      }
    }
    out['$name/basePath'] = await parseFile(
      source,
      type,
      options: const PopulateOptions(basePath: 'doc.md/'),
    );
  }
  return out;
}

Map<String, Object?> documentJson(ParsedDocument d) => {
  'format': d.format.name,
  'title': d.title,
  'plainText': d.plainText,
  'bodyText': d.bodyText,
  'blocks': [
    for (final b in d.blocks)
      {
        'tag': b.tag,
        'text': b.text,
        'path': b.path,
        'attributes': b.attributes,
      },
  ],
};

/// The parsed documents for each merge strategy, without transforms.
Future<Map<String, Object?>> documentOutputs() async {
  final docs = <String, Object?>{};
  for (final strategy in MergeStrategy.values) {
    final options = PopulateOptions(mergeStrategy: strategy);
    docs['html/${strategy.name}'] = documentJson(
      await parseHtmlString(
        '<html><head><title>T</title></head><body>$htmlCase</body></html>',
        options: options,
      ),
    );
    docs['markdown/${strategy.name}'] = documentJson(
      await parseMarkdownString(markdownCase, options: options),
    );
  }
  return docs;
}
