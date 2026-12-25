part of 'library.dart';

Widget coachCard(Map r, BuildContext context) => ExpansionTile(
  key: ObjectKey(r),
  title: Text(r['topic']),
  subtitle: Text("${r['coach']} · ${r['title']}"),
  childrenPadding: const EdgeInsets.all(16),
  children: [
    SelectableText(r['message']),
    const SizedBox(height: 16),
    SelectableText(
      r['tip'],
      style: TextStyle(color: Theme.of(context).colorScheme.primary),
    ),
  ],
);
