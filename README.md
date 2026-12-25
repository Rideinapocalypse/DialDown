# DialDown • Flutter edition

See [Language options](LANGUAGES.md) for English, German and Turkish settings.
The UI, navigation, forms, state and Supabase requests are implemented in Dart. The platform folders provide the standard Flutter launchers. Flutter compiles the web version to browser assets, including generated JavaScript. There is no embedded community page or WebView.

## First run on your Mac

1. Unzip into a new folder under ~/Development, outside iCloud Drive. Keep your working dialdown-local project as a backup. Open the folder containing this README and pubspec.yaml in VS Code.
2. Install the Flutter extension and run these commands in the integrated terminal.

```sh
flutter pub get
flutter run -d chrome --dart-define=DEMO=true
```

3. In Run and Debug, choose **DialDown · Demo (no database)** for editing sample screens. Choose **DialDown · Supabase** to connect to the original project. The demo skips Supabase and remote listings. Some features require a signed-in account and are only available in connected mode.
4. To run the connected version from the terminal, use `flutter run -d chrome`. Guests can browse public content when permitted by the existing database policies. You may need to log in again. WebView sessions do not migrate automatically.

## Install on iPhone

Your local signing changes were unavailable here. Use your existing team and bundle identifier so iOS recognizes this as the same app. The supplied project has the default com.example.dialdown identifier. Choose a different registered ID for a side-by-side test installation.

```sh
flutter pub get
(cd ios && pod install)
open ios/Runner.xcworkspace
```

In Xcode, select Runner → Signing & Capabilities. Set the team and bundle identifier for all configurations. Then run `flutter devices` followed by `flutter run --release -d DEVICE_ID`. Substitute the ID reported for your iPhone. A debug build requires Flutter or Xcode to launch on a physical iPhone.

For an existing signed setup, an alternative is to duplicate the working project outside iCloud, keep its ios and android directories, and replace lib, assets, test, .vscode, pubspec.yaml and pubspec.lock with the versions here. Replace those directories completely so the older WebView code is absent. Keep the fonts folder. Ensure iOS targets 13 or newer, Android includes INTERNET, and its manifest queries include android.intent.action.TTS_SERVICE. Run flutter clean and flutter pub get in the duplicate. If it uses CocoaPods run pod install inside ios. Preserve your own app version and use a higher build number for distribution.

## Android and Web

For Android use an emulator or a connected device and run `flutter run -d DEVICE_ID`. A test APK can be built with `flutter build apk --debug`. Before publishing, set your registered app ID and production signing. The stock release configuration still uses a debug signing key.

For a domain root, run `flutter build web --release --no-web-resources-cdn`. For the existing GitHub Pages path add `--base-href /DialDown/`. Serve the complete build/web directory over HTTPS. To preview locally run `python3 -m http.server 8080 --directory build/web` and open http://localhost:8080.

## Editing guide

Use Cmd+P in VS Code to open any file below. Press Cmd+Shift+F to search for the exact words shown on screen. Save Dart changes during a debug run for hot reload. Restart after changing JSON, startup code or dependencies. Dart files using `part of` share imports from their parent library. Add new imports to main.dart or library.dart.

| What you want to edit | File under lib/ |
| --- | --- |
| Colors, fonts, startup and Supabase initialization | main.dart |
| Navigation, drawer, tool menu and polling | screens/home.dart |
| Common forms, avatars, image picker, layout and dialogs | widgets/common.dart |
| Login, registration, reset password and onboarding | screens/auth.dart |
| Search, filters, languages, post cards and reactions | screens/feed.dart |
| Post editor, photos, discussion and replies | screens/post.dart |
| Avatar, bio, role and status | screens/profile.dart |
| Friends, requests and member search | screens/friends.dart |
| Inbox, read indicators and chat | screens/messages.dart |
| Notification list and actions | screens/notifications.dart |
| Daily and weekly prompts, streak and previous winner | screens/challenges.dart |
| Peer matching | screens/buddy.dart |
| Rankings, trending tags and badge display | screens/leaderboard.dart |
| News, mood, tips and live listing requests | screens/news.dart |
| Vacancies and referral message generator | screens/jobs.dart |
| Employer reviews and rating breakdowns | screens/reviews.dart |
| Voice playback, hold, mute and practice QA | screens/simulator.dart |
| Transcript scoring and result sharing | screens/evaluator.dart |
| Dictionary, coaching, template editor and common search | dictionary.dart, coach.dart, templates.dart, library.dart |
| AHT Runner timing, points and results | runner.dart |
| Supabase project and original public client key | services/config.dart |
| Account data, table reads, presence and notification delivery | services/community.dart |
| Voting, bookmarks and badge rules | services/activity.dart |

For a simple first edit, change a definition in assets/data/dictionary.json or add a scenario to assets/data/game.json. Preserve the existing field names. The game uses a zero-based correct-answer index. All 25 content collections are separate JSON files in assets/data. Saved local template edits take precedence over templates.json. Long press a template to copy it or tap to fill placeholders.

## Data and verification

See [DATABASE.md](DATABASE.md) before testing with real users. No migration, SQL script or service-role key is required for the supplied connection. No live database backup is included.

```sh
flutter analyze
flutter test
flutter test --dart-define=DEMO=true
```

The normal suite uses a mock HTTP client for Supabase. The demo suite runs offline UI checks. This project was developed with Flutter 3.32.8 and Dart 3.8.1. Native device signing, builds, real account access and platform voice support require verification on your devices.
