part of '../main.dart';

String other(Data item, [String sender = 'sender_username']) =>
    item[sender] == me ? item['recipient_username'] : item[sender];
Data? friendship(String name) => community.friends
    .where((r) => other(r, 'requester_username') == name)
    .firstOrNull;
Widget friendControls(String name) {
  final f = friendship(name);
  final received = f?['recipient_username'] == me;
  return Wrap(
    children: [
      for (final action
          in f == null
              ? ['Add friend']
              : f['status'] == 'accepted'
              ? ['Remove friend']
              : received
              ? ['Accept', 'Decline']
              : ['Cancel request'])
        TextButton(
          onPressed: () => attempt(() async {
            if (!signed()) return;
            if (f == null) {
              await db.from('friends').insert({
                'requester_username': me,
                'recipient_username': name,
                'status': 'pending',
              });
              await community.notify(
                name,
                'friend_request',
                '@$me sent you a friend request',
              );
            } else {
              final pair = {
                'requester_username': f['requester_username'],
                'recipient_username': f['recipient_username'],
              };
              if (action == 'Accept') {
                await db
                    .from('friends')
                    .update({'status': 'accepted'})
                    .match(pair.cast<String, Object>());
                await community.notify(
                  name,
                  'friend_accepted',
                  '@$me accepted your request',
                );
              } else {
                if (action == 'Remove friend' &&
                    !await confirm(
                      localText(
                        'Remove @$name from friends?',
                        '@$name aus Freundesliste entfernen?',
                        '@$name arkadaşlardan çıkarılsın mı?',
                      ),
                    ))
                  return;
                await db
                    .from('friends')
                    .delete()
                    .match(pair.cast<String, Object>());
              }
            }
            await community.social(community.generation);
          }),
          child: Text(tr(action)),
        ),
      TextButton.icon(
        onPressed: () {
          if (signed()) _openDetail(Chat(name));
        },
        icon: const Icon(Icons.message_outlined),
        label: Text(tr('Message')),
      ),
    ],
  );
}

Widget peoplePage() {
  String query = '', tab = 'People';
  return StatefulBuilder(
    builder: (c, set) => watch(() {
      final names = <String>{
        for (final f in community.friends) other(f, 'requester_username'),
        for (final p in community.people) p['username'],
      }..remove(me);
      return frame(
        tr('People & friends'),
        stack([
          field(
            tr('Search members'),
            (v) => set(() => query = v.toLowerCase()),
          ),
          choices(
            ['People', 'Online', 'Friends', 'Requests'],
            tab,
            (v) => set(() => tab = v),
          ),
          for (final name in names.where(
            (n) =>
                n.toLowerCase().contains(query) &&
                (switch (tab) {
                  'Online' => status(n).startsWith('🟢'),
                  'Friends' => friendship(n)?['status'] == 'accepted',
                  'Requests' => friendship(n)?['status'] == 'pending',
                  _ => true,
                }),
          ))
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: avatar(name),
                    title: Text('@$name'),
                    subtitle: hint(
                      profile(name)['sample'] == true
                          ? tr('Sample member')
                          : status(name),
                    ),
                    onTap: () => viewProfile(name),
                  ),
                  if (tab == 'Requests') friendControls(name),
                ],
              ),
            ),
        ]),
      );
    }),
  );
}

class MemberFriends extends StatefulWidget {
  final String username;
  const MemberFriends(this.username, {super.key});
  @override
  State<MemberFriends> createState() => _MemberFriendsState();
}

class _MemberFriendsState extends State<MemberFriends> {
  Future<List<String>>? request;
  Future<List<String>> load() async {
    final name = widget.username;
    final contacts = <String>{};
    for (final column in ['requester_username', 'recipient_username']) {
      final records = await db
          .from('friends')
          .select('requester_username,recipient_username')
          .eq(column, name)
          .eq('status', 'accepted');
      for (final row in records) {
        contacts.add(
          row[column == 'requester_username'
              ? 'recipient_username'
              : 'requester_username'],
        );
      }
    }
    return contacts.toList();
  }

  @override
  Widget build(BuildContext context) => ExpansionTile(
    title: Text(tr('Friends')),
    onExpansionChanged: (open) {
      if (open) setState(() => request ??= load());
    },
    children: [
      FutureBuilder<List<String>>(
        future: request,
        builder: (context, result) {
          if (result.hasError) return hint(tr('Friends unavailable.'));
          if (!result.hasData) return const LinearProgressIndicator();
          if (result.data!.isEmpty) return hint(tr('No visible friends.'));
          return Column(
            children: [
              for (final name in result.data!)
                ListTile(
                  leading: avatar(name),
                  title: Text('@$name'),
                  onTap: () => viewProfile(name),
                ),
            ],
          );
        },
      ),
    ],
  );
}
