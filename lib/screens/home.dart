part of '../main.dart';

enum _Section {
  saved,
  people,
  buddy,
  leaderboardView,
  challengesView,
  jobs,
  reviews,
  tools,
  dictionary,
  templates,
  coach,
  runner,
  simulator,
  evaluatorView;

  Widget page({ValueChanged<String>? onTag}) => switch (this) {
    _Section.saved => frame(tr('Saved posts'), const Feed(saved: true)),
    _Section.people => peoplePage(),
    _Section.buddy => buddyPage(),
    _Section.leaderboardView => leaderboard(onTag: onTag),
    _Section.challengesView => frame(
      tr('Shift challenges'),
      stack([challenges()]),
    ),
    _Section.jobs => jobsPage(),
    _Section.reviews => reviewsPage(),
    _Section.tools => frame(tr('Tools'), toolsPage()),
    _Section.dictionary => library('dictionary', tr('CC Dictionary')),
    _Section.templates => library('templates', tr('Templates')),
    _Section.coach => library('coach', tr('Coach')),
    _Section.runner => frame(
      tr('AHT Runner'),
      Runner(data('game'), onFinish: (s) => activity('score', s)),
    ),
    _Section.simulator => const Simulator(),
    _Section.evaluatorView => evaluator(),
  };
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  StreamSubscription<AuthState>? subscription;
  Timer? timer;
  final search = TextEditingController();
  final feedKey = GlobalKey<_FeedState>();
  int tab = 0, ticks = 0;
  _Section? section;
  Widget? sectionBody;
  void openSection(_Section destination) {
    if (!kIsWeb) {
      push(destination.page());
      return;
    }
    if (destination == _Section.tools) {
      select(4);
      return;
    }
    _panelKey.currentState?.popUntil((route) => route.isFirst);
    if (section == destination) return;
    setState(() {
      tab = 5;
      section = destination;
      sectionBody = ValueListenableBuilder<String>(
        valueListenable: languageCode,
        builder: (_, code, child) => KeyedSubtree(
          key: ValueKey(code),
          child: destination.page(
            onTag: (tag) {
              select(0);
              feedKey.currentState?.filter(topic: tag);
            },
          ),
        ),
      );
    });
  }

  void resetTab(int index) {
    _panelKey.currentState?.popUntil((route) => route.isFirst);
    tab = index;
    section = null;
    sectionBody = null;
  }

  bool polling = false;
  String? account;
  @override
  void initState() {
    super.initState();
    community.reset();
    account = uid;
    if (!demo) {
      subscription = db.auth.onAuthStateChange.listen((event) {
        if (event.event == AuthChangeEvent.passwordRecovery)
          WidgetsBinding.instance.addPostFrameCallback((_) {
            changePassword();
          });
        if (account != uid) {
          account = uid;
          navigator.currentState?.popUntil((r) => r.isFirst);
          community.reset();
          setState(() => resetTab(0));
          start();
        }
      }, onError: (e) => toast(e));
      timer = Timer.periodic(const Duration(seconds: 15), (_) async {
        if (polling ||
            me.isEmpty ||
            WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed)
          return;
        polling = true;
        try {
          if (++ticks % 3 == 0) await community.ping();
          await community.social(community.generation);
        } finally {
          polling = false;
        }
      });
    }
    start();
  }

  Future<void> start() async {
    await community.load(account: true);
    if (!mounted) return;
    if (me.isNotEmpty) {
      await community.ping();
      if (mounted &&
          local('intro', false) == false &&
          DateTime.tryParse(
                community.user['joined_at'] ?? '',
              )?.difference(DateTime.now()).abs().inHours ==
              0)
        _chooseInterests();
    }
  }

  @override
  void dispose() {
    search.dispose();
    subscription?.cancel();
    timer?.cancel();
    super.dispose();
  }

  void select(int i) {
    if (i == 2) {
      compose();
      return;
    }
    if (i == 3 && !signed()) return;
    setState(() => resetTab(i));
  }

