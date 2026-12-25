import 'package:dialdown/language.dart';
import 'package:dialdown/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(app.loadContent);
  for (final (locale, width, platform) in [
    ('en', 1240, TargetPlatform.linux),
    ('de', 375, TargetPlatform.iOS),
    ('tr', 320, TargetPlatform.android),
  ]) {
    testWidgets(
      'Feed filters, inline reply, votes, bookmarks and spacing $locale',
      (t) async {
        SharedPreferences.setMockInitialValues({});
        app.prefs = await SharedPreferences.getInstance();
        languageCode.value = locale;
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = Size(width.toDouble(), 1500);
        addTearDown(t.view.reset);
        app.community.user = {'username': 'Pat', 'role': 'team-lead'};
        app.community.posts = [
          for (final i in [1, 2])
            {
              'id': i,
              'sample': true,
              'title': 'Story $i',
              'body': 'Hello',
              'author': 'Agent$i',
              'role': 'agent-inbound',
              'time': '2h ago',
              'tags': ['Sales'],
              'comments': <app.Data>[
                if (i == 2) {'author': 'Sam', 'text': 'Hi'},
              ],
            },
        ];
        await t.pumpWidget(
          MaterialApp(
            theme: ThemeData(platform: platform),
            home: Scaffold(body: app.Feed(website: width > 800)),
          ),
        );
        await t.pumpAndSettle();
        Future<void> hit(Finder finder) async {
          await t.tap(finder.first);
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
        }

        expect(find.textContaining('% CSAT'), findsNothing);
        await hit(find.text(tr('Unanswered')));
        expect(find.text('Story 2'), findsNothing);
        await hit(find.byTooltip(tr('Positive rating')));
        expect(find.text('100% CSAT'), findsOneWidget);
        await hit(find.byTooltip(tr('Negative rating')));
        expect(find.text('0% CSAT'), findsOneWidget);
        await hit(find.byTooltip(tr('Save')));
        await hit(find.text(tr('Unanswered')));
        await hit(
          width > 800 ? find.text(tr('Saved')) : find.byTooltip(tr('Saved')),
        );
        expect(find.text('Story 2'), findsNothing);
        await hit(find.byTooltip(tr('Comfortable view')));
        expect(app.local('compactFeed', true), isFalse);
        await hit(find.text(tr('Reply')));
        await t.enterText(find.byType(TextField).last, 'Inline test');
        await hit(find.byTooltip(tr('Send reply')));
        expect(find.text('Inline test'), findsOneWidget);
        expect(app.community.posts.first['comments'].length, 1);
        await t.pumpWidget(const SizedBox());
      },
      skip: !app.demo,
    );
  }
}
