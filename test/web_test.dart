import 'package:searchlight_parsedoc/searchlight_parsedoc.dart';
import 'package:test/test.dart';

// Runs on the VM and compiled to JavaScript, as on the web.
void main() {
  test('parses markdown and html without dart:io', () async {
    final markdown = await parseMarkdownString('# Fear\n\nThe dark.');
    final html = await parseHtmlString('<p>The dark.</p>');
    expect(markdown.blocks, isNotEmpty);
    expect(html.blocks, isNotEmpty);
  });
}
