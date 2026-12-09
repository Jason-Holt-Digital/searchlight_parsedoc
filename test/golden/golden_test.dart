import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import 'cases.dart';

// The outputs pinned before flat records and parsed documents shared one
// pipeline. Each JSON file holds every case's expected output.
void main() {
  Object? pinned(String name) =>
      jsonDecode(File('test/golden/$name.json').readAsStringSync());

  test('flat records stay as pinned', () async {
    final expected = pinned('flat_records')! as Map<String, Object?>;
    final actual =
        jsonDecode(jsonEncode(await flatOutputs())) as Map<String, Object?>;
    expect(actual.keys, expected.keys);
    for (final key in expected.keys) {
      expect(actual[key], expected[key], reason: key);
    }
  });

  test('parsed documents stay as pinned', () async {
    final expected = pinned('parsed_documents')! as Map<String, Object?>;
    final actual =
        jsonDecode(jsonEncode(await documentOutputs())) as Map<String, Object?>;
    expect(actual.keys, expected.keys);
    for (final key in expected.keys) {
      expect(actual[key], expected[key], reason: key);
    }
  });
}
