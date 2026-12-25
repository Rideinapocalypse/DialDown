import 'package:dialdown/main.dart' as app;
import 'package:dialdown/language.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    app.prefs = await SharedPreferences.getInstance();
    await app.loadContent();
  });
  test('Localized library covers every term and template', () {
    for (final code in ['de', 'tr']) {
      languageCode.value = code;
      for (final section in ['templates', 'dictionary']) {
        final originals = app.rows(app.content[section]);
        final localized = app.data(section);
        expect(localized.length, section == 'templates' ? 8 : 112);
        for (int i = 0; i < originals.length; i++) {
          final original = originals[i], entry = localized[i];
          expect(
            entry['term'] ?? entry['id'],
            original['term'] ?? original['id'],
          );
          for (final key
              in section == 'templates'
                  ? ['name', 'body']
                  : ['full', 'definition']) {
            expect(entry[key], isNotEmpty);
            expect(entry[key], isNot(original[key]));
          }
        }
      }
    }
    languageCode.value = 'en';
  });
  testWidgets('Composer uses the account role and keeps the feed underneath', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(375, 800);
    addTearDown(t.view.reset);
    await t.pumpWidget(app.application());
    await t.pumpAndSettle();
    app.community.user = {'username': 'Pat', 'role': 'team-lead'};
    app.compose();
    await t.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text('Team Lead'), findsOneWidget);
    expect(find.text('Inbound Agent'), findsNothing);
    expect(find.text('Community feed'), findsOneWidget);
    await t.tap(find.byIcon(Icons.close_rounded));
    await t.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    app.community.user = {'username': 'Pat'};
    app.compose();
    await t.pumpAndSettle();
    expect(find.text('Inbound Agent'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  }, skip: !app.demo);
  testWidgets('Small login dialog expands into registration', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 570);
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: app.AuthScreen()));
    await t.pumpAndSettle();
    await t.tap(find.text('Create account'));
    await t.pumpAndSettle();
    expect(find.text('Join the community'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
