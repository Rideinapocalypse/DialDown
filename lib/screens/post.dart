part of '../main.dart';

void compose({
  Data? post,
  String title = '',
  String body = '',
  String tags = '',
  bool daily = false,
}) {
  if (!signed()) return;
  var subject = post?['title'] ?? title,
      text = post?['body'] ?? body,
      labels = post?['tags']?.join(', ') ?? tags;
  final savedRole = (post?['role'] as String?)?.trim();
  final profileRole = (community.user['role'] as String?)?.trim();
  final knownRole = (savedRole?.isNotEmpty ?? false) ? savedRole : profileRole;
  final needsRole = knownRole == null || knownRole.isEmpty;
  String role = needsRole ? 'agent-inbound' : knownRole;
  String? message;
  String? image = post?['image_url'];
  String language = post?['language'] ?? languageCode.value;
  bool busy = false;
  _popup(
    StatefulBuilder(
      builder: (c, update) => _formDialog(
        c,
        post == null ? tr('Share your know-how') : tr('Edit post'),
        Icons.edit_note_rounded,
        [
          Row(
            children: [
              avatar(me),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '@$me',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    if (!needsRole) hint(showRole(role)),
                  ],
                ),
              ),
            ],
          ),
          if (needsRole) ...[
            gap,
            hint(tr('Role')),
            roles(role, (v) => update(() => role = v)),
          ],
          gap,
          field(tr('Title'), (v) => subject = v, value: subject, limit: 180),
          field(tr('Your story'), (v) => text = v, value: text, lines: 5),
          field(
            tr('Tags separated by commas'),
            (v) => labels = v,
            value: labels,
          ),
          hint(tr('Language')),
          choices(
            languages.keys,
            language,
            (v) => update(() => language = v),
            label: (k) => languages[k]!,
          ),
          if (image != null) photo(image),
          TextButton.icon(
            icon: Icon(image == null ? Icons.image_outlined : Icons.close),
            label: Text(
              image == null ? tr('Attach image') : tr('Remove image'),
            ),
            onPressed: () => attempt(() async {
              final next = image == null ? await imageFile() : null;
              if (c.mounted) update(() => image = next);
            }),
          ),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    update(() {
                      busy = true;
                      message = null;
                    });
                    try {
                      if (subject.trim().isEmpty || text.trim().isEmpty)
                        throw tr('Add a title and message.');
                      final record = {
                        'title': subject.trim(),
                        'body': text.trim(),
                        'role': role,
                        'language': language,
                        'tags': labels
                            .split(',')
                            .map((t) => t.trim().replaceFirst('#', ''))
                            .where((t) => t.isNotEmpty)
                            .toSet()
                            .toList(),
                        'image_url': image,
                      };
                      if (post == null) {
                        final created = await db
                            .from('posts')
                            .insert({
                              ...record,
                              'author': me,
                              'csat': 0,
                              'dsat': 0,
                            })
                            .select()
                            .single();
                        community.posts.insert(0, {
                          ...created,
                          'comments': <dynamic>[],
                        });
                        if (daily) await recordDaily();
                      } else {
                        await db
                            .from('posts')
                            .update(record)
                            .eq('id', post['id'])
                            .eq('author', me)
                            .select('id')
                            .single();
                        post.addAll(record);
                      }
                      community.refresh();
                      unawaited(achievements());
                      toast(tr('Post saved'));
                      if (c.mounted) Navigator.pop(c);
                    } catch (e) {
                      if (c.mounted)
                        update(() {
                          busy = false;
                          message = e is PostgrestException
                              ? e.message
                              : e.toString();
                        });
                    }
                  },
            child: Text(post == null ? tr('Publish') : tr('Save changes')),
          ),
        ],
        busy: busy,
        width: 620,
        message: message,
      ),
    ),
    dismissible: false,
  );
}

void viewPost(Data post) {
  final read = List<String>.from(local('read', []));
  if (me.isNotEmpty && !read.contains(postKey(post)))
    saveLocal('read', [...read, postKey(post)]).then((_) => achievements());
  late final MaterialPageRoute<void> route;
  route = MaterialPageRoute<void>(
    builder: (_) => watch(() {
      final p =
          community.posts
              .where((v) => postKey(v) == postKey(post))
              .firstOrNull ??
          post;
      final sample = p['sample'] == true;
      final comments = rows(p['comments']);
      return frame(
        tr('Discussion'),
        stack([
          postCard(
            p,
            full: true,
            onDeleted: () {
              if (route.isActive) route.navigator?.removeRoute(route);
            },
          ),
          heading('${tr('Replies')} · ${comments.length}'),
          if (sample)
            hint(
              tr(
                'Sample discussion • your replies stay on this screen until the account changes.',
              ),
            ),
          _ReplyField(p),
          gap,
          for (final r in comments)
            panel([
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text("@${r['author']}"),
                leading: avatar(r['author']),
                onTap: () => viewProfile(r['author']),
              ),
              SelectableText(r['text'] ?? ''),
              if (me == r['author'] && (r['id'] != null || sample))
                Row(
                  children: [
                    TextButton(
                      onPressed: () => attempt(() async {
                        final text = await prompt(
                          tr('Edit reply'),
                          initial: r['text'],
                          lines: 3,
                        );
                        if (text == null || text.isEmpty) return;
                        if (!sample)
                          await db
                              .from('comments')
                              .update({'text': text})
                              .eq('id', r['id'])
                              .eq('author', me)
                              .select('id')
                              .single();
                        r['text'] = text;
                        community.refresh();
                      }),
                      child: Text(tr('Edit')),
                    ),
                    TextButton(
                      onPressed: () => attempt(() async {
                        if (!await confirm(tr('Delete this reply?'))) return;
                        if (!sample)
                          await db
                              .from('comments')
                              .delete()
                              .eq('id', r['id'])
                              .eq('author', me)
                              .select('id')
                              .single();
                        p['comments'].remove(r);
                        community.refresh();
                      }),
                      child: Text(tr('Delete')),
                    ),
                  ],
                ),
            ]),
        ]),
      );
    }),
  );
  _details.push(route);
}
