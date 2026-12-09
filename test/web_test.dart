import 'dart:convert';

import 'package:searchlight/searchlight.dart';
import 'package:searchlight_parsedoc/searchlight_parsedoc.dart';
import 'package:test/test.dart';

// Runs on the VM and compiled to JavaScript, as on the web.
void main() {
  test('parses markdown and html strings', () async {
    final markdown = await parseMarkdownString('# Fear\n\nThe dark.');
    final html = await parseHtmlString(
      '<html><head><title>Night</title></head><body><p>The dark.</p></body></html>',
    );
    expect(markdown.title, 'Fear');
    expect([for (final b in markdown.blocks) b.text], ['Fear', 'The dark.']);
    expect(html.title, 'Night');
    expect([for (final b in html.blocks) b.text], ['Night', 'The dark.']);
  });

  test('parses bytes and populates a database', () async {
    final records = await parseFile(utf8.encode('Caf\u00e9 lights.'), 'md');
    expect([for (final r in records) r['content']], ['Caf\u00e9 lights.']);

    final db = Searchlight.create(
      schema: Schema({
        'type': const TypedField(SchemaType.string),
        'content': const TypedField(SchemaType.string),
        'path': const TypedField(SchemaType.string),
      }),
    );
    final ids = await populate(db, '<p>First</p><p>Second</p>', 'html');
    expect(ids, hasLength(1));
    final result = db.search(
      query: Query.parse('second'),
      properties: const ['content'],
    );
    expect(result.count, 1);
  });
}
