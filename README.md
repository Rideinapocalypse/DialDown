# DialDown • Flutter edition

See [Language options](LANGUAGES.md) for English, German and Turkish settings.

## Install on iPhone

Your local signing changes were unavailable here. Use your existing team and bundle identifier so iOS recognizes this as the same app. The supplied project has the default com.example.dialdown identifier. Choose a different registered ID for a side-by-side test installation.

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