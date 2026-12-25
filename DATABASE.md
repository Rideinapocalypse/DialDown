# Existing Supabase project

The app uses supabase_flutter and the same project URL and public client key as the uploaded app. No data dump, SQL migration, table creation, schema changes, admin keys, account imports or policy updates are part of this package. Keep your service-role credentials and database password out of the client.

The fields below come from the supplied code. They have not been checked against your live schema. Keep Row Level Security enabled. A client-side author check helps with the UI but cannot enforce permissions. Confirm that your database policies already enforce ownership and limit private messages and notifications to the intended accounts.

| Table | Fields used by the app |
| --- | --- |
| profiles | id, username, role, color, avatar_url, bio, location, tenure, joined_at |
| posts | id, author, role, title, body, tags, image_url, csat, dsat, language, created_at |
| comments | id, post_id, author, text, color |
| votes | user_id, post_id, direction |
| saves | user_id, post_id |
| badges | user_id, badge_id |
| friends | requester_username, recipient_username, status |
| messages | id, sender_username, recipient_username, body, read, created_at |
| notifications | id, sender_username, recipient_username, type, message, post_id, post_title, read, created_at |
| presence | username, last_seen, updated_at, status_emoji, status_message |

The app expects the existing posts-to-comments relationship and a unique presence username. Images use data URLs as before, with a 5 MB input limit. If a profile is missing after authentication, the client attempts to insert one using the signup metadata. It does not replace an existing profile during login. Signing in can update presence and earned badges. Pull to refresh the feed. Messages, friends, notifications and presence refresh every 15 seconds while active. The home feed requests the latest 100 posts. The inbox requests up to 150 sent and 150 received messages. Older rows stay in Supabase. Rankings and challenges reflect the loaded posts.

The app sends vote changes, reads counts and conditionally updates post totals. These are separate requests using the existing tables. If row visibility is restricted or another client changed the totals, the app avoids overwriting mismatched counts. Verify vote switching and totals with two test users. This client does not install a database trigger or transaction.

## Account links

The app uses email and password. New mobile signup and password reset links target https://rideinapocalypse.github.io/DialDown/ by default, matching the original recovery page. Browser builds use their current web path. For a different mobile callback build with `--dart-define=RECOVERY_URL=https://your-host.example/path/`. Ensure your chosen browser URL is deployed and allowed in Supabase Authentication URL Configuration. This flow opens email links in the browser. Mobile custom URL schemes are not configured.

## Local and sample content

- Sample posts and profiles come from the included English and Turkish JSON files. Use the feed filter **Community** to hide sample posts. Sample interactions never send post IDs to Supabase. Sample replies stay in memory. Sample bookmarks and votes use local preferences.
- Template edits use the existing device-wide dialdown.templates key. Buddy selection, interests, mood history, daily streaks, review drafts saved as local reviews and practice progress use local preferences scoped to the account or guest. These records are not encrypted storage. Do not enter real customer data.
- The review archive, team mood examples and third-party rating snapshots are bundled data. No shared reviews or buddy table was added. Jobs and news request Remotive and CX Today through RSS2JSON and fall back to labeled examples if the source is unavailable. Remote images may need network access. Speech synthesis depends on installed voices and browser support.
- The call simulator scores handling time, hold and mute use. It does not listen to microphone input or score spoken empathy. Profile pages show the current user's earned badges. Friends shown for other users depend on visibility rules.

## Check before replacing a working install

Use a test account you control. Verify sign-in, password reset, the expected profile and historical posts. Create a disposable post and comment. Confirm they appear in a second session. Test a vote, bookmark, incoming friend request, message, notification and read status between two accounts. Verify image uploads, speech, keyboard layout, offline behavior and signing on both phones. Only remove content you created for testing. Keep the original app and project available until these checks pass.
