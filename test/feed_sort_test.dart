import 'package:dialdown/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(app.loadContent);
  for (final web in [true, false]) {
    testWidgets('For you with empty and saved interests (website=$web)', (
      t,
    ) async {
      SharedPreferences.setMockInitialValues({});
      app.prefs = await SharedPreferences.getInstance();
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = Size(web ? 1200 : 410, 1300);
      addTearDown(t.view.reset);
      app.community.posts = [
        for (final i in [1, 2, 3])
          {
            'id': i,
            'author': 'Anna',
            'title': 'Story $i',
            'body': 'Test',
            'csat': 10 - i,
            'sample': true,
            'tags': i == 1 ? null : <dynamic>[i == 2 ? 'Sales' : 'QAfeedback'],
          },
      ];
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: app.Feed(website: web)),
        ),
      );
      await t.pumpAndSettle();
      Future<void> select(String label, int first) async {
        await t.tap(find.text(label));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        expect(find.byType(ErrorWidget), findsNothing);
        expect(
          find.textContaining('Story ').first.evaluate().single.widget,
          isA<Text>().having((w) => w.data, 'title', 'Story $first'),
        );
      }

      await select('For you', 1);
      await app.saveLocal('topics', ['QAfeedback']);
      await t.pumpAndSettle();
      await select('Hot', 1);
      await select('For you', 3);
      await select('Top', 1);
      await select('New', 1);
    }, skip: !app.demo);
  }
}
