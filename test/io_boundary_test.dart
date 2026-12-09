@TestOn('vm')
library;

import 'dart:io';

import 'package:test/test.dart';

final _directive = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

// dart2js replaces dart:io with stubs that throw at run time, so compiling
// the main library to JavaScript does not prove it avoids dart:io. This
// walks the main library's imports and exports instead.
void main() {
  test('the main library reaches neither dart:io nor the io helpers', () {
    final lib = Directory('lib').absolute.uri;
    final seen = <Uri>{};
    final offenders = <String>[];
    void visit(Uri file) {
      if (!seen.add(file)) return;
      final relative = file.path.substring(lib.path.length);
      if (relative == 'io.dart' || relative.startsWith('src/io/')) {
        offenders.add(relative);
        return;
      }
      for (final match in _directive.allMatches(
        File.fromUri(file).readAsStringSync(),
      )) {
        final target = match[1]!;
        if (target == 'dart:io' ||
            target == 'package:glob/list_local_fs.dart') {
          offenders.add('$relative imports $target');
        } else if (target.startsWith('package:searchlight_parsedoc/')) {
          visit(lib.resolve(target.substring(29)));
        } else if (!target.contains(':')) {
          visit(file.resolve(target));
        }
      }
    }

    visit(lib.resolve('searchlight_parsedoc.dart'));
    expect(offenders, isEmpty);
    expect(seen.length, greaterThan(5));
  });
}
