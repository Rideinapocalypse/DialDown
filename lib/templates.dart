part of 'library.dart';

extension TemplateActions on _LibraryState {
  Future<void> edit([Map? item]) async {
    String name = item?['name'] ?? '',
        body = item?['body'] ?? '',
        cat = item?['cat'] ?? 'custom';
    final channels = Map<String, dynamic>.from(
      item?['channels'] ?? {'email': true, 'chat': true, 'phone': true},
    );
    final save = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(item == null ? tr('New template') : tr('Edit template')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: name,
                  decoration: InputDecoration(labelText: tr('Name')),
                  onChanged: (v) => update(() => name = v.trim()),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: tr(cat),
                  decoration: InputDecoration(labelText: tr('Category')),
                  onChanged: (v) {
                    final text = v.trim();
                    cat =
                        [
                          'custom',
                          'apology',
                          'closing',
                          'hold',
                          'info',
                          'followup',
                          'escalation',
                        ].where((key) => tr(key) == text).firstOrNull ??
                        text;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: body,
                  minLines: 4,
                  maxLines: 10,
                  decoration: InputDecoration(
                    labelText: tr('Message'),
                    hintText: tr('Hello [Name]'),
                  ),
                  onChanged: (v) => update(() => body = v.trim()),
                ),
                Wrap(
                  children: [
                    for (final key in channels.keys)
                      FilterChip(
                        label: Text(tr(key)),
                        selected: channels[key],
                        onSelected: (v) => update(() => channels[key] = v),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr('Cancel')),
            ),
            FilledButton(
              onPressed:
                  name.isEmpty || body.isEmpty || !channels.containsValue(true)
                  ? null
                  : () => Navigator.pop(context, true),
              child: Text(tr('Save')),
            ),
          ],
        ),
      ),
    );
    if (save != true || !mounted) return;
    updateEditor(() {
      final row = item ?? {};
      row.addAll({
        'name': name,
        'cat': cat.isEmpty ? 'custom' : cat,
        'body': body,
        'channels': channels,
      });
      if (item == null) rows.insert(0, row);
      category = channel = 'All';
    });
    widget.onUse?.call();
    await storage.setString(templateKey, jsonEncode(rows));
  }

  void use(Map row) {
    final String body = row['body'];
    final fields = {
      for (final match in RegExp(r'\[([^\]]+)\]').allMatches(body))
        match[1]!: '',
    };
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(title: Text(row['name'])),
          body: SafeArea(
            child: StatefulBuilder(
              builder: (context, update) => ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  for (final key in fields.keys)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TextField(
                        decoration: InputDecoration(labelText: key),
                        onChanged: (v) => update(() => fields[key] = v),
                      ),
                    ),
                  SelectableText(
                    fill(body, fields),
                    style: const TextStyle(height: 1.6),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    icon: const Icon(Icons.copy),
                    label: Text(tr('Copy message')),
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: fill(body, fields)),
                      );
                      widget.onUse?.call();
                      if (context.mounted)
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(tr('Copied'))));
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
