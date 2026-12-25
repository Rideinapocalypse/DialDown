part of '../main.dart';

Future<void> recordDaily() async {
  final previous = local('lastCall', '');
  if (previous == day()) return;
  await saveLocal(
    'streak',
    previous == day(DateTime.now().subtract(const Duration(days: 1)))
        ? local('streak', 0) + 1
        : 1,
  );
  await saveLocal('lastCall', day());
}

Widget challenges() => watch(() {
  final date = DateTime.now(),
      calls = data('cotd_scenarios'),
      weeks = data('weekly_challenges');
  final start = DateTime.utc(date.year),
      today = DateTime.utc(date.year, date.month, date.day);
  final index = today.difference(start).inDays;
  final call = calls[(index + 1) % calls.length],
      week = weeks[(index ~/ 7) % weeks.length];
  final tomorrow = DateTime(date.year, date.month, date.day + 1);
  final left = tomorrow.difference(date);
  bool isCall(Data p) =>
      (p['tags'] ?? []).contains('CallOfTheDay') ||
      p['title'].toString().contains('Call of the Day');
  bool onDay(Data p, DateTime d) =>
      p['created_at'] != null &&
      day(DateTime.parse(p['created_at']).toLocal()) == day(d);
  final yesterday =
      community.posts
          .where(
            (p) =>
                isCall(p) &&
                onDay(p, DateTime(date.year, date.month, date.day - 1)),
          )
          .toList()
        ..sort((a, b) => (b['csat'] as int? ?? 0).compareTo(a['csat'] ?? 0));
  final streak =
      [
        day(),
        day(date.subtract(const Duration(days: 1))),
      ].contains(local('lastCall', ''))
      ? local('streak', 0)
      : 0;
  return Column(
    children: [
      for (final daily in [true, false])
        Builder(
          builder: (_) {
            final tag = daily ? 'CallOfTheDay' : week['tag'];
            final participants =
                community.posts
                    .where(
                      (p) => daily
                          ? isCall(p) && onDay(p, date)
                          : (p['tags'] ?? []).contains(tag),
                    )
                    .toList()
                  ..sort(
                    (a, b) =>
                        (b['csat'] as int? ?? 0).compareTo(a['csat'] ?? 0),
                  );
            final title = daily
                ? "📞 ${tr('Call of the Day')} · ${call['caller']}"
                : "${week['emoji']} ${week['title']}";
            return panel([
              hint(
                daily
                    ? '$streak ${localText('day streak • next call in', 'Tage in Folge • nächster Anruf in', 'günlük seri • sonraki çağrı')} ${left.inHours}h ${left.inMinutes % 60}m'
                    : "${tr('Week')} ${week['week']} • #$tag",
              ),
              if (daily && yesterday.isNotEmpty)
                TextButton(
                  onPressed: () => viewPost(yesterday.first),
                  child: Text(
                    "${tr('Yesterday’s top reply')} · @${yesterday.first['author']}",
                  ),
                ),
              heading(title),
              Text(daily ? call['scenario'] : week['prompt']),
              gap,
              if (daily)
                Text(
                  call['challenge'],
                  style: const TextStyle(color: lavender),
                ),
              gap,
              FilledButton(
                onPressed: () => compose(title: title, tags: tag, daily: daily),
                child: Text(tr('Share your approach')),
              ),
              if (participants.isNotEmpty) ...[
                hint(
                  "${tr('Top response')} • @${participants.first['author']}",
                ),
                for (final p in participants)
                  ListTile(
                    title: Text(p['title']),
                    subtitle: hint("@${p['author']}"),
                    onTap: () => viewPost(p),
                  ),
              ],
            ]);
          },
        ),
    ],
  );
});
