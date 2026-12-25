import 'dart:convert';
import 'package:dialdown/main.dart' as app;
import 'package:dialdown/language.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final writes = <Request>[];
  bool fail = false;
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    app.prefs = await SharedPreferences.getInstance();
    await app.loadContent();
    if (app.demo) return;
    app.db = SupabaseClient(
      'https://example.invalid',
      'mock',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((req) async {
        final table = req.url.pathSegments.last;
        dynamic result;
        if (table == 'token') {
          result = {
            'access_token': 'mock',
            'refresh_token': 'mock',
            'token_type': 'bearer',
            'user': {
              'id': 'test-id',
              'aud': 'authenticated',
              'app_metadata': {},
              'user_metadata': {},
              'created_at': app.now(),
            },
          };
        } else {
          writes.add(req);
          if (fail)
            return Response(
              '{"message":"Save failed"}',
              400,
              request: req,
              headers: {'content-type': 'application/json'},
            );
          result = table == 'profiles'
              ? {
                  'username': 'Sam',
                  'id': 'test-id',
                  ...jsonDecode(req.body) as Map,
                }
              : [];
        }
        return Response(
          jsonEncode(result),
          200,
          request: req,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    await app.db.auth.signInWithPassword(
      email: 'test@example.invalid',
      password: 'mock',
    );
  });
  tearDownAll(() async {
    if (!app.demo) await app.db.dispose();
  });
  for (final code in ['en', 'de', 'tr']) {
    testWidgets('Profile pop-ups in $code', (t) async {
      languageCode.value = code;
      writes.clear();
      fail = false;
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = Size(
        code == 'en' ? 1200 : 320,
        code == 'en' ? 900 : 620,
      );
      addTearDown(t.view.reset);
      app.community.reset();
      app.community.user = {
        'username': 'Sam',
        'id': 'test-id',
        'bio': 'Original',
        'role': 'team-lead',
      };
      app.community.posts = [];
      await t.pumpWidget(
        MaterialApp(navigatorKey: app.navigator, home: app.profilePage('Sam')),
      );
      await t.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }

      final edit = find.text(tr('Edit profile'));
      final status = find.text(
        localText('Change status', 'Status ändern', 'Durumu değiştir'),
      );
      await tap(edit);
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('@Sam'), findsOneWidget);
      await t.enterText(find.byType(TextField).first, 'Draft');
      await tap(find.byIcon(Icons.close_rounded));
      expect(app.community.user['bio'], 'Original');
      await tap(status);
      await t.tapAt(const Offset(2, 2));
      await t.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(writes, isEmpty);
      if (app.demo) {
        await t.pumpWidget(const SizedBox());
        return;
      }
      await tap(edit);
      await t.enterText(find.byType(TextField).first, 'Changed');
      fail = true;
      await tap(find.text(tr('Save profile')));
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('Changed'), findsOneWidget);
      fail = false;
      await tap(find.text(tr('Save profile')));
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('Changed'), findsOneWidget);
      expect(writes.last.url.queryParameters['id'], 'eq.test-id');
      await tap(status);
      await tap(find.text('☕'));
      await t.enterText(find.byType(TextField), 'Coffee break');
      await tap(find.text(tr('Save status')));
      expect(find.byType(Dialog), findsNothing);
      expect(find.textContaining('Coffee break'), findsOneWidget);
      expect(jsonDecode(writes.last.body)['status_emoji'], '☕');
      await tap(status);
      await tap(find.text(tr('Clear status')));
      expect(jsonDecode(writes.last.body)['status_message'], '');
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('@Sam'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });
  }
}
