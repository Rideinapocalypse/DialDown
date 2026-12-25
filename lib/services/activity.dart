part of '../main.dart';

Future<void> activity(String key, [int? value]) async {
  if (me.isEmpty) return;
  await saveLocal(
    key,
    value == null
        ? (local(key, 0) as int) + 1
        : max(value, local(key, 0) as int),
  );
  await achievements();
}

Future<void> achievements() async {
  if (me.isEmpty) return;
  final mine = community.posts.where(
    (p) => p['author'] == me && p['sample'] != true,
  );
  final read = List<String>.from(local('read', []));
  final tags = community.posts
      .where((p) => read.contains(postKey(p)))
      .expand((p) => p['tags'] ?? <dynamic>[])
      .toList();
  final joined = DateTime.tryParse(community.user['joined_at'] ?? '');
  final earned = <String>[
    if (mine.isNotEmpty) 'first_post',
    if (mine.any((p) => (p['csat'] ?? 0) >= 200)) 'top_voice',
    if (mine.fold<int>(0, (s, p) => s + (p['csat'] ?? 0) as int) >= 500)
      'csat_king',
    if (community.posts
            .expand((p) => rows(p['comments']))
            .where((c) => c['author'] == me)
            .length >=
        5)
      'commentator',
    if (joined != null && DateTime.now().difference(joined).inDays >= 30)
      'veteran',
    if (local('score', 0) >= 800) 'game_legend',
    if (local('templates', 0) >= 3) 'template_pro',
    if (tags.contains('SilentCalls')) 'silent_hero',
    if (tags.where((t) => t == 'AHTsurvivor').length >= 3) 'aht_survivor',
    if (community.posts.any(
      (p) =>
          read.contains(postKey(p)) &&
          p['title'].toString().toLowerCase().contains('midnight'),
    ))
      'night_owl',
  ];
  final id = uid;
  for (final key in earned) {
    if (id != uid || community.badges.any((b) => b['badge_id'] == key))
      continue;
    final entry = {'user_id': id, 'badge_id': key};
    try {
      await db.from('badges').insert(entry);
      if (id == uid) {
        community.badges.add(entry);
        community.refresh();
        toast(
          'Badge earned • ${data('badges').firstWhere((b) => b['id'] == key)['name']}',
        );
      }
    } catch (e) {
      if (e is! PostgrestException || e.code != '23505')
        community.warning = tr('Badges could not sync.');
    }
  }
}

bool saved(Data p) => p['sample'] == true
    ? local('saved', []).contains(postKey(p))
    : community.saves.any((s) => s['post_id'] == p['id']);
Future<void> bookmark(Data p) async {
  if (!signed()) return;
  if (p['sample'] == true) {
    final ids = List<String>.from(local('saved', []));
    if (!ids.remove(postKey(p))) ids.add(postKey(p));
    await saveLocal('saved', ids);
    return;
  }
  final entry = {'user_id': uid, 'post_id': p['id']};
  if (saved(p)) {
    await db.from('saves').delete().match(entry.cast<String, Object>());
    community.saves.removeWhere((s) => s['post_id'] == p['id']);
  } else {
    await db.from('saves').insert(entry);
    community.saves.add(entry);
  }
  community.refresh();
}

String? direction(Data p) => p['sample'] == true
    ? local('votes', {})[postKey(p)]
    : community.votes
          .where((v) => v['post_id'] == p['id'])
          .firstOrNull?['direction'];
final pendingVotes = <String>{};
Future<void> vote(Data p, String value) async {
  final key = postKey(p);
  if (!signed() || !pendingVotes.add(key)) return;
  try {
    final previous = direction(p);
    final next = previous == value ? null : value;
    if (p['sample'] == true) {
      final map = Data.from(local('votes', {}));
      map[key] = next;
      await saveLocal('votes', map);
    } else {
      final entry = {'user_id': uid, 'post_id': p['id']};
      if (next == null) {
        await db.from('votes').delete().match(entry.cast<String, Object>());
      } else if (previous == null) {
        await db.from('votes').insert({...entry, 'direction': next});
      } else {
        await db
            .from('votes')
            .update({'direction': next})
            .match(entry.cast<String, Object>());
      }
      community.votes.removeWhere((v) => v['post_id'] == p['id']);
      if (next != null) community.votes.add({...entry, 'direction': next});
      final all = await db
          .from('votes')
          .select('direction')
          .eq('post_id', p['id']);
      final counts = {
        'csat': all.where((v) => v['direction'] == 'up').length,
        'dsat': all.where((v) => v['direction'] == 'down').length,
      };
      // Avoid replacing shared totals with a partial result under restricted
      // row access, or overwriting a concurrent update by a different voter.
      final oldUp = p['csat'] as int? ?? 0;
      final oldDown = p['dsat'] as int? ?? 0;
      int expected(String side, int before) =>
          before + (next == side ? 1 : 0) - (previous == side ? 1 : 0);
      if (counts['csat'] != expected('up', oldUp) ||
          counts['dsat'] != expected('down', oldDown)) {
        toast(tr('Vote submitted. Refresh to see current totals.'));
        return;
      }
      final updated = await db
          .from('posts')
          .update(counts)
          .eq('id', p['id'])
          .eq('csat', oldUp)
          .eq('dsat', oldDown)
          .select('id')
          .maybeSingle();
      if (updated != null) {
        p.addAll(counts);
      } else {
        toast(tr('Vote submitted. Refresh to see current totals.'));
      }
      if (next != null)
        await community.notify(
          p['author'],
          next == 'up' ? 'csat' : 'dsat',
          '@$me rated your post',
          p,
        );
    }
  } finally {
    pendingVotes.remove(key);
    community.refresh();
  }
}
