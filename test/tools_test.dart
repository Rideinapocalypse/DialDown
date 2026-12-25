import 'dart:convert';
import 'dart:io';
import 'package:dialdown/library.dart';
import 'package:dialdown/runner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final data = {
    for (final key in ['game', 'dictionary'])
      key: jsonDecode(File('assets/data/$key.json').readAsStringSync()),
  };
  test('Substitution leaves unanswered fields intact', () {
    expect(fill('[A] [A] [B]', {'A': 'Hello'}), 'Hello Hello [B]');
  });
  test('Speed, streak, errors and timeout', () {
    expect(points(0, 2, 10, true), 160);
    expect(points(160, 0, 2, false), 130);
    expect(points(130, 0, 0, false), 80);
    expect(points(10, 0, 0, false), 0);
  });
  testWidgets('Find and expand a dictionary entry', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Library('dictionary', List<Map>.from(data['dictionary'])),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Average Handle Time');
    await tester.pumpAndSettle();
    await tester.tap(find.text('AHT'));
    await tester.pumpAndSettle();
    expect(find.textContaining('after-call work'), findsWidgets);
  });
  testWidgets('Start and answer a call', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: Runner([data['game'][0]]))),
    );
    await tester.tap(find.textContaining('Normal'));
    await tester.pump();
    await tester.tap(find.byType(ListTile).at(1));
    await tester.pump();
    expect(find.text('Correct!'), findsOneWidget);
  });
}
