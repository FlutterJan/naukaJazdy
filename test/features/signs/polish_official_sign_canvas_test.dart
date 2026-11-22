import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/features/signs/widgets/polish_official_sign_canvas.dart';

void main() {
  testWidgets('PolishOfficialSignCanvas renders all 359 official Polish road signs without errors',
      (WidgetTester tester) async {
    final String rawJson = File('assets/road_signs_pl.json').readAsStringSync();
    final dynamic decoded = jsonDecode(rawJson);
    final List<dynamic> list = decoded is Map<String, dynamic>
        ? (decoded['signs'] as List<dynamic>)
        : (decoded as List<dynamic>);

    expect(list.length, greaterThanOrEqualTo(359));

    final List<String> codes = list
        .map((dynamic e) => (e as Map<String, dynamic>)['code'] as String)
        .toList();

    for (final String code in codes) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: PolishOfficialSignCanvas(code: code, size: 96),
            ),
          ),
        ),
      );

      expect(
        tester.takeException(),
        isNull,
        reason: 'Unexpected exception while rendering sign $code',
      );
      expect(find.byType(PolishOfficialSignCanvas), findsOneWidget);
    }
  });

  testWidgets('PolishOfficialSignCanvas renders parametric and key signs cleanly',
      (WidgetTester tester) async {
    const List<(String, String?)> samples = [
      ('B-33', '70'),
      ('B-18', '5t'),
      ('B-15', '2,2m'),
      ('B-16', '3,8m'),
      ('B-17', '12m'),
      ('B-20', null),
      ('B-25', null),
      ('B-35', null),
      ('B-36', null),
      ('C-12', null),
      ('D-1', null),
      ('D-2', null),
      ('D-6', null),
      ('D-40', null),
      ('D-42', null),
      ('T-6a', null),
      ('T-6c', null),
      ('T-27', null),
      ('P-4', null),
      ('P-10', null),
      ('S-2', null),
      ('G-3', null),
      ('G-4', null),
    ];

    for (final (String code, String? customValue) in samples) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: PolishOfficialSignCanvas(
                code: code,
                size: 120,
                customValue: customValue,
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: 'Failed for $code');
    }
  });
}
