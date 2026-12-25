import 'package:dialdown/main.dart' as app;
import 'package:dialdown/language.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(app.loadContent);
  for (final code in ['en', 'de', 'tr']) {
    testWidgets('Choose interests saves or cancels over Tools in $code', (
      t,
    ) async {
      SharedPreferences.setMockInitialValues({});
      app.prefs = await SharedPreferences.getInstance();
      languageCode.value = code;
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = Size(code == 'en' ? 410 : 320, 700);
      addTearDown(t.view.reset);
      await t.pumpWidget(app.application());
      await t.pumpAndSettle();
      if (code != 'en') {
        app.community.user = {'username': 'Alex', 'role': 'team-lead'};
        app.community.refresh();
        await t.pumpAndSettle();
      }
      Future<void> tap(Finder f) async {
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }

      await tap(find.text(tr('Tools')));
      Future<void> open() async {
        await tap(find.byIcon(Icons.menu).first);
        await tap(find.text(tr('Choose interests')));
        expect(find.byType(Dialog), findsOneWidget);
        expect(find.text(tr('Your toolkit')), findsOneWidget);
        expect(find.byType(CheckboxListTile), findsNWidgets(6));
      }

      await open();
      await tap(find.byType(CheckboxListTile).first);
      await tap(find.text(tr('Cancel')));
      expect(app.local('topics', []), isEmpty);
      await open();
      await tap(find.byType(CheckboxListTile).first);
      await tap(find.text(tr('Save interests')));
      expect(find.byType(Dialog), findsNothing);
      expect(find.text(tr('Your toolkit')), findsOneWidget);
      expect(app.local('topics', []), ['AHTsurvivor']);
      await open();
      expect(
        t.widget<CheckboxListTile>(find.byType(CheckboxListTile).first).value,
        isTrue,
      );
      await tap(find.byIcon(Icons.close_rounded));
      await t.pumpWidget(const SizedBox());
    }, skip: !app.demo);
  }
}
