part of '../main.dart';

Widget reviewsPage() {
  String query = '', filter = 'All';
  return StatefulBuilder(
    builder: (context, set) => watch(() {
      final list = [...rows(local('reviews', [])), ...data('company_reviews')];
      final visible = list
          .where(
            (r) =>
                r['company'].toString().toLowerCase().contains(query) &&
                (filter == 'All' || filter == r['company']),
          )
          .toList();
      return frame(
        tr('Company reviews'),
        stack([
          field(tr('Find company'), (v) => set(() => query = v.toLowerCase())),
          choices(
            ['All', ...list.map((r) => r['company'] as String)],
            filter,
            (v) => set(() => filter = v),
          ),
          if (visible.isNotEmpty)
            heading(
              "★ ${(visible.fold<double>(0, (s, r) => s + r['rating']) / visible.length).toStringAsFixed(1)} · ${visible.length} ${tr('Reviews')}",
            ),
          FilledButton(
            onPressed: writeReview,
            child: Text(tr('Write a local review')),
          ),
          gap,
          for (final company in visible.map((r) => r['company']).toSet()) ...[
            heading(company),
            if (content['external_ratings'][company] != null)
              Builder(
                builder: (_) {
                  final r = content['external_ratings'][company];
                  return TextButton(
                    onPressed: () => external(r['source_url']),
                    child: Text(
                      "Glassdoor · ★ ${r['glassdoor']} · ${r['reviews']} ${tr('Reviews')} · ${r['recommend']}% ${tr('Would recommend')} ↗",
                    ),
                  );
                },
              ),
            for (final r in visible.where((v) => v['company'] == company))
              panel([
                hint(
                  "${r['source'] == 'local' ? tr('On this device') : tr('Sample')} · ${r['date']} · ${r['location']}",
                ),
                heading("★ ${r['rating']}  ${r['role']}"),
                hint(
                  "${r['tenure']} · ${r['recommended'] == true ? tr('Recommended') : tr('Would not recommend')}",
                ),
                gap,
                Text("+  ${r['pros']}"),
                gap,
                Text("−  ${r['cons']}"),
                ExpansionTile(
                  title: Text(tr('Breakdown')),
                  children: [
                    for (final e in (r['scores'] as Map).entries)
                      ListTile(
                        title: Text(tr(e.key)),
                        trailing: Text('${e.value}/5'),
                      ),
                  ],
                ),
              ]),
          ],
        ]),
      );
    }),
  );
}

void writeReview() {
  final entry = <String, dynamic>{
    'source': 'local',
    'date': day(),
    'recommended': true,
  };
  final scores = {
    for (final key in ['management', 'salary', 'remote', 'wlb', 'growth'])
      key: 3,
  };
  push(
    StatefulBuilder(
      builder: (c, set) => frame(
        tr('Review your workplace'),
        stack([
          hint(
            tr(
              'Private on this device. The existing app has no reviews table.',
            ),
          ),
          gap,
          for (final k in [
            'company',
            'role',
            'location',
            'tenure',
            'pros',
            'cons',
          ])
            field(tr(k), (v) => entry[k] = v.trim()),
          for (final e in scores.entries) ...[
            Text('${tr(e.key)} • ${e.value}/5'),
            Slider(
              value: e.value.toDouble(),
              min: 1,
              max: 5,
              divisions: 4,
              onChanged: (v) => set(() => scores[e.key] = v.round()),
            ),
          ],
          SwitchListTile(
            title: Text(tr('Would recommend')),
            value: entry['recommended'],
            onChanged: (v) => set(() => entry['recommended'] = v),
          ),
          FilledButton(
            onPressed: () async {
              if ([
                'company',
                'role',
                'location',
                'tenure',
                'pros',
                'cons',
              ].any((k) => (entry[k] ?? '').isEmpty)) {
                toast(tr('Complete all fields.'));
                return;
              }
              await saveLocal('reviews', [
                {
                  ...entry,
                  'scores': scores,
                  'rating': scores.values.reduce((a, b) => a + b) / 5,
                },
                ...local('reviews', []),
              ]);
              if (c.mounted) back();
            },
            child: Text(tr('Save review')),
          ),
        ]),
      ),
    ),
  );
}