  @override
  Widget build(BuildContext context) => watch(() {
    final unread = community.notes.where((n) => n['read'] != true).length;
    final messages = community.mail
        .where((n) => n['recipient_username'] == me && n['read'] != true)
        .length;
    final drawer = Drawer(
      child: SafeArea(
        child: ListView(
          children: [
            ListTile(
              title: heading('DialDown'),
              subtitle: hint(
                me.isEmpty ? tr('Community for call center teams') : '@$me',
              ),
            ),
            ListTile(
              leading: const Icon(Icons.language),
              title: Text(tr('Language')),
              subtitle: Text(languages[languageCode.value]!),
              onTap: () {
                Navigator.pop(context);
                pickLanguage(context, prefs);
              },
            ),
            if (kIsWeb && MediaQuery.sizeOf(context).width < 355)
              ListTile(
                leading: const Icon(Icons.notifications_none),
                title: Text(tr('Notifications')),
                onTap: () {
                  Navigator.pop(context);
                  if (signed()) _showNotifications();
                },
              ),
            for (final item in [
              (Icons.people_outline, tr('People & friends'), _Section.people),
              (Icons.handshake_outlined, tr('Find a buddy'), _Section.buddy),
              (Icons.bookmark_outline, tr('Saved posts'), _Section.saved),
              (
                Icons.workspace_premium_outlined,
                tr('Leaderboard & badges'),
                _Section.leaderboardView,
              ),
              (Icons.bolt, tr('Shift challenges'), _Section.challengesView),
              (Icons.work_outline, tr('Jobs & referrals'), _Section.jobs),
              (Icons.business, tr('Company reviews'), _Section.reviews),
              (Icons.dashboard_outlined, tr('All tools'), _Section.tools),
            ])
              ListTile(
                leading: Icon(item.$1),
                title: Text(item.$2),
                onTap: () {
                  Navigator.pop(context);
                  openSection(item.$3);
                },
              ),
            ListTile(
              leading: const Icon(Icons.tune),
              title: Text(tr('Choose interests')),
              onTap: () {
                Navigator.pop(context);
                _chooseInterests();
              },
            ),
            const Divider(),
            if (uid != null)
              ListTile(
                leading: const Icon(Icons.logout),
                title: Text(tr('Log out')),
                onTap: () {
                  Navigator.pop(context);
                  attempt(() => db.auth.signOut(scope: SignOutScope.local));
                },
              )
            else
              ListTile(
                title: Text(tr('Sign up or log in')),
                onTap: () {
                  Navigator.pop(context);
                  signed();
                },
              ),
          ],
        ),
      ),
    );
    final body = SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: kIsWeb ? double.infinity : 820),
          child: Column(
            children: [
              if (community.loading)
                const LinearProgressIndicator(minHeight: 2),
              if (community.warning != null)
                ListTile(
                  title: Text(
                    community.warning!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: TextButton(
                    onPressed: start,
                    child: Text(tr('Retry')),
                  ),
                ),
              Expanded(
                child: _PanelMotion(
                  (tab, section),
                  child: IndexedStack(
                    index: tab,
                    children: [
                      Feed(
                        key: feedKey,
                        website: kIsWeb,
                        onBuddy: () => openSection(_Section.buddy),
                      ),
                      if (tab == 1) newsPage() else const SizedBox(),
                      const SizedBox(),
                      inbox(onPeople: () => openSection(_Section.people)),
                      toolsPage(open: openSection),
                      if (kIsWeb)
                        KeyedSubtree(
                          key: ValueKey(section),
                          child: sectionBody ?? const SizedBox.shrink(),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (kIsWeb) return website(context, drawer, body, unread, messages);
    return Scaffold(
      appBar: AppBar(
        title: const Text.rich(
          TextSpan(
            text: 'Dial',
            children: [
              TextSpan(
                text: 'Down',
                style: TextStyle(color: accent),
              ),
            ],
          ),
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
        ),
        titleSpacing: 0,
        actions: [
          IconButton(
            tooltip: tr('Notifications'),
            onPressed: () {
              if (signed()) _showNotifications();
            },
            icon: Badge.count(
              count: unread,
              isLabelVisible: unread > 0,
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
          if (me.isEmpty)
            TextButton(onPressed: signed, child: Text(tr('Log in')))
          else
            IconButton(
              tooltip: tr('My profile'),
              onPressed: () => viewProfile(me),
              icon: avatar(me),
            ),
          const SizedBox(width: 6),
        ],
      ),
      drawer: drawer,
      body: body,
      bottomNavigationBar: NavigationBar(
        height: 68,
        selectedIndex: tab,
        onDestinationSelected: select,
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: tr('Feed'),
          ),
          NavigationDestination(icon: Icon(Icons.newspaper), label: tr('News')),
          NavigationDestination(
            icon: CircleAvatar(
              radius: 17,
              backgroundColor: accent,
              child: Icon(Icons.add, color: Colors.black),
            ),
            label: tr('Post'),
          ),
          NavigationDestination(
            icon: Badge.count(
              count: messages,
              isLabelVisible: messages > 0,
              child: const Icon(Icons.chat_bubble_outline),
            ),
            label: tr('Inbox'),
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            label: tr('Tools'),
          ),
        ],
      ),
    );
  });
}

Widget toolsPage({ValueChanged<_Section>? open}) => stack([
  heading(tr('Your toolkit')),
  ListTile(
    leading: const Icon(Icons.language),
    title: Text(tr('Language')),
    subtitle: Text(languages[languageCode.value]!),
    onTap: () => pickLanguage(navigator.currentContext!, prefs),
  ),
  for (final item in <(IconData, String, String, _Section)>[
    (
      Icons.menu_book,
      tr('CC Dictionary'),
      tr('Look up 112 terms'),
      _Section.dictionary,
    ),
    (
      Icons.copy,
      tr('Templates'),
      tr('Create and personalize replies'),
      _Section.templates,
    ),
    (
      Icons.headset_mic,
      tr('Coach'),
      tr('Practice with eight mini lessons'),
      _Section.coach,
    ),
    (Icons.timer, tr('AHT Runner'), tr('Race the clock'), _Section.runner),
    (
      Icons.call,
      tr('Call simulator'),
      tr('Take a mock customer call'),
      _Section.simulator,
    ),
    (
      Icons.fact_check,
      tr('QA evaluator'),
      tr('Score transcripts and share results'),
      _Section.evaluatorView,
    ),
    (
      Icons.work_outline,
      tr('Jobs'),
      tr('Search jobs and request referrals'),
      _Section.jobs,
    ),
    (Icons.business, tr('Reviews'), tr('Explore employers'), _Section.reviews),
    (Icons.handshake, tr('Buddy'), tr('Find a peer'), _Section.buddy),
    (
      Icons.emoji_events,
      tr('Leaderboard'),
      tr('Community highlights'),
      _Section.leaderboardView,
    ),
  ])
    Card(
      child: ListTile(
        leading: Icon(item.$1, color: accent),
        title: Text(item.$2),
        subtitle: Text(item.$3),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          if (open != null) {
            open(item.$4);
          } else {
            push(item.$4.page());
          }
        },
      ),
    ),
]);
Widget library(String key, String title) => frame(
  title,
  Library(
    key,
    List<Map>.of(data(key).map((r) => Map<String, dynamic>.of(r))),
    key: ValueKey((key, languageCode.value)),
    originals: key == 'templates' ? rows(content['templates']) : const [],
    onUse: () => activity('templates'),
  ),
);
