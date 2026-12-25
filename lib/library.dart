import 'language.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'templates.dart';
part 'dictionary.dart';
part 'coach.dart';

String fill(String text, Map<String, String> fields) =>
    text.replaceAllMapped(RegExp(r'\[([^\]]+)\]'), (m) {
      final value = fields[m[1]];
      return value == null || value.isEmpty ? m[0]! : value;
    });

class Library extends StatefulWidget {
  final String section;
  final List<Map> rows;
  final VoidCallback? onUse;
  final List<Map> originals;
  const Library(
    this.section,
    this.rows, {
    super.key,
    this.onUse,
    this.originals = const [],
  });
  @override
  State<Library> createState() => _LibraryState();
}

class _LibraryState extends State<Library> {
  String query = '', category = 'All', channel = 'All';
  late final rows = widget.rows;
  bool get templates => widget.section == 'templates';
  bool get coach => widget.section == 'coach';
  String categoryOf(Map row) => row['cat'] ?? row['category'] ?? 'All';
  late final storage = SharedPreferencesAsync();
  bool loaded = false;
  @override
  void initState() {
    super.initState();
    if (templates) load();
  }

  late final locale = languageCode.value;
  String get templateKey =>
      locale == 'en' ? 'dialdown.templates' : 'dialdown.templates.$locale';
  Future<void> load() async {
    final saved = await storage.getString(templateKey);
    if (!mounted) return;
    setState(() {
      if (saved != null) {
        final stored = List<Map>.from(jsonDecode(saved));
        // Replace only unchanged English starter text in older translated caches.
        for (final item in stored) {
          if (item['id'] == null) continue;
          final original = widget.originals
              .where((r) => r['id'] == item['id'])
              .firstOrNull;
          final translated = rows
              .where((r) => r['id'] == item['id'])
              .firstOrNull;
          if (original == null || translated == null) continue;
          for (final field in ['name', 'body']) {
            if (item[field] == original[field]) item[field] = translated[field];
          }
        }
        rows
          ..clear()
          ..addAll(stored);
      }
      loaded = true;
    });
  }

  String _normalize(String value) =>
      value.toLowerCase().replaceAll('i\u0307', 'i').replaceAll('ı', 'i');
  void updateEditor(VoidCallback fn) => setState(fn);
  @override
  Widget build(BuildContext context) {
    final filtered = rows.where(
      (r) =>
          (category == 'All' || categoryOf(r) == category) &&
          (channel == 'All' || r['channels'][channel] == true) &&
          _normalize(
            '${r.values.join(' ')} ${tr(categoryOf(r))}',
          ).contains(query),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          decoration: InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: tr('Search'),
          ),
          onChanged: (v) => setState(() => query = _normalize(v.trim())),
        ),
        if (templates)
          Row(
            children: [
              DropdownButton(
                value: channel,
                items: [
                  for (final c in ['All', 'email', 'chat', 'phone'])
                    DropdownMenuItem(
                      value: c,
                      child: Text(c == 'All' ? tr('All channels') : tr(c)),
                    ),
                ],
                onChanged: (v) => setState(() => channel = v!),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: loaded ? () => edit() : null,
                icon: const Icon(Icons.add),
                label: Text(tr('New')),
              ),
            ],
          ),
        if (!coach)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final c in {'All', ...rows.map(categoryOf)})
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(tr(c)),
                      selected: category == c,
                      onSelected: (_) => setState(() => category = c),
                    ),
                  ),
              ],
            ),
          ),
        if (filtered.isEmpty) Center(child: Text(tr('No matches'))),
        for (final r in filtered)
          Card(
            child: templates
                ? ListTile(
                    title: Text(r['name']),
                    subtitle: Text(
                      r['body'],
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => use(r),
                    onLongPress: () async {
                      await Clipboard.setData(ClipboardData(text: r['body']));
                      widget.onUse?.call();
                      if (context.mounted)
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(tr('Template copied'))),
                        );
                    },
                    trailing: IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: loaded ? () => edit(r) : null,
                    ),
                  )
                : coach
                ? coachCard(r, context)
                : dictionaryCard(r),
          ),
      ],
    );
  }
}
