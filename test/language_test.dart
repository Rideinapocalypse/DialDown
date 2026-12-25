import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dialdown/language.dart';
import 'package:dialdown/main.dart' as app;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    app.prefs = await SharedPreferences.getInstance();
    await app.loadContent();
  });
  testWidgets(
    'Switch languages from Tools, persist and restore the selection',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(360, 800);
      addTearDown(t.view.reset);
      await t.pumpWidget(app.application());
      await t.pumpAndSettle();
      for (final entry in [
        ('de', 'Community-Feed'),
        ('tr', 'Topluluk akışı'),
        ('en', 'Community feed'),
      ]) {
        await t.tap(find.text(tr('Tools')).last);
        await t.pumpAndSettle();
        await t.tap(find.text(tr('Language')).last);
        await t.pumpAndSettle();
        await t.tap(find.text(languages[entry.$1]!).last);
        await t.pumpAndSettle();
        expect(languageCode.value, entry.$1);
        expect(app.prefs.getString(preference), entry.$1);
        expect(find.text(tr('Your toolkit')), findsOneWidget);
        await t.tap(find.text(tr('Feed')).last);
        await t.pumpAndSettle();
        expect(find.text(entry.$2), findsOneWidget);
        expect(
          Localizations.localeOf(t.element(find.text(entry.$2))).languageCode,
          entry.$1,
        );
      }
      await t.pumpWidget(const SizedBox());
      await app.prefs.setString(preference, 'tr');
      restoreLanguage(app.prefs);
      expect(tr('Save'), 'Kaydet');
    },
    skip: !app.demo,
  );
}
