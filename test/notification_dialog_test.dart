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
  for (final code in ['en', 'de', 'tr']) {
    testWidgets('Notification popup and destinations $code', (t) async {
      languageCode.value = code;
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 740);
      addTearDown(t.view.reset);
      await t.pumpWidget(app.application());
      await t.pumpAndSettle();
      app.community.user = {'username': 'Local'};
      app.community.refresh();
      await t.pumpAndSettle();
      Future<void> bell() async {
        await t.tap(find.byTooltip(tr('Notifications')));
        await t.pumpAndSettle();
        expect(find.byType(Dialog), findsOneWidget);
        expect(find.text(tr('Community feed')), findsOneWidget);
      }

      await bell();
      expect(find.text(tr('You’re all caught up.')), findsOneWidget);
      await t.tapAt(const Offset(2, 2));
      await t.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      app.community.posts.add({
        'id': 723,
        'author': 'Sam',
        'title': 'Example post',
        'body': 'Test',
        'comments': <app.Data>[],
      });
      app.community.notes = [
        for (final type in ['dm', 'comment', 'friend'])
          {
            'message': type,
            'type': type,
            'sender_username': 'Sam',
            'read': true,
            if (type == 'comment') 'post_id': 723,
          },
        {'message': 'New', 'read': false},
      ];
      app.community.refresh();
      await t.pumpAndSettle();
      for (final type in ['dm', 'comment', 'friend']) {
        await bell();
        expect(find.text(tr('Mark all read')), findsOneWidget);
        await t.tap(find.text(type));
        await t.pumpAndSettle();
        expect(find.byType(Dialog), findsNothing);
        if (type == 'dm') expect(find.byType(app.Chat), findsOneWidget);
        if (type == 'comment')
          expect(find.text(tr('Discussion')), findsOneWidget);
        if (type == 'friend') expect(find.text('@Sam'), findsWidgets);
        await t.tap(find.byType(BackButton));
        await t.pumpAndSettle();
      }
      await t.pumpWidget(const SizedBox());
    }, skip: !app.demo);
  }
}
