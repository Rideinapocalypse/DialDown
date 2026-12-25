part of '../main.dart';

Widget inbox({VoidCallback? onPeople}) {
  final names = community.mail.map((r) => other(r)).toSet();
  return RefreshIndicator(
    onRefresh: () => community.social(community.generation),
    child: stack([
      Row(
        children: [
          Expanded(child: heading(tr('Messages'))),
          IconButton(
            onPressed: onPeople ?? () => push(peoplePage()),
            tooltip: tr('New message'),
            icon: const Icon(Icons.edit_square),
          ),
        ],
      ),
      if (names.isEmpty)
        TextButton(
          onPressed: onPeople ?? () => push(peoplePage()),
          child: Text(tr('Start a conversation')),
        ),
      for (final name in names)
        Builder(
          builder: (_) {
            final messages = community.mail.where((r) => other(r) == name);
            final n = messages
                .where((r) => r['sender_username'] == name && r['read'] != true)
                .length;
            return ListTile(
              leading: avatar(name),
              title: Text('@$name'),
              subtitle: Text(
                messages.first['body'],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Badge.count(count: n, isLabelVisible: n > 0),
              onTap: () => _openDetail(Chat(name)),
            );
          },
        ),
    ]),
  );
}

class Chat extends StatefulWidget {
  final String name;
  const Chat(this.name, {super.key});
  @override
  State<Chat> createState() => _ChatState();
}

class _ChatState extends State<Chat> {
  final input = TextEditingController();
  bool sending = false, reading = false;
  List<Data> get messages =>
      community.mail.where((r) => other(r) == widget.name).toList();
  @override
  void initState() {
    super.initState();
    community.addListener(mark);
    mark();
  }

  Future<void> mark() async {
    if (reading || !mounted || me.isEmpty) return;
    final unread = messages
        .where((r) => r['sender_username'] == widget.name && r['read'] != true)
        .toList();
    if (unread.isEmpty) return;
    reading = true;
    await attempt(() async {
      await db
          .from('messages')
          .update({'read': true})
          .eq('recipient_username', me)
          .inFilter('id', unread.map((r) => r['id']).toList());
      for (final r in unread) {
        r['read'] = true;
      }
      community.refresh();
    });
    reading = false;
  }

  @override
  void dispose() {
    community.removeListener(mark);
    input.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final text = input.text.trim();
    if (text.isEmpty || sending) return;
    setState(() => sending = true);
    await attempt(() async {
      await db.from('messages').insert({
        'sender_username': me,
        'recipient_username': widget.name,
        'body': text,
      });
      if (mounted) input.clear();
      await community.notify(widget.name, 'dm', '@$me sent you a message');
      await community.social(community.generation);
    });
    if (mounted) setState(() => sending = false);
  }

  @override
  Widget build(BuildContext context) => watch(
    () => frame(
      '@${widget.name}',
      Column(
        children: [
          hint(status(widget.name)),
          Expanded(
            child: ListView(
              reverse: true,
              padding: const EdgeInsets.all(12),
              children: [
                for (final msg in messages)
                  Align(
                    alignment: msg['sender_username'] == me
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Card(
                      color: msg['sender_username'] == me
                          ? const Color(0xff543324)
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SelectableText(msg['body']),
                            hint(
                              "${date(msg['created_at'])} ${msg['read'] == true && msg['sender_username'] == me ? '✓✓' : ''}",
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: input,
                    maxLines: 4,
                    minLines: 1,
                    decoration: InputDecoration(hintText: tr('Message')),
                  ),
                ),
                IconButton(
                  onPressed: sending ? null : send,
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
