part of '../main.dart';

Map<String, (IconData, String)> get _statusOptions => {
  '🟢': (Icons.circle, tr('Online')),
  '☕': (
    Icons.local_cafe_outlined,
    localText('Coffee break', 'Kaffeepause', 'Kahve molası'),
  ),
  '🎧': (
    Icons.headset_mic_outlined,
    localText('On shift', 'Im Dienst', 'Vardiyada'),
  ),
  '😴': (
    Icons.bedtime_off_outlined,
    localText('Resting', 'Ruhepause', 'Dinleniyor'),
  ),
  '📞': (
    Icons.phone_in_talk_outlined,
    localText('On a call', 'Im Gespräch', 'Görüşmede'),
  ),
  '💡': (Icons.lightbulb_outline, localText('Idea', 'Idee', 'Fikir')),
  '🔥': (
    Icons.local_fire_department_outlined,
    localText('On fire', 'In Bestform', 'Formda'),
  ),
  '🏝️': (
    Icons.beach_access_outlined,
    localText('Vacation', 'Im Urlaub', 'Tatilde'),
  ),
  '⛔': (
    Icons.do_not_disturb_on_outlined,
    localText('Do not disturb', 'Bitte nicht stören', 'Rahatsız etmeyin'),
  ),
  '🌙': (
    Icons.bedtime_outlined,
    localText('Night shift', 'Nachtschicht', 'Gece vardiyası'),
  ),
};

Data? presenceOf(String name) =>
    community.presence.where((p) => p['username'] == name).firstOrNull;
String status(String name) {
  final p = presenceOf(name);
  final seen = DateTime.tryParse(p?['last_seen'] ?? '');
  final minutes = seen == null
      ? 999
      : DateTime.now().difference(seen).inMinutes;
  final String symbol = p?['status_emoji'] ?? '';
  final label = kIsWeb ? (_statusOptions[symbol]?.$2 ?? symbol) : symbol;
  return "${minutes < 2
      ? '🟢 ${tr('Online')}'
      : minutes < 10
      ? '🟡 ${tr('Away')}'
      : tr('Offline')}  $label ${p?['status_message'] ?? ''}";
}

Widget profilePage(String name, {ValueChanged<_Section>? open}) => watch(() {
  final p = profile(name), self = me == name;
  final posts = community.posts.where((p) => p['author'] == name);
  return frame(
    '@$name',
    stack([
      panel([
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: avatar(name),
          title: Text(showRole(p['role'])),
          subtitle: hint(
            p['sample'] == true
                ? tr('Sample profile')
                : kIsWeb
                ? status(
                    name,
                  ).replaceFirst(RegExp(r'^[🟢🟡] ', unicode: true), '')
                : status(name),
          ),
        ),
        Text(p['bio'] ?? ''),
        gap,
        hint(
          [
            p['location'],
            p['tenure'],
            date(p['joined_at'] ?? p['joined']),
          ].where((s) => s != null && s != '').join('  ·  '),
        ),
        gap,
        hint(
          '${posts.length} ${tr('Posts')} • ${posts.fold<int>(0, (n, r) => n + (r['csat'] as int? ?? 0))} ${localText('positive votes', 'positive Stimmen', 'olumlu oy')}',
        ),
        if (self) ...[
          Wrap(
            children: [
              TextButton(
                onPressed: editProfile,
                child: Text(tr('Edit profile')),
              ),
              TextButton(
                onPressed: editStatus,
                child: Text(
                  localText(
                    'Change status',
                    'Status ändern',
                    'Durumu değiştir',
                  ),
                ),
              ),
              TextButton(
                onPressed: changePassword,
                child: Text(tr('Password')),
              ),
              TextButton(
                onPressed: () {
                  if (open != null) {
                    open(_Section.people);
                  } else {
                    push(peoplePage());
                  }
                },
                child: Text(
                  '${tr('Friends')} (${community.friends.where((f) => f['status'] == 'accepted').length})',
                ),
              ),
            ],
          ),
          TextButton.icon(
            onPressed: () {
              if (open != null) {
                open(_Section.saved);
              } else {
                push(frame(tr('Saved posts'), const Feed(saved: true)));
              }
            },
            icon: const Icon(Icons.bookmark_outline),
            label: Text(tr('Saved posts')),
          ),
          badgeShelf(),
        ] else if (p['sample'] != true) ...[
          friendControls(name),
          if (me.isNotEmpty) MemberFriends(name),
        ],
      ]),
      for (final r in posts) postCard(r),
    ]),
  );
});

void editProfile() => _popup(const _ProfileDialog());
void editStatus() => _popup(const _ProfileDialog(statusOnly: true));

class _ProfileDialog extends StatefulWidget {
  final bool statusOnly;
  const _ProfileDialog({this.statusOnly = false});
  @override
  State<_ProfileDialog> createState() => _ProfileDialogState();
}

