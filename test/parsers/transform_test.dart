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

  test('a tag or attribute change applies to the element\'s own text and '
      'traversal continues into its children', () async {
    final doc = await parseHtmlString(
      '<section>Intro <p>Inner <b>bold</b></p></section>',
      options: PopulateOptions(
        mergeStrategy: MergeStrategy.split,
        transformFn: (node, context) => node.tag == 'section'
            ? node.copyWith(tag: 'article', additionalProperties: {'level': 2})
            : node,
      ),
    );

    expect(
      [
        for (final b in doc.blocks) [b.tag, b.text, b.attributes],
      ],
      [
        [
          'article',
          'Intro',
          {'level': 2},
        ],
        ['p', 'Inner', {}],
        ['b', 'bold', {}],
      ],
    );
  });

  test('attributes keep non-string values', () async {
    final doc = await parseHtmlString(
      '<p>Text</p>',
      options: PopulateOptions(
        transformFn: (node, context) => node.copyWith(
          additionalProperties: {
            'page': 3,
            'tags': ['a'],
          },
        ),
      ),
    );

    expect(doc.blocks.single.attributes, {
      'page': 3,
      'tags': ['a'],
    });
  });

  test(
    'a raw replacement root with the same tag is not transformed again',
    () async {
      var calls = 0;
      final doc = await parseHtmlString(
        '<h1>Hello</h1>',
        options: PopulateOptions(
          transformFn: (node, context) {
            if (node.tag != 'h1') return node;
            calls++;
            return node.copyWith(raw: '<h1 class="x">Hello again</h1>');
          },
        ),
      );

      expect(calls, 1);
      expect(doc.blocks.single.text, 'Hello again');
    },
  );

  test('basePath prefixes parsed-document paths', () async {
    const options = PopulateOptions(basePath: 'docs/a.md/');
    final html = await parseHtmlString('<p>Text</p>', options: options);
    final markdown = await parseMarkdownString('Text', options: options);
    expect(html.blocks.single.path, startsWith('docs/a.md/'));
    expect(markdown.blocks.single.path, startsWith('docs/a.md/'));
    expect(html.blocks.single.path, isNot(contains('docs/a.md/docs')));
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
