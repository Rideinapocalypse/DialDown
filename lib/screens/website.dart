part of '../main.dart';

const _line = Color(0xff2b2e39);
const _muted = Color(0xffadb5c8);

Widget webSort(
  BuildContext context,
  String sort,
  ValueChanged<String> change, {
  bool narrow = false,
}) => Container(
  decoration: const BoxDecoration(
    border: Border(bottom: BorderSide(color: _line)),
  ),
  child: SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final (label, icon) in [
          ('Hot', Icons.local_fire_department_outlined),
          ('New', Icons.schedule),
          ('Top', Icons.trending_up),
          ('For you', Icons.auto_awesome_outlined),
        ])
          InkWell(
            onTap: () => change(label),
            child: AnimatedContainer(
              duration: _duration(context, 170),
              padding: EdgeInsets.symmetric(
                vertical: 12,
                horizontal: narrow ? 8 : 12,
              ),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    width: 2,
                    color: sort == label ? accent : Colors.transparent,
                  ),
                ),
              ),
              child: Row(
                children: [
                  if (!narrow) ...[
                    Icon(
                      icon,
                      size: 18,
                      color: sort == label ? accent : _muted,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    tr(label),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: sort == label ? accent : _muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  ),
);

// Only the web center column owns these routes. Keep the section mounted
// underneath discussions and profiles, including its scroll and filter state.
final _panelKey = GlobalKey<NavigatorState>();
NavigatorState get _details =>
    _panelKey.currentState ?? navigator.currentState!;

void _openDetail(Widget page) {
  _details.push(MaterialPageRoute<void>(builder: (_) => page));
}

void viewProfile(String name) {
  final home = _panelKey.currentContext?.findAncestorStateOfType<_HomeState>();
  _openDetail(profilePage(name, open: home?.openSection));
}

class _PanelContent extends InheritedWidget {
  final Widget body;
  const _PanelContent({required this.body, required super.child});

  @override
  bool updateShouldNotify(_PanelContent oldWidget) => body != oldWidget.body;

  static Widget buildSection(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PanelContent>()!.body;
}

Widget _webPanel(Widget body) => _PanelContent(
  body: body,
  child: NavigatorPopHandler<Object?>(
    onPopWithResult: (_) {
      final panel = _panelKey.currentState;
      if (panel != null && panel.canPop()) panel.pop();
    },
    child: Navigator(
      key: _panelKey,
      onGenerateRoute: (settings) => MaterialPageRoute<void>(
        settings: settings,
        builder: _PanelContent.buildSection,
      ),
    ),
  ),
);

extension _Website on _HomeState {
  Widget website(
    BuildContext context,
    Drawer drawer,
    Widget body,
    int unread,
    int messages,
  ) {
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= 830, wide = width >= 1080, compact = width < 680;
    void browse({String? text, String? role, String? topic}) {
      select(0);
      feedKey.currentState?.filter(text: text, byRole: role, topic: topic);
    }

    Widget centered(Widget child) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1320),
        child: child,
      ),
    );
    final searchBar = TextField(
      controller: search,
      onChanged: (s) => browse(text: s),
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        hintText: tr('Search posts, tags, authors'),
        hintStyle: const TextStyle(color: _muted, fontSize: 14),
        prefixIcon: const Icon(Icons.search, size: 20, color: _muted),
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: search,
          builder: (_, v, child) => v.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () {
                    search.clear();
                    browse(text: '');
                  },
                ),
        ),
      ),
    );
    final brand = InkWell(
      onTap: () => select(0),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: Color(0xffff7239),
              borderRadius: BorderRadius.all(Radius.circular(10)),
            ),
            child: Padding(
              padding: EdgeInsets.all(7),
              child: Icon(
                Icons.headset_mic_rounded,
                size: 22,
                color: Colors.white,
              ),
            ),
          ),
          SizedBox(width: 9),
          Text.rich(
            TextSpan(
              text: 'Dial',
              children: [
                TextSpan(
                  text: 'Down',
                  style: TextStyle(color: accent),
                ),
              ],
            ),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: -.7,
            ),
          ),
        ],
      ),
    );
    return Scaffold(
      drawer: desktop ? null : drawer,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              decoration: const BoxDecoration(
                color: Color(0xff151821),
                border: Border(bottom: BorderSide(color: _line)),
              ),
              child: centered(
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: desktop ? 24 : 8),
                  child: Column(
                    children: [
                      SizedBox(
                        height: compact ? 60 : 74,
                        child: Row(
                          children: [
                            if (!desktop)
                              Builder(
                                builder: (ctx) => IconButton(
                                  onPressed: () =>
                                      Scaffold.of(ctx).openDrawer(),
                                  icon: const Icon(Icons.menu),
                                ),
                              ),
                            SizedBox(width: desktop ? 232 : null, child: brand),
                            if (!compact) ...[
                              const SizedBox(width: 14),
                              Expanded(
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 520,
                                    ),
                                    child: searchBar,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                            ] else
                              const Spacer(),
                            if (!compact)
                              FilledButton.icon(
                                onPressed: () => select(2),
                                icon: const Icon(Icons.add, size: 19),
                                label: Text(tr('Post')),
                              ),
                            if (width >= 390)
                              IconButton(
                                tooltip: tr('Language'),
                                icon: const Icon(Icons.language, size: 21),
                                onPressed: () => pickLanguage(context, prefs),
                              ),
                            if (width >= 355)
                              IconButton(
                                tooltip: tr('Notifications'),
                                icon: Badge.count(
                                  count: unread,
                                  isLabelVisible: unread > 0,
                                  child: const Icon(Icons.notifications_none),
                                ),
                                onPressed: () {
                                  if (signed()) _showNotifications();
                                },
                              ),
                            if (me.isEmpty)
                              TextButton(
                                onPressed: signed,
                                child: Text(tr('Log in')),
                              )
                            else
                              IconButton(
                                onPressed: () => viewProfile(me),
                                icon: avatar(me),
                              ),
                          ],
                        ),
                      ),
                      if (compact)
                        Row(
                          children: [
                            Expanded(child: searchBar),
                            const SizedBox(width: 8),
                            FilledButton.icon(
                              onPressed: () => select(2),
                              icon: const Icon(Icons.add, size: 18),
                              label: Text(tr('Post')),
                            ),
                          ],
                        ),
                      if (!desktop)
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final (i, label) in [
                                (0, 'Feed'),
                                (1, 'News'),
                                (3, 'Inbox'),
                                (4, 'Tools'),
                              ])
                                TextButton(
                                  onPressed: () => select(i),
                                  child: Text(
                                    tr(label),
                                    style: TextStyle(
                                      color: tab == i ? accent : _muted,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: centered(
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: desktop ? 24 : 0,
                    vertical: desktop ? 8 : 0,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (desktop)
                        SizedBox(width: 232, child: _links(messages)),
                      Expanded(child: _webPanel(body)),
                      if (wide)
                        SizedBox(
                          width: 282,
                          child: _rail(
                            (tag) => browse(topic: tag),
                            (r) => browse(role: r),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _links(int messages) {
    Widget link(
      IconData icon,
      String label,
      VoidCallback tap, {
      int? index,
      _Section? destination,
    }) {
      final active = destination == null
          ? index == tab
          : destination == section;
      return Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Material(
          color: active ? const Color(0xff39251f) : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: tap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: active ? accent : _muted),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      tr(label),
                      style: TextStyle(
                        color: active ? accent : const Color(0xffdee1ea),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (index == 3 && messages > 0) Badge.count(count: messages),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Widget category(IconData icon, String label, _Section destination) => link(
      icon,
      label,
      () => openSection(destination),
      destination: destination,
    );
    Widget group(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(12, 18, 0, 10),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.6,
          color: _muted,
        ),
      ),
    );
    return ListView(
      primary: false,
      padding: const EdgeInsets.only(right: 12, bottom: 28),
      children: [
        group(tr('Community')),
        link(Icons.home_rounded, 'Feed', () => select(0), index: 0),
        link(Icons.newspaper, 'News', () => select(1), index: 1),
        link(Icons.chat_bubble_outline, 'Inbox', () => select(3), index: 3),
        category(Icons.bookmark_outline, 'Saved posts', _Section.saved),
        category(Icons.people_outline, 'People & friends', _Section.people),
        category(Icons.handshake_outlined, 'Find a buddy', _Section.buddy),
        category(
          Icons.emoji_events_outlined,
          'Leaderboard',
          _Section.leaderboardView,
        ),
        group(tr('Tools')),
        link(Icons.grid_view_rounded, 'All tools', () => select(4), index: 4),
        category(Icons.timer_outlined, 'AHT Runner', _Section.runner),
        category(Icons.copy, 'Templates', _Section.templates),
        category(
          Icons.menu_book_outlined,
          'CC Dictionary',
          _Section.dictionary,
        ),
        category(Icons.headset_mic_outlined, 'Coach', _Section.coach),
        group(localText('Careers', 'Karriere', 'Kariyer')),
        category(Icons.work_outline, 'Jobs & referrals', _Section.jobs),
        category(Icons.business, 'Company reviews', _Section.reviews),
        const Divider(color: _line, height: 28),
        link(Icons.tune, 'Choose interests', _chooseInterests),
        if (uid != null)
          link(
            Icons.logout,
            'Log out',
            () => attempt(() => db.auth.signOut(scope: SignOutScope.local)),
          ),
      ],
    );
  }

  Widget _rail(ValueChanged<String> topic, ValueChanged<String> role) {
    final counts = <String, int>{};
    for (final post in community.posts) {
      for (final tag in (post['tags'] ?? []).whereType<String>().toSet()) {
        counts[tag] = (counts[tag] ?? 0) + 1;
      }
    }
    final tags = counts.keys.toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
    Widget box(IconData icon, String title, List<Widget> children) => Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xff171a23),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: accent),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          gap,
          ...children,
        ],
      ),
    );
    return ListView(
      primary: false,
      padding: const EdgeInsets.fromLTRB(6, 16, 0, 32),
      children: [
        Material(
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xff362754), Color(0xff241c42)],
                end: Alignment.bottomRight,
              ),
            ),
            child: InkWell(
              onTap: () => openSection(_Section.challengesView),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.headset_mic_rounded,
                          color: lavender,
                          size: 32,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              for (int i = 0; i < 33; i++)
                                Container(
                                  width: 3,
                                  height:
                                      4 +
                                      28 *
                                          sin(i * 1.76).abs() *
                                          sin(i * pi / 33),
                                  decoration: BoxDecoration(
                                    color: lavender.withValues(alpha: .6),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.arrow_outward,
                          color: lavender,
                          size: 20,
                        ),
                      ],
                    ),
                    gap,
                    Text(
                      tr('Shift challenges'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    hint(tr('Call of the day & weekly prompt')),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (tags.isNotEmpty)
          box(
            Icons.trending_up,
            localText(
              'Trending topics',
              'Aktuelle Themen',
              'Gündemdeki konular',
            ),
            [
              for (final tag in tags.take(5))
                InkWell(
                  onTap: () => topic(tag),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Row(
                      children: [
                        const Text(
                          '#  ',
                          style: TextStyle(
                            color: accent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Expanded(
                          child: Text(tag, overflow: TextOverflow.ellipsis),
                        ),
                        hint('${counts[tag]}'),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        box(
          Icons.groups_outlined,
          localText(
            'Browse by role',
            'Nach Rolle filtern',
            'Role göre filtrele',
          ),
          [
            for (final id in [
              'All',
              ...data('roles').map((r) => r['id'] as String),
            ])
              InkWell(
                onTap: () => role(id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(child: Text(showRole(id))),
                      const Icon(Icons.chevron_right, size: 16, color: _muted),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
