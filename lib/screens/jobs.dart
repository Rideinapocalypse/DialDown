part of '../main.dart';

Widget jobsPage() => frame(tr('Opportunities'), const Listings(jobs: true));
Widget jobCard(Data j) => panel([
  hint(
    "${j['example'] == true ? tr('Sample') : 'Remotive'} • ${j['company_name']} · ${date(j['publication_date'])}",
  ),
  heading(j['title']),
  Text(
    [
      j['candidate_required_location'],
      j['job_type'],
      j['salary'],
    ].where((s) => s != null && s != '').join(' · '),
  ),
  ExpansionTile(
    title: Text(tr('Description')),
    children: [Text(plain(j['description']))],
  ),
  Wrap(
    children: [
      TextButton(
        onPressed: () => external(j['url']),
        child: Text(tr('View listing ↗')),
      ),
      TextButton(
        onPressed: () => referral(j),
        child: Text(tr('Request referral')),
      ),
    ],
  ),
]);
void referral(Data j) {
  String name = me, experience = community.user['tenure'] ?? '', why = '';
  push(
    StatefulBuilder(
      builder: (context, set) {
        final english =
            "Hi, I’m $name. I’m interested in the ${j['title']} role at ${j['company_name']}. ${experience.isEmpty ? '' : 'My experience: $experience.'} $why Would you be open to referring me? Thanks!\n${j['url'] ?? ''}";
        final text = localText(
          english,
          "Hallo, ich bin $name. Ich interessiere mich für die Stelle ${j['title']} bei ${j['company_name']}. ${experience.isEmpty ? '' : 'Meine Erfahrung: $experience.'} $why Könntest du mich dafür empfehlen? Vielen Dank!\n${j['url'] ?? ''}",
          "Merhaba, ben $name. ${j['company_name']} şirketindeki ${j['title']} pozisyonuyla ilgileniyorum. ${experience.isEmpty ? '' : 'Deneyimim: $experience.'} $why Bana referans olabilir misiniz? Teşekkürler!\n${j['url'] ?? ''}",
        );
        return frame(
          tr('Referral request'),
          stack([
            field(tr('Name'), (v) => set(() => name = v), value: name),
            field(
              tr('Experience'),
              (v) => set(() => experience = v),
              value: experience,
            ),
            field(tr('Why this role?'), (v) => set(() => why = v)),
            heading(tr('Preview')),
            SelectableText(text),
            gap,
            FilledButton(
              onPressed: () => copyText(text),
              child: Text(tr('Copy request')),
            ),
          ]),
        );
      },
    ),
  );
}
