part of '../main.dart';

String plain(String? html) => (html ?? '')
    .replaceAll(RegExp('<[^>]*>'), ' ')
    .replaceAll('&amp;', '&')
    .replaceAll('&nbsp;', ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

void _showNotifications() => _popup(const _NotificationDialog());

class _NotificationDialog extends StatefulWidget {
  const _NotificationDialog();
  @override
  State<_NotificationDialog> createState() => _NotificationDialogState();
}

class _NotificationDialogState extends State<_NotificationDialog> {
  bool busy = false;
  String? error;

  Future<void> read([Data? note]) async {
    if (busy || me.isEmpty) return;
    final account = me;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (note == null || note['read'] != true) {
        final update = db
            .from('notifications')
            .update({'read': true})
            .eq('recipient_username', account);
        if (note == null) {
          await update;
        } else {
          await update.eq('id', note['id']);
        }
        if (me != account) return;
        for (final current in community.notes) {
          if (note == null || current['id'] == note['id'])
            current['read'] = true;
        }
        community.refresh();
      }
      if (note == null) return;
      final sender = note['sender_username'] as String?;
      final postId = note['post_id'];
      Data? post;
      if (note['type'] != 'dm' && postId != null) {
        post =
            community.posts
                .where(
                  (p) =>
                      p['sample'] != true &&
                      p['id'].toString() == postId.toString(),
                )
                .firstOrNull ??
            await db
                .from('posts')
                .select('*,comments(*)')
                .eq('id', postId)
                .maybeSingle();
      }
      if (!mounted ||
          me != account ||
          ModalRoute.of(context)?.isCurrent != true)
        return;
      if (post == null && (sender == null || sender.isEmpty)) return;
      Navigator.of(context).pop();
      if (post != null) {
        viewPost(post);
      } else if (note['type'] == 'dm') {
        _openDetail(Chat(sender!));
      } else {
        viewProfile(sender!);
      }
    } catch (_) {
      error = localText(
        'Could not update notifications. Please try again.',
        'Benachrichtigungen konnten nicht aktualisiert werden. Bitte versuche es erneut.',
        'Bildirimler güncellenemedi. Lütfen tekrar deneyin.',
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => watch(() {
    final notes = community.notes;
    final count = notes.where((n) => n['read'] != true).length;
    final size = MediaQuery.sizeOf(context);
    return Dialog(
      backgroundColor: const Color(0xff151821),
      insetPadding: EdgeInsets.all(size.width < 520 ? 12 : 28),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _line),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 500, maxHeight: size.height * .8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 8, 10),
              child: Row(
                children: [
                  const Icon(Icons.notifications_none_rounded, color: accent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      tr('Notifications'),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            if (busy)
              const LinearProgressIndicator(minHeight: 2)
            else
              const Divider(height: 2, color: _line),
            Flexible(
              child: ListView.builder(
                primary: false,
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: 10),
                itemCount: notes.length + 1,
                itemBuilder: (_, i) {
                  if (i == 0)
                    return Column(
                      children: [
                        if (error != null)
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                error!,
                                style: const TextStyle(color: accent),
                              ),
                            ),
                          ),
                        if (notes.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 30,
                              horizontal: 16,
                            ),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.done_all_rounded,
                                  size: 34,
                                  color: Color(0xff75dab8),
                                ),
                                gap,
                                hint(tr('You’re all caught up.')),
                              ],
                            ),
                          )
                        else if (count > 0)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            child: Row(
                              children: [
                                Badge.count(
                                  count: count,
                                  backgroundColor: accent,
                                  textColor: Colors.black,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton.icon(
                                      onPressed: busy ? null : () => read(),
                                      icon: const Icon(
                                        Icons.done_all,
                                        size: 18,
                                      ),
                                      label: Text(tr('Mark all read')),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  final n = notes[i - 1];
                  final unread = n['read'] != true;
                  final icon = n['type'] == 'dm'
                      ? Icons.chat_bubble_outline_rounded
                      : n['post_id'] != null
                      ? Icons.forum_outlined
                      : Icons.person_outline_rounded;
                  return ListTile(
                    tileColor: unread ? const Color(0xff202330) : null,
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: unread
                          ? const Color(0xff42291f)
                          : const Color(0xff262b37),
                      child: Icon(
                        icon,
                        color: unread ? accent : _muted,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      plain(n['message']),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: unread
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                    subtitle: hint(relativeDate(n['created_at'])),
                    trailing: unread
                        ? const Icon(Icons.circle, size: 8, color: accent)
                        : null,
                    onTap: busy ? null : () => read(n),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  });
}
