@TestOn('vm')
library;

import 'dart:io';

import 'package:test/test.dart';

// dart2js replaces dart:io with stubs that throw at run time, so compiling
// the main library to JavaScript does not prove it avoids dart:io.
void main() {
  test('only lib/io.dart and lib/src/io use dart:io or local files', () {
    final offenders = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            file.path != 'lib/io.dart' &&
            !file.path.startsWith('lib/src/io/') &&
            RegExp(
              r"""import\s+'(dart:io|package:glob/list_local_fs\.dart)'""",
            ).hasMatch(file.readAsStringSync()))
          file.path,
    ];
    expect(offenders, isEmpty);
  });
}
