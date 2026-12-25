part of '../main.dart';

late final SupabaseClient db;
String? get uid => demo ? null : db.auth.currentUser?.id;
final community = Community();
String get me => community.user['username'] ?? '';
Data profile(String name) => name == me && me.isNotEmpty
    ? community.user
    : community.people.where((p) => p['username'] == name).firstOrNull ??
          {'username': name};
String get scope => 'dialdown.${uid ?? 'guest'}.';
dynamic local(String key, dynamic fallback) =>
    jsonDecode(prefs.getString(scope + key) ?? 'null') ?? fallback;
Future<void> saveLocal(String key, dynamic value) async {
  await prefs.setString(scope + key, jsonEncode(value));
  community.refresh();
}

bool signed() {
  if (me.isNotEmpty) return true;
  if (demo) {
    toast(tr('Demo mode • account features are offline'));
  } else {
    _popup(const AuthScreen());
  }
  return false;
}

String postKey(Data p) =>
    "${p['sample'] == true ? 'sample' : 'live'}:${p['id']}";

class Community extends ChangeNotifier {
  Data user = {};
  List<Data> posts = [],
      people = [],
      presence = [],
      friends = [],
      notes = [],
      mail = [],
      badges = [],
      votes = [],
      saves = [];
  String? warning;
  int generation = 0;
  bool loading = false;
  void refresh() => notifyListeners();
  void reset() {
    generation++;
    user = {};
    friends = [];
    notes = [];
    mail = [];
    badges = [];
    votes = [];
    saves = [];
    presence = [];
    warning = null;
    people = [
      ...data('profiles'),
      ...data('tr_profiles_data'),
    ].map((r) => {...r, 'sample': true}).toList();
    posts =
        [
              ...data('seed'),
              ...data(
                'tr_posts_data',
              ).map((p) => <String, dynamic>{...p, 'language': 'tr'}),
            ]
            .map(
              (r) => {
                ...r,
                'sample': true,
                'comments': [...r['comments']],
              },
            )
            .toList();
    refresh();
  }

  Future<void> load({bool account = false}) async {
    final token = ++generation, id = uid;
    loading = true;
    warning = null;
    refresh();
    try {
      if (demo) return;
      if ((account || me.isEmpty) && id != null) {
        var p = await db.from('profiles').select().eq('id', id).maybeSingle();
        if (token != generation) return;
        if (p == null) {
          final meta = db.auth.currentUser?.userMetadata ?? {};
          if (meta['username'] == null)
            throw tr(
              'No profile found. Check profile access with the project owner.',
            );
          p = await db
              .from('profiles')
              .insert({
                'id': id,
                'username': meta['username'],
                'color': meta['color'] ?? '#ff5f1f',
                'role': meta['role'] ?? 'agent-inbound',
                'bio': '',
                'location': '',
                'tenure': '',
                'joined_at': now(),
              })
              .select()
              .single();
        }
        if (token != generation) return;
        user = p;
        refresh();
      }
      Future<void> read(
        String key,
        Future<List<Data>> query,
        void Function(List<Data>) set,
      ) async {
        try {
          final result = await query;
          if (token == generation) set(result);
        } catch (e) {
          if (token == generation)
            warning ??=
                'Unable to load $key. Check connectivity and table access.';
        }
      }

      await Future.wait([
        read(
          'posts',
          db
              .from('posts')
              .select('*,comments(*)')
              .order('created_at')
              .limit(100),
          (v) => posts = [...v, ...posts.where((p) => p['sample'] == true)],
        ),
        read(
          'profiles',
          db
              .from('profiles')
              .select(
                _expertIds.isEmpty
                    ? 'username,role,color,avatar_url,bio,location,tenure,joined_at'
                    : 'id,username,role,color,avatar_url,bio,location,tenure,joined_at',
              ),
          (v) => people = [
            ...v,
            ...people.where(
              (p) =>
                  p['sample'] == true &&
                  !v.any((r) => r['username'] == p['username']),
            ),
          ],
        ),
        if (me.isNotEmpty && id != null) ...[
          read(
            'votes',
            db.from('votes').select('post_id,direction').eq('user_id', id),
            (v) => votes = v,
          ),
          read(
            'saves',
            db.from('saves').select('post_id').eq('user_id', id),
            (v) => saves = v,
          ),
          read(
            'badges',
            db.from('badges').select('badge_id').eq('user_id', id),
            (v) => badges = v,
          ),
          social(token),
        ],
      ]);
      if (token == generation && me.isNotEmpty) await achievements();
    } catch (e) {
      if (token == generation) warning = e.toString();
    } finally {
      if (token == generation) {
        loading = false;
        refresh();
      }
    }
  }

  Future<void> social(int token) async {
    final name = me;
    if (name.isEmpty) return;
    Future<List<Data>> both(String table, String from) async {
      if (table == 'friends') {
        final sent = await db.from(table).select().eq(from, name);
        final incoming = await db
            .from(table)
            .select()
            .eq('recipient_username', name);
        return [...sent, ...incoming];
      }
      final out = await db
          .from(table)
          .select()
          .eq(from, name)
          .order('created_at')
          .limit(150);
      final incoming = await db
          .from(table)
          .select()
          .eq('recipient_username', name)
          .order('created_at')
          .limit(150);
      return [...out, ...incoming]
        ..sort((a, b) => "${b['created_at']}".compareTo("${a['created_at']}"));
    }

    Future<void> update(
      Future<List<Data>> query,
      void Function(List<Data>) apply,
    ) async {
      try {
        final result = await query;
        if (token == generation) apply(result);
      } catch (_) {
        if (token == generation)
          warning ??= tr(
            'Some community updates are unavailable. Pull down to retry.',
          );
      }
    }

    await Future.wait([
      update(both('friends', 'requester_username'), (v) => friends = v),
      update(both('messages', 'sender_username'), (v) => mail = v),
      update(
        db
            .from('notifications')
            .select()
            .eq('recipient_username', name)
            .order('created_at')
            .limit(80),
        (v) => notes = v,
      ),
      update(
        db
            .from('presence')
            .select('username,last_seen,status_emoji,status_message')
            .order('last_seen'),
        (v) => presence = v,
      ),
    ]);
    if (token == generation) refresh();
  }

  Future<void> ping([Data? status]) async {
    if (me.isEmpty) return;
    try {
      await db.from('presence').upsert({
        'username': me,
        'last_seen': now(),
        'updated_at': now(),
        ...?status,
      }, onConflict: 'username');
    } catch (_) {
      if (status != null) rethrow;
    }
  }

  Future<void> notify(
    String who,
    String type,
    String message, [
    Data? post,
  ]) async {
    if (who == me || me.isEmpty) return;
    try {
      await db.from('notifications').insert({
        'recipient_username': who,
        'sender_username': me,
        'type': type,
        'message': message,
        'read': false,
        if (post != null) ...{
          'post_id': post['id'].toString(),
          'post_title': post['title'].toString().characters.take(80).toString(),
        },
      });
    } catch (_) {
      toast(tr('Saved, but notification delivery failed.'));
    }
  }
}
