import 'dart:convert';
import 'package:dialdown/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Supabase SDK reads and mutations use the existing tables and isolate samples',
    () async {
      SharedPreferences.setMockInitialValues({});
      app.prefs = await SharedPreferences.getInstance();
      await app.loadContent();
      final calls = <Request>[];
      final mock = MockClient((r) async {
        calls.add(r);
        final table = r.url.pathSegments.last;
        dynamic payload = [];
        if (table == 'posts')
          payload = r.method == 'GET'
              ? [
                  {
                    'id': 1,
                    'title': 'Test',
                    'author': 'friend',
                    'comments': [],
                    'csat': 0,
                    'dsat': 0,
                  },
                ]
              : {'id': 1};
        if (table == 'profiles')
          payload = r.url.queryParameters.containsKey('id')
              ? {'id': 'local-member', 'username': 'Tester'}
              : [
                  {'username': 'friend'},
                ];
        if (table == 'votes' &&
            r.url.queryParameters.containsKey('post_id') &&
            r.method == 'GET')
          payload = [
            {'direction': 'up'},
          ];
        if (table == 'token')
          payload = {
            'access_token': 'mock-test-value',
            'refresh_token': 'mock-only',
            'token_type': 'bearer',
            'user': {
              'id': 'local-member',
              'aud': 'authenticated',
              'app_metadata': {},
              'user_metadata': {},
              'created_at': app.now(),
            },
          };
        return Response(
          jsonEncode(payload),
          200,
          request: r,
          headers: {'content-type': 'application/json'},
        );
      });
      app.db = SupabaseClient(
        'https://offline.invalid',
        'mock',
        httpClient: mock,
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      addTearDown(app.db.dispose);
      await app.db.auth.signInWithPassword(
        email: 'demo@example.invalid',
        password: 'mock',
      );
      final state = app.community;
      state.reset();
      await state.load(account: true);
      expect(state.warning, isNull);
      expect(app.me, 'Tester');
      final post = state.posts.first;
      expect(post['title'], 'Test');
      expect(state.posts.length, 31);
      await app.bookmark(post);
      expect(app.saved(post), isTrue);
      await app.bookmark(post);
      expect(app.saved(post), isFalse);
      await app.vote(post, 'up');
      expect(post['csat'], 1);
      await state.ping();
      expect(
        calls.map((r) => r.url.pathSegments.last),
        containsAll([
          'profiles',
          'posts',
          'messages',
          'presence',
          'votes',
          'saves',
          'notifications',
          'badges',
          'friends',
        ]),
      );
      expect(
        calls
            .firstWhere((r) => r.url.path.endsWith('/posts'))
            .url
            .queryParameters['select'],
        '*,comments(*)',
      );
      final count = calls.length;
      await app.bookmark(state.posts[1]);
      await app.vote(state.posts[1], 'down');
      expect(calls.length, count);
      expect(app.direction(post), 'up');
    },
    skip: app.demo,
  );
}
