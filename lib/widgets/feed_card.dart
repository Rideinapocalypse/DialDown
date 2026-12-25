part of '../main.dart';

final _expertIds = const String.fromEnvironment(
  'DIALDOWN_EXPERT_IDS',
).split(',').map((id) => id.trim()).where((id) => id.isNotEmpty).toSet();
Key _cardKey(Data p) => ValueKey((scope, postKey(p)));
Iterable<String> _tags(Data p) {
  final Object? tags = p['tags'];
  return tags is Iterable ? tags.whereType<String>() : const [];
}

// Derive recommendations from the current account's existing data only.
Map<String, int> _preferences() {
  final result = <String, int>{};
  final Object? topics = local('topics', []);
  if (topics is Iterable) {
    for (final t in topics.whereType<String>()) {
      result[t.toLowerCase()] = 3;
    }
  }
  for (final post in community.posts) {
    final weight = saved(post)
        ? 2
        : direction(post) == 'up'
        ? 1
        : 0;
    if (weight == 0) continue;
    for (final t in _tags(post)) {
      final key = t.toLowerCase();
      result[key] = max(result[key] ?? 0, weight);
    }
  }
  return result;
}

String _when(dynamic raw) {
  final match = RegExp(r'^(\d+)([mhdwsg]) (?:ago|önce)$').firstMatch('$raw');
  if (match != null) {
    final n = int.parse(match[1]!);
    final unit = match[2]!;
    return ago(
      unit == 'w' ? n * 7 : n,
      unit == 's'
          ? 'h'
          : unit == 'm'
          ? 'm'
          : unit == 'h'
          ? 'h'
          : 'd',
    );
  }
  final stamp = DateTime.tryParse('$raw');
  if (stamp == null) return relativeDate(raw);
  final days = DateTime.now().difference(stamp).inDays;
  if (days < 7) return relativeDate(raw);
  if (days < 30) {
    final w = days ~/ 7;
    return localText('${w}w ago', 'vor $w Wo.', '$w hafta önce');
  }
  if (days < 365) {
    final m = days ~/ 30;
    return localText('${m}mo ago', 'vor $m Mon.', '$m ay önce');
  }
  return day(stamp.toLocal());
}

class _ReplyField extends StatefulWidget {
  final Data post;
  const _ReplyField(this.post);
  @override
  State<_ReplyField> createState() => _ReplyFieldState();
}

class _ReplyFieldState extends State<_ReplyField> {
  final input = TextEditingController();
  bool busy = false;
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final text = input.text.trim();
    if (text.isEmpty || busy || !signed()) return;
    final p = widget.post, account = me;
    final sample = p['sample'] == true;
    setState(() => busy = true);
    await attempt(() async {
      final entry = {
        'author': account,
        'text': text,
        'color': community.user['color'] ?? '#ff5f1f',
      };
      final comment = sample
          ? entry
          : await db
                .from('comments')
                .insert({...entry, 'post_id': p['id']})
                .select()
                .single();
      if (me != account) return;
      final current =
          community.posts.where((v) => postKey(v) == postKey(p)).firstOrNull ??
          p;
      final comments = rows(current['comments']);
      if (sample ||
          comment['id'] == null ||
          !comments.any((r) => r['id'] == comment['id'])) {
        current['comments'] = [...comments, comment];
      }
      if (mounted) input.clear();
      community.refresh();
      if (!sample)
        await community.notify(
          p['author'],
          'comment',
          '@$account replied to your post',
          p,
        );
      await achievements();
    });
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: TextField(
          controller: input,
          readOnly: busy,
          minLines: 1,
          maxLines: 5,
          decoration: InputDecoration(hintText: tr('Write a reply')),
        ),
      ),
      IconButton(
        tooltip: tr('Send reply'),
        onPressed: busy ? null : send,
        icon: busy
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.send_rounded, color: accent),
      ),
    ],
  );
}

class _FeedCard extends StatefulWidget {
  final Data post;
  final bool compact, full;
  final VoidCallback? onDeleted;
  final ValueChanged<String> onTag;
  const _FeedCard(
    this.post, {
    super.key,
    required this.compact,
    this.full = false,
    this.onDeleted,
    required this.onTag,
  });
  @override
  State<_FeedCard> createState() => _FeedCardState();
}

