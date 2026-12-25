part of '../main.dart';

Future<Data> request(String url) async {
  if (demo) throw 'Offline';
  final result = await http
      .get(Uri.parse(url))
      .timeout(const Duration(seconds: 7));
  if (result.statusCode != 200) throw 'Service unavailable';
  return jsonDecode(utf8.decode(result.bodyBytes));
}

class Listings extends StatefulWidget {
  final bool jobs;
  const Listings({this.jobs = false, super.key});
  @override
  State<Listings> createState() => _ListingsState();
}

class _ListingsState extends State<Listings> {
  List<Data> live = [];
  String query = '', filter = 'All';
  bool loading = false;
  int tip = 0;
  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    if (loading) return;
    setState(() => loading = true);
    try {
      final result = await request(
        widget.jobs
            ? 'https://remotive.com/api/remote-jobs?category=customer-support&limit=24'
            : 'https://api.rss2json.com/v1/api.json?rss_url=https%3A%2F%2Fwww.cxtoday.com%2Ffeed%2F&count=8',
      );
      live = widget.jobs
          ? rows(result['jobs'])
          : rows(result['items'])
                .map(
                  (n) => <String, dynamic>{
                    'title': n['title'],
                    'cat': 'CX Today',
                    'desc': plain(n['description']),
                    'date': date(n['pubDate']),
                    'source': 'CX Today',
                    'url': n['link'],
                  },
                )
                .toList();
    } catch (_) {
      live = [];
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tips = data('tips'), jobs = widget.jobs;
    final list = [
      ...live,
      for (final item
          in (jobs
              ? [...data('tr_jobs_data'), ...data('jobs_data')]
              : data('news_items')))
        {...item, 'example': true},
    ];
    String category(Data r) => jobs
        ? (r['language'] == 'tr' ? 'Türkiye' : r['job_type'] ?? 'Remote')
        : r['cat'] ?? 'Industry';
    final filtered = list.where(
      (n) =>
          (filter == 'All' || filter == category(n)) &&
          n.values.join(' ').toLowerCase().contains(query),
    );
    return RefreshIndicator(
      onRefresh: refresh,
      child: stack([
        Row(
          children: [
            Expanded(
              child: heading(
                jobs ? tr('Customer support jobs') : tr('Industry news'),
              ),
            ),
            IconButton(onPressed: refresh, icon: const Icon(Icons.refresh)),
          ],
        ),
        if (!jobs) ...[
          panel([
            hint(tr('SHIFT TIP')),
            heading(tips[tip]['text']),
            Text(tips[tip]['author']),
            TextButton(
              onPressed: () => setState(() => tip = (tip + 1) % tips.length),
              child: Text(tr('Next tip')),
            ),
          ]),
          wellbeing(),
        ],
        if (loading)
          const LinearProgressIndicator()
        else if (live.isEmpty)
          hint(
            tr('Showing bundled examples. Pull down to retry live results.'),
          ),
        gap,
        field(tr('Search'), (v) => setState(() => query = v.toLowerCase())),
        choices(
          ['All', ...list.map(category)],
          filter,
          (v) => setState(() => filter = v),
        ),
        if (filtered.isEmpty) hint(tr('No matches')),
        for (final n in filtered)
          if (jobs)
            jobCard(n)
          else
            panel([
              hint(
                "${n['source']} · ${n['date']}${n['example'] == true ? ' · ${tr('Archive')}' : ''}",
              ),
              heading(plain(n['title'])),
              Text(n['desc'], maxLines: 5, overflow: TextOverflow.ellipsis),
              TextButton(
                onPressed: () => external(n['url']),
                child: Text(tr('Read article ↗')),
              ),
            ]),
      ]),
    );
  }
}

Widget newsPage() => const Listings();
Widget wellbeing() => watch(() {
  final moods = Data.from(local('mood', {})), today = moods[day()];
  final labels = {
    'great': '😄',
    'good': '🙂',
    'meh': '😐',
    'tough': '😔',
    'burnout': '😓',
  };
  return panel([
    heading(tr('How is your shift going?')),
    Wrap(
      children: [
        for (final entry in labels.entries)
          IconButton(
            tooltip: entry.key,
            onPressed: () => saveLocal('mood', {...moods, day(): entry.key}),
            icon: Text(entry.value, style: const TextStyle(fontSize: 24)),
          ),
      ],
    ),
    if (today != null) Text(content['mood_responses'][today]['msg']),
    gap,
    hint(tr('Your last 7 days • stored locally')),
    Text(
      [
        for (int i = 6; i >= 0; i--)
          labels[moods[day(DateTime.now().subtract(Duration(days: i)))]] ?? '·',
      ].join('    '),
    ),
    ExpansionTile(
      title: Text(tr('Team mood • sample')),
      children: [
        for (final k in labels.keys)
          ListTile(
            title: Text(k),
            subtitle: LinearProgressIndicator(
              value: content['team_mood'][k] / 100,
            ),
          ),
      ],
    ),
  ]);
});
