import 'package:searchlight_parsedoc/searchlight_parsedoc.dart';
import 'package:test/test.dart';

void main() {
  test('transform can rewrite raw markup before blocks are emitted', () async {
    final doc = await parseHtmlString(
      '<h1>Hello</h1>',
      options: PopulateOptions(
        transformFn: (node, context) => node.tag == 'h1'
            ? node.copyWith(raw: '<div><p>Converted</p></div>')
            : node,
      ),
    );

    expect(doc.blocks.single.tag, 'p');
    expect(doc.blocks.single.text, 'Converted');
  });

  test(
    'flat records and parsed documents apply a transform the same way',
    () async {
      final options = PopulateOptions(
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

      expect(
        [
          for (final b in doc.blocks) [b.tag, b.text, b.path, b.attributes],
        ],
        [
          for (final r in records)
            [r['type'], r['content'], r['path'], r['properties']],
        ],
      );
      expect(doc.blocks.last.text, 'SOME BOLD TEXT');
      expect(doc.blocks.last.attributes, {'section': 'docs'});
    },
  );
}
