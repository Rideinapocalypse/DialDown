part of '../main.dart';

Widget badgeShelf() => ExpansionTile(
  title: Text('${tr('My badges')} · ${community.badges.length}'),
  children: [
    for (final r in data('badges'))
      ListTile(
        leading: Text(r['icon']),
        title: Text(r['name']),
        subtitle: Text(r['desc']),
        trailing: Icon(
          community.badges.any((v) => v['badge_id'] == r['id'])
              ? Icons.verified
              : Icons.lock_outline,
        ),
      ),
  ],
);
Widget leaderboard({ValueChanged<String>? onTag}) {
  String metric = 'CSAT';
  return StatefulBuilder(
    builder: (context, set) => watch(() {
      final scores = <String, int>{},
          votes = <String, int>{},
          tags = <String, int>{};
      for (final p in community.posts) {
        final author = p['author'] as String;
        for (final t in p['tags'] ?? []) {
          tags[t] = (tags[t] ?? 0) + 1;
        }
        if (metric == 'Replies') {
          for (final c in rows(p['comments'])) {
            final n = c['author'] as String;
            scores[n] = (scores[n] ?? 0) + 1;
          }
        } else if (metric == 'Posts') {
          scores[author] = (scores[author] ?? 0) + 1;
        } else {
          final good = p['csat'] as int? ?? 0;
          scores[author] = (scores[author] ?? 0) + good;
          votes[author] =
              (votes[author] ?? 0) + good + (p['dsat'] as int? ?? 0);
        }
      }
      if (metric == 'CSAT')
        scores.updateAll((name, n) => (100 * n / max(1, votes[name]!)).round());
      final names = scores.keys.toList()
        ..sort((a, b) => scores[b]!.compareTo(scores[a]!));
      final popular = tags.keys.toList()
        ..sort((a, b) => tags[b]!.compareTo(tags[a]!));
      return frame(
        tr('Leaderboard'),
        stack([
          if (me.isNotEmpty) badgeShelf(),
          heading(tr('Trending tags')),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final tag in popular.take(12))
                  ActionChip(
                    label: Text('#$tag  ${tags[tag]}'),
                    onPressed: () {
                      if (onTag != null) {
                        onTag(tag);
                      } else {
                        push(frame('#$tag', Feed(initial: tag)));
                      }
                    },
                  ),
              ],
            ),
          ),
          heading(tr('Top contributors')),
          hint(tr('Based on loaded posts, including samples.')),
          choices(
            ['CSAT', 'Posts', 'Replies'],
            metric,
            (v) => set(() => metric = v),
          ),
          for (final name in names)
            ListTile(
              leading: avatar(name),
              title: Text('@$name'),
              subtitle: hint(
                profile(name)['sample'] == true
                    ? tr('Sample member')
                    : showRole(profile(name)['role']),
              ),
              trailing: Text("${scores[name]}${metric == 'CSAT' ? '%' : ''}"),
              onTap: () => viewProfile(name),
            ),
        ]),
      );
    }),
  );
}