class _FeedCardState extends State<_FeedCard>
    with AutomaticKeepAliveClientMixin {
  bool expanded = false, hover = false, saving = false;
  @override
  bool get wantKeepAlive => expanded;
  void toggle() {
    setState(() => expanded = !expanded);
    updateKeepAlive();
  }

  Future<void> save() async {
    if (saving) return;
    saving = true;
    await attempt(() => bookmark(widget.post));
    saving = false;
  }

  Widget reaction(String side, int count) {
    final p = widget.post;
    final active = direction(p) == side, up = side == 'up';
    final color = active
        ? (up ? const Color(0xff75dab8) : const Color(0xffff998d))
        : _muted;
    return Tooltip(
      message: tr(up ? 'Positive rating' : 'Negative rating'),
      child: Semantics(
        selected: active,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => attempt(() => vote(p, side)),
          child: AnimatedContainer(
            duration: _duration(context, 180),
            padding: const EdgeInsets.symmetric(horizontal: 9),
            constraints: const BoxConstraints(minHeight: 42, minWidth: 48),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: active ? color.withValues(alpha: .13) : Colors.transparent,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: active ? 1.14 : 1,
                  duration: _duration(context, 180),
                  child: Icon(
                    up
                        ? Icons.sentiment_satisfied_alt
                        : Icons.sentiment_dissatisfied,
                    size: 19,
                    color: color,
                  ),
                ),
                const SizedBox(width: 5),
                AnimatedSwitcher(
                  duration: _duration(context, 160),
                  child: Text(
                    '$count',
                    key: ValueKey(count),
                    style: TextStyle(
                      color: color,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget score(int good, int total, bool narrow) {
    final percent = good / total;
    final meter = SizedBox(
      width: narrow ? 62 : 52,
      child: TweenAnimationBuilder<double>(
        duration: _duration(context, 320),
        curve: Curves.easeOutCubic,
        tween: Tween(begin: 0, end: percent),
        builder: (_, v, child) => LinearProgressIndicator(
          value: v,
          minHeight: 4,
          borderRadius: BorderRadius.circular(4),
          backgroundColor: const Color(0xff454d61),
          color: const Color(0xff75dab8),
        ),
      ),
    );
    final text = Text(
      '${(percent * 100).round()}% CSAT',
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: Color(0xff75dab8),
      ),
    );
    return Tooltip(
      message: '$good / $total',
      child: narrow
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [text, const SizedBox(height: 4), meter],
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [meter, const SizedBox(width: 8), text],
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final p = widget.post;
    final String author = p['author'];
    final sample = p['sample'] == true;
    final verified = !sample && _expertIds.contains(profile(author)['id']);
    final image = demo ? null : p['image_url'] ?? p['image'];
    final comments = rows(p['comments']), count = comments.length;
    final dir = direction(p);
    final int good = (p['csat'] ?? 0) + (sample && dir == 'up' ? 1 : 0);
    final int bad = (p['dsat'] ?? 0) + (sample && dir == 'down' ? 1 : 0);
    final total = good + bad;
    final marked = saved(p);
    final raw = p['created_at'] ?? p['time'];
    final compact = widget.compact;
    final label = count == 0
        ? tr('Reply')
        : localText(
            '$count ${count == 1 ? "reply" : "replies"}',
            '$count ${count == 1 ? "Antwort" : "Antworten"}',
            '$count yanıt',
          );
    void open() => viewPost(p);
    return MouseRegion(
      onEnter: (_) => setState(() => hover = true),
      onExit: (_) => setState(() => hover = false),
      child: AnimatedContainer(
        duration: _duration(context, 180),
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: const Color(0xff191d28),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: hover ? const Color(0xff484e60) : const Color(0xff2b303f),
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: LayoutBuilder(
            builder: (ctx, box) {
              final narrow = box.maxWidth < 480;
              final pad = narrow
                  ? 12.0
                  : compact
                  ? 19.0
                  : 24.0;
              return Padding(
                padding: EdgeInsets.fromLTRB(
                  pad,
                  compact ? 12 : 20,
                  pad,
                  compact ? 7 : 15,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => viewProfile(author),
                            child: Row(
                              children: [
                                avatar(author),
                                const SizedBox(width: 10),
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              '@$author',
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          if (verified)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                left: 5,
                                              ),
                                              child: Tooltip(
                                                message: tr('Verified expert'),
                                                child: const Icon(
                                                  Icons.verified,
                                                  size: 17,
                                                  color: Colors.lightBlueAccent,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      Tooltip(
                                        message: date(raw),
                                        child: Text(
                                          "${showRole(p['role'])} · ${_when(raw)}${sample ? ' · ${tr('Sample')}' : ''}",
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: _muted,
                                            height: 1.45,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (!narrow && count == 0) ...[
                                  const SizedBox(width: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(6),
                                      color: const Color(0xff1c344b),
                                    ),
                                    child: Text(
                                      tr('Open question'),
                                      style: const TextStyle(
                                        color: Color(0xffa9d4ff),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: tr(marked ? 'Remove bookmark' : 'Save'),
                          onPressed: save,
                          icon: AnimatedSwitcher(
                            duration: _duration(context, 170),
                            child: Icon(
                              marked ? Icons.bookmark : Icons.bookmark_outline,
                              key: ValueKey(marked),
                              color: marked ? accent : _muted,
                              size: 21,
                            ),
                          ),
                        ),
                        PopupMenuButton<String>(
                          icon: const Icon(
                            Icons.more_horiz,
                            size: 21,
                            color: _muted,
                          ),
                          onSelected: (value) async {
                            if (value == 'copy')
                              await copyText("${p['title']}\n\n${p['body']}");
                            if (value == 'edit') compose(post: p);
                            if (value == 'delete')
                              await attempt(() async {
                                if (!await confirm(tr('Delete this post?')))
                                  return;
                                await db
                                    .from('posts')
                                    .delete()
                                    .eq('id', p['id'])
                                    .eq('author', me)
                                    .select('id')
                                    .single();
                                community.posts.removeWhere(
                                  (v) => postKey(v) == postKey(p),
                                );
                                community.refresh();
                                if (mounted) widget.onDeleted?.call();
                              });
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'copy',
                              child: Text(tr('Copy post')),
                            ),
                            if (!sample && me == author) ...[
                              PopupMenuItem(
                                value: 'edit',
                                child: Text(tr('Edit')),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text(tr('Delete')),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: compact ? 8 : 16),
                    InkWell(
                      onTap: widget.full ? null : open,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            p['title'] ?? '',
                            style: TextStyle(
                              fontSize: narrow
                                  ? 17
                                  : compact
                                  ? 19
                                  : 21,
                              fontWeight: FontWeight.w700,
                              height: 1.32,
                            ),
                          ),
                          const SizedBox(height: 5),
                          if (widget.full)
                            SelectableText(
                              p['body'] ?? '',
                              style: const TextStyle(height: 1.6),
                            )
                          else
                            Text(
                              p['body'] ?? '',
                              maxLines: compact ? 3 : 7,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: const Color(0xffcbd1de),
                                fontSize: compact ? 14 : 16,
                                height: 1.5,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (image != null) ...[
                      gap,
                      InkWell(
                        onTap: () => push(
                          frame(
                            tr('Photo'),
                            InteractiveViewer(
                              maxScale: 5,
                              child: Center(
                                child: photo(
                                  image,
                                  height: null,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),
                        ),
                        child: photo(image),
                      ),
                    ],
                    if (_tags(p).isNotEmpty)
                      Wrap(
                        spacing: 12,
                        children: [
                          for (final t in _tags(p))
                            InkWell(
                              onTap: () => widget.onTag(t),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 9,
                                ),
                                child: Text(
                                  '#$t',
                                  style: const TextStyle(
                                    color: lavender,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      )
                    else
                      gap,
                    const Divider(height: 1, color: _line),
                    const SizedBox(height: 5),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Wrap(
                          spacing: 5,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Material(
                              color: const Color(0xff242936),
                              borderRadius: BorderRadius.circular(10),
                              child: Wrap(
                                children: [
                                  reaction('up', good),
                                  reaction('down', bad),
                                ],
                              ),
                            ),
                            if (!widget.full)
                              TextButton.icon(
                                onPressed: toggle,
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                  ),
                                  foregroundColor: expanded ? accent : _muted,
                                ),
                                icon: const Icon(
                                  Icons.chat_bubble_outline,
                                  size: 17,
                                ),
                                label: Text(
                                  label,
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                          ],
                        ),
                        if (total > 0) score(good, total, narrow),
                      ],
                    ),
                    AnimatedSize(
                      duration: _duration(context, 200),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: expanded
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Divider(color: _line),
                                for (final comment in comments.skip(
                                  max(0, count - 3),
                                ))
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 5,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        InkWell(
                                          onTap: () =>
                                              viewProfile(comment['author']),
                                          child: Text(
                                            "@${comment['author']}",
                                            style: const TextStyle(
                                              color: accent,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          comment['text'] ?? '',
                                          maxLines: 4,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                if (count > 0)
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: TextButton(
                                      onPressed: open,
                                      child: Text(tr('Show all replies')),
                                    ),
                                  ),
                                if (sample)
                                  hint(
                                    tr(
                                      'Sample discussion • your replies stay on this screen until the account changes.',
                                    ),
                                  ),
                                gap,
                                _ReplyField(p),
                                gap,
                              ],
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
