import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/material.dart';
import 'language.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:file_selector/file_selector.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'services/config.dart';
import 'library.dart';
import 'runner.dart';
part 'services/community.dart';
part 'services/activity.dart';
part 'widgets/common.dart';
part 'widgets/motion.dart';
part 'screens/home.dart';
part 'screens/website.dart';
part 'screens/auth.dart';
part 'screens/feed.dart';
part 'widgets/feed_card.dart';
part 'screens/post.dart';
part 'screens/profile.dart';
part 'screens/friends.dart';
part 'screens/messages.dart';
part 'screens/notifications.dart';
part 'screens/challenges.dart';
part 'screens/news.dart';
part 'screens/jobs.dart';
part 'screens/reviews.dart';
part 'screens/buddy.dart';
part 'screens/evaluator.dart';
part 'screens/simulator.dart';
part 'screens/leaderboard.dart';

const demo = bool.fromEnvironment('DEMO');
const accent = Color(0xffff854d);
const lavender = Color(0xffc0aaff);
final navigator = GlobalKey<NavigatorState>();
final messenger = GlobalKey<ScaffoldMessengerState>();
late SharedPreferences prefs;
final Map<String, dynamic> content = {};
typedef Data = Map<String, dynamic>;
List<Data> rows(dynamic source) => List<Data>.from(source ?? []);
List<Data> data(String key) =>
    rows(content['${key}_${languageCode.value}'] ?? content[key]);
Future<void> loadContent() async {
  final files = (await AssetManifest.loadFromAssetBundle(
    rootBundle,
  )).listAssets().where((f) => f.endsWith('.json') && f.startsWith('assets/'));
  await Future.wait(
    files.map((f) async {
      content[f.split('/').last.split('.').first] = jsonDecode(
        await rootBundle.loadString(f),
      );
    }),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefs = await SharedPreferences.getInstance();
  restoreLanguage(prefs);
  await loadContent();
  if (!demo)
    db = (await Supabase.initialize(
      url: projectUrl,
      publishableKey: anonKey,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.implicit,
      ),
    )).client;
  runApp(application());
}

Widget application() => ValueListenableBuilder<String>(
  valueListenable: languageCode,
  builder: (context, code, _) => MaterialApp(
    locale: Locale(code),
    supportedLocales: languages.keys.map((key) => Locale(key)),
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    navigatorKey: navigator,
    scaffoldMessengerKey: messenger,
    initialRoute: '/',
    title: 'DialDown',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'Roboto',
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xff0e1016),
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.dark,
        primary: accent,
        surface: const Color(0xff171a23),
        surfaceContainerLow: const Color(0xff1c202b),
        secondaryContainer: const Color(0xff613019),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Color(0xff141721),
        indicatorColor: Color(0xff68371e),
      ),
      chipTheme: const ChipThemeData(
        backgroundColor: Color(0xff1b1e28),
        selectedColor: Color(0xff693114),
        side: BorderSide(color: Color(0xff343846)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xff1c202b),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    ),
    home: Home(),
  ),
);
