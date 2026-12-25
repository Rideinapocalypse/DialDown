part of 'library.dart';

Widget dictionaryCard(Map r) => ExpansionTile(
  key: ObjectKey(r),
  title: Text(r['term']),
  subtitle: Text(r['full']),
  childrenPadding: const EdgeInsets.all(16),
  children: [SelectableText(r['definition'])],
);
