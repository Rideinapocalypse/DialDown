# DialDown feed

This update applies to the Flutter project with inline chat. Merge the update from the directory containing pubspec.yaml. Keep a backup of local edits. The full source archive includes the platform projects with the original placeholder bundle ID. Keep your existing signing settings for device builds.

## Use the feed

Tap a title or body to read the discussion. Tap a username to open the profile. The reply button expands up to three comments and an inline reply field. Open the discussion to edit or delete your own replies. Use the three-dot menu for copy, edit and delete. Sample replies stay in memory. Live posts use the existing Supabase comments table. Replying in Unanswered removes the post from that filter.

Use the bookmark next to the feed heading to limit results to saved posts. The spacing control switches between compact and comfortable cards. This preference is saved per account on this device. Filters can be combined. The CSAT meter appears after the first vote and reports the percentage of positive votes. Relative timestamps use the device clock. Hover or long press on the date for the original timestamp.

For You gives priority to chosen interests, followed by topics from bookmarks, then positive reactions. Ranking uses the loaded posts and existing account data. It sends no new analytics. Post content stays in the author's language.

## Optional verified expert labels

No accounts are approved by default. Enable only if the database enforces unique usernames, ownership of post authorship and stable profile IDs. Use the public profile UUIDs of people you have personally verified. Never put credentials in build flags. These IDs are visible in the client. With this option enabled the profiles query also selects id. This is a display label only and grants no permissions.

Pass the same flag for Web, iOS and Android when running or building. Replace the example IDs before use.

```sh
flutter run -d chrome --dart-define=DIALDOWN_EXPERT_IDS=uuid1,uuid2
flutter build web --release --dart-define=DIALDOWN_EXPERT_IDS=uuid1,uuid2
```

## Editing

- lib/widgets/feed_card.dart contains card layout, reactions, scoring, inline replies and interest weights.
- lib/screens/feed.dart handles sorting, filters and density.
- lib/translations.dart holds interface labels. Relative time uses lib/language.dart.
- test/modern_feed_test.dart exercises the feed in three languages with demo posts.

Run flutter test --dart-define=DEMO=true for widget tests and flutter test test/repository_test.dart for the simulated Supabase test. No schema migration is needed.
