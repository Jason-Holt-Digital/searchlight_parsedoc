// flutter_markdown_plus still reads its theme and localizations from
// package:flutter/material.dart.
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_test/flutter_test.dart';
import 'package:searchlight_parsedoc_example/main.dart';

void main() {
  testWidgets('legacy Material widgets find their localizations', (
    tester,
  ) async {
    await tester.pumpWidget(const ParsedocValidationApp());

    final context = tester.element(find.byType(ParsedocValidationScreen));
    expect(legacy.MaterialLocalizations.of(context), isNotNull);
  });
}
