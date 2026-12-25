import 'package:dialdown/main.dart' as app;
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
  test('Content and ID namespaces', () {
    expect(app.data('cs_scenarios'), hasLength(10));
    expect(app.data('cotd_scenarios'), hasLength(30));
    expect(
      app.postKey({'id': 1, 'sample': true}),
      isNot(app.postKey({'id': 1})),
    );
  });
  for (final width in [320, 390, 1024]) {
    testWidgets('Community and toolkit at $width', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = Size(width.toDouble(), 810);
      addTearDown(t.view.reset);
      await t.pumpWidget(app.application());
      await t.pumpAndSettle();
      expect(find.text('Community feed'), findsOneWidget);
      await t.tap(find.text('Shift challenges'));
      await t.pumpAndSettle();
      expect(find.text('Share your approach'), findsWidgets);
      await t.tap(find.text('Tools'));
      await t.pumpAndSettle();
      expect(find.text('Your toolkit'), findsOneWidget);
      await t.tap(find.text('News'));
      await t.pumpAndSettle();
      expect(find.text('Industry news'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    }, skip: !app.demo);
  }
  testWidgets('Native secondary screens', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(340, 810);
    addTearDown(t.view.reset);
    app.community.reset();
    for (final build in <Widget Function()>[
      app.reviewsPage,
      app.jobsPage,
      app.buddyPage,
      app.leaderboard,
      app.peoplePage,
      app.evaluator,
      () => const app.AuthScreen(),
      () => const app.Onboarding(),
      () => app.profilePage('queenOfHolds'),
      () => app.library('coach', 'Coach'),
    ]) {
      await t.pumpWidget(MaterialApp(home: build()));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    }
  }, skip: !app.demo);
}
