part of '../main.dart';

class Feed extends StatefulWidget {
  final bool saved, website;
  final VoidCallback? onBuddy;
  final String initial;
  const Feed({
    super.key,
    this.website = false,
    this.onBuddy,
    this.saved = false,
    this.initial = '',
  });
  @override
  State<Feed> createState() => _FeedState();
}

class _FeedState extends State<Feed> {
  String role = 'All', sort = 'Hot', source = 'All posts', tag = '';
  late String query = widget.initial;
  int joke = 0;
  bool unanswered = false, onlySaved = false;
  Timer? clock;
  @override
  void initState() {
    super.initState();
    clock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted && TickerMode.of(context)) setState(() {});
    });
  }

  final scroll = ScrollController();
  @override
  void dispose() {
    clock?.cancel();
    scroll.dispose();
    super.dispose();
  }

  void filter({String? text, String? topic, String? byRole}) {
    setState(() {
      query = text ?? query;
      tag = topic ?? tag;
      role = byRole ?? role;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) => watch(() {
    final wide = widget.website && MediaQuery.sizeOf(context).width >= 1080;
    final compact = local('compactFeed', true) == true;
    final preferences = sort == 'For you' ? _preferences() : <String, int>{};
    final priorities = <String, int>{};
    int priority(Data p) => priorities.putIfAbsent(postKey(p), () {
      int match = 0;
      for (final tag in _tags(p)) {
        match = max(match, preferences[tag.toLowerCase()] ?? 0);
      }
      return match * 2 + (p['sample'] == true ? 0 : 1);
    });
    final filtered = community.posts.where((p) {
      if ((widget.saved || onlySaved) && !saved(p)) return false;
      if (unanswered && (p['comments'] as List?)?.isNotEmpty == true)
        return false;
      if (role != 'All' && role != p['role']) return false;
      if (source == 'Community' && p['sample'] == true) return false;
      if (languages.containsKey(source) && (p['language'] ?? 'en') != source)
        return false;
      if (tag.isNotEmpty && !(p['tags'] ?? []).contains(tag)) return false;
      return [p['title'], p['body'], p['author'], ...(p['tags'] ?? [])]
          .join(' ')
          .toLowerCase()
          .contains(query.toLowerCase().replaceFirst('#', ''));
    }).toList();
    int rank(Data p) => (p['csat'] ?? 0) as int;
    int score(Data p) =>
        rank(p) + (sort == 'Top' ? 0 : rows(p['comments']).length * 2);
    if (sort != 'New')
      filtered.sort((a, b) {
        return priority(a) == priority(b)
            ? score(b).compareTo(score(a))
            : priority(b).compareTo(priority(a));
      });
    final indices = {
      for (var i = 0; i < filtered.length; i++) _cardKey(filtered[i]): i + 1,
    };
    final List jokes = content['jokes'];
    return _PanelMotion(
      (sort, role, source, tag, onlySaved, unanswered),
      child: RefreshIndicator(
        onRefresh: () => community.load(),
        child: ListView.builder(
          controller: scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 32),
          itemCount: filtered.length + 2,
          findChildIndexCallback: (key) => indices[key],
          itemBuilder: (context, i) {
            if (i == 0)
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!widget.website)
                    TextFormField(
                      initialValue: query,
                      decoration: InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        hintText: tr('Search posts, tags, authors'),
                      ),
                      onChanged: (v) => setState(() => query = v),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: heading(
                          widget.saved ? tr('Bookmarks') : tr('Community feed'),
                        ),
                      ),
                      if (!widget.saved)
                        LayoutBuilder(
                          builder: (ctx, _) {
                            final selected = onlySaved;
                            final toggle = () =>
                                setState(() => onlySaved = !onlySaved);
                            final icon = Icon(
                              selected
                                  ? Icons.bookmark
                                  : Icons.bookmark_outline,
                              size: 20,
                            );
                            return MediaQuery.sizeOf(ctx).width >= 680
                                ? TextButton.icon(
                                    onPressed: toggle,
                                    icon: icon,
                                    label: Text(tr('Saved')),
                                    style: TextButton.styleFrom(
                                      foregroundColor: selected
                                          ? accent
                                          : _muted,
                                    ),
                                  )
                                : IconButton(
                                    tooltip: tr('Saved'),
                                    icon: icon,
                                    color: selected ? accent : _muted,
                                    onPressed: toggle,
                                  );
                          },
                        ),
                      IconButton(
                        tooltip: tr(
                          compact ? 'Comfortable view' : 'Compact view',
                        ),
                        icon: Icon(
                          compact
                              ? Icons.view_agenda_outlined
                              : Icons.view_headline_rounded,
                          size: 21,
                        ),
                        onPressed: () => saveLocal('compactFeed', !compact),
                      ),
                      IconButton(
                        tooltip: tr('Filter by role or language'),
                        icon: const Icon(Icons.tune),
                        onPressed: () => showModalBottomSheet(
                          useRootNavigator: true,
                          context: context,
                          showDragHandle: true,
                          builder: (ctx) => SafeArea(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  heading(tr('Show posts')),
                                  choices(
                                    [
                                      'All posts',
                                      'Community',
                                      ...languages.keys,
                                    ],
                                    source,
                                    (v) {
                                      setState(() => source = v);
                                      back();
                                    },
                                    label: (v) => languages[v] ?? tr(v),
                                  ),
                                  heading(tr('Role')),
                                  Wrap(
                                    spacing: 5,
                                    children: [
                                      for (final r in [
                                        'All',
                                        ...data(
                                          'roles',
                                        ).map((e) => e['id'] as String),
                                      ])
                                        ChoiceChip(
                                          label: Text(showRole(r)),
                                          selected: r == role,
                                          onSelected: (_) {
                                            setState(() => role = r);
                                            back();
                                          },
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  LayoutBuilder(
                    builder: (context, box) {
                      final tabs = webSort(
                        context,
                        sort,
                        (v) => setState(() => sort = v),
                        narrow: box.maxWidth < 420,
                      );
                      final button = FilterChip(
                        avatar: unanswered
                            ? null
                            : const Icon(Icons.filter_list, size: 17),
                        label: Text(
                          tr('Unanswered'),
                          style: const TextStyle(fontSize: 13),
                        ),
                        selected: unanswered,
                        onSelected: (value) =>
                            setState(() => unanswered = value),
                      );
                      if (box.maxWidth >=
                          605 * MediaQuery.textScalerOf(context).scale(1))
                        return Row(
                          children: [
                            Expanded(child: tabs),
                            button,
                          ],
                        );
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          tabs,
                          Align(alignment: Alignment.centerLeft, child: button),
                        ],
                      );
                    },
                  ),
                  if (role != 'All' || tag != '' || source != 'All posts')
                    ActionChip(
                      label: Text(
                        '${showRole(role)}  $tag  ${languages[source] ?? tr(source)}  ×',
                      ),
                      onPressed: () => setState(() {
                        role = 'All';
                        tag = '';
                        source = 'All posts';
                      }),
                    ),
                  if (!widget.saved && !wide) ...[
                    gap,
                    Card(
                      color: const Color(0xff29213e),
                      child: ExpansionTile(
                        leading: const Icon(
                          Icons.headset_mic_outlined,
                          color: lavender,
                        ),
                        title: Text(tr('Shift challenges')),
                        subtitle: Text(tr('Call of the day & weekly prompt')),
                        children: [challenges()],
                      ),
                    ),
                  ],
                  gap,
                  if (filtered.isEmpty) Text(tr('No matching posts.')),
                ],
              );
            if (i > filtered.length)
              return Column(
                children: [
                  if (!widget.saved) ...[
                    TextButton.icon(
                      icon: const Icon(Icons.handshake_outlined),
                      onPressed: widget.onBuddy ?? () => push(buddyPage()),
                      label: Text(tr('Find a shift buddy')),
                    ),
                    panel([
                      hint(jokes[joke]),
                      TextButton(
                        onPressed: () =>
                            setState(() => joke = (joke + 1) % jokes.length),
                        child: Text(tr('Next joke')),
                      ),
                    ]),
                  ],
                ],
              );
            final post = filtered[i - 1];
            return _FeedCard(
              post,
              key: _cardKey(post),
              compact: compact,
              onTag: (t) => filter(topic: t),
            );
          },
        ),
      ),
    );
  });
}

Widget postCard(Data p, {bool full = false, VoidCallback? onDeleted}) =>
    _FeedCard(
      p,
      key: _cardKey(p),
      compact: !full && local('compactFeed', true) == true,
      full: full,
      onDeleted: onDeleted,
      onTag: (t) => _openDetail(frame('#$t', Feed(initial: t))),
    );