class _ProfileDialogState extends State<_ProfileDialog> {
  late final String account;
  late String bio, location, tenure, role, color, emoji, message;
  String? url, error;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    account = me;
    final p = community.user;
    bio = p['bio'] ?? '';
    location = p['location'] ?? '';
    tenure = p['tenure'] ?? '';
    role = p['role'] ?? 'agent-inbound';
    color = p['color'] ?? '#ff5f1f';
    url = p['avatar_url'];
    final presence = presenceOf(account);
    emoji = presence?['status_emoji'] ?? '🟢';
    message = presence?['status_message'] ?? '';
  }

  Future<void> choosePhoto() async {
    try {
      final selected = await imageFile();
      if (mounted && selected != null)
        setState(() {
          url = selected;
          error = null;
        });
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  Future<void> save({bool clear = false}) async {
    if (busy || me != account || account.isEmpty) return;
    final id = uid;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (widget.statusOnly) {
        final values = {
          'status_emoji': clear ? '' : emoji,
          'status_message': clear ? '' : message,
        };
        await community.ping(values);
        if (me != account || uid != id) return;
        final current = presenceOf(account);
        if (current == null) {
          community.presence.add({
            'username': account,
            'last_seen': now(),
            ...values,
          });
        } else {
          current.addAll({...values, 'last_seen': now()});
        }
      } else {
        final updated = await db
            .from('profiles')
            .update({
              'bio': bio,
              'location': location,
              'tenure': tenure,
              'color': color,
              'role': role,
              'avatar_url': url,
            })
            .eq('id', id!)
            .select()
            .single();
        if (me != account || uid != id) return;
        community.user = updated;
        community.people.removeWhere((r) => r['username'] == account);
        community.people.insert(0, updated);
      }
      community.refresh();
      if (mounted && ModalRoute.of(context)?.isCurrent == true)
        Navigator.pop(context);
    } catch (e) {
      if (mounted)
        setState(() {
          busy = false;
          error = localText(
            'Could not save your changes. Please try again.',
            'Speichern fehlgeschlagen. Bitte versuche es erneut.',
            'Değişiklikler kaydedilemedi. Lütfen tekrar deneyin.',
          );
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final editingStatus = widget.statusOnly;
    return _formDialog(
      context,
      editingStatus
          ? localText('Change status', 'Status ändern', 'Durumu değiştir')
          : tr('Edit profile'),
      editingStatus
          ? Icons.chat_bubble_outline_rounded
          : Icons.manage_accounts_outlined,
      [
        AbsorbPointer(
          absorbing: busy,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: editingStatus
                ? [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final option in _statusOptions.keys)
                          ChoiceChip(
                            label: kIsWeb
                                ? Tooltip(
                                    message: _statusOptions[option]!.$2,
                                    child: Icon(
                                      _statusOptions[option]!.$1,
                                      size: 20,
                                      color: emoji == option
                                          ? accent
                                          : Colors.white70,
                                    ),
                                  )
                                : Text(
                                    option,
                                    style: const TextStyle(fontSize: 19),
                                  ),
                            selected: emoji == option,
                            showCheckmark: false,
                            onSelected: (selected) =>
                                setState(() => emoji = selected ? option : ''),
                          ),
                      ],
                    ),
                    gap,
                    field(
                      tr('Message'),
                      (v) => message = v,
                      value: message,
                      limit: 90,
                    ),
                  ]
                : [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: Color(
                            int.tryParse(
                                  color.replaceFirst('#', 'ff'),
                                  radix: 16,
                                ) ??
                                0xffff5f1f,
                          ),
                          child: url == null || url!.isEmpty
                              ? Text(
                                  account.isEmpty
                                      ? ''
                                      : account.characters.first.toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                  ),
                                )
                              : ClipOval(
                                  child: SizedBox.square(
                                    dimension: 60,
                                    child: photo(url, height: 60),
                                  ),
                                ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Wrap(
                            children: [
                              TextButton.icon(
                                onPressed: choosePhoto,
                                icon: const Icon(
                                  Icons.add_a_photo_outlined,
                                  size: 18,
                                ),
                                label: Text(tr('Choose avatar')),
                              ),
                              if (url?.isNotEmpty == true)
                                TextButton(
                                  onPressed: () => setState(() => url = null),
                                  child: Text(tr('Remove avatar')),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    gap,
                    field(tr('Bio'), (v) => bio = v, value: bio, lines: 3),
                    field(tr('Location'), (v) => location = v, value: location),
                    field(tr('Experience'), (v) => tenure = v, value: tenure),
                    InputDecorator(
                      decoration: InputDecoration(
                        labelText: tr('Role'),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: role,
                          isExpanded: true,
                          items: [
                            for (final r in {
                              role,
                              ...data('roles').map((r) => r['id'] as String),
                            })
                              DropdownMenuItem(
                                value: r,
                                child: Text(
                                  showRole(r),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => role = v);
                          },
                        ),
                      ),
                    ),
                    gap,
                    Wrap(
                      children: [
                        for (final hex in [
                          '#ff5f1f',
                          '#4f9eff',
                          '#a78bfa',
                          '#3ddc84',
                          '#f472b6',
                          '#e05252',
                        ])
                          IconButton(
                            tooltip: hex,
                            onPressed: () => setState(() => color = hex),
                            icon: Icon(
                              color == hex ? Icons.check_circle : Icons.circle,
                              color: Color(
                                int.parse(
                                  hex.replaceFirst('#', 'ff'),
                                  radix: 16,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    gap,
                  ],
          ),
        ),
        FilledButton(
          onPressed: busy ? null : () => save(),
          child: Text(tr(editingStatus ? 'Save status' : 'Save profile')),
        ),
        if (editingStatus)
          TextButton(
            onPressed: busy ? null : () => save(clear: true),
            child: Text(tr('Clear status')),
          ),
      ],
      width: editingStatus ? 400 : 510,
      busy: busy,
      message: error,
    );
  }
}
