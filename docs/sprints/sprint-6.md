# Sprint 6 · Pushes and the bell

Dates: Nov 30 to Dec 1. Status: finished in code up to the send, waiting on Caleb: the Firebase project and the Apple push key don't exist yet (decision 6), so no push has reached a phone.

Branch `sprint-6/pushes`, cut from `main` at d48870b (Sprint 5 merged). Built by four builders in parallel worktrees against a contract set first (Caleb, Nov 30), then merged here.

## What was built

- **Allow notifications** (`MvpNotify`, `lib/features/notify/`). Rounds asks in its own words before the phone's prompt:
  - It shows once per phone (decision 5), after Join or start a group, and at the next open for anyone set up before this sprint.
  - Turn on notifications shows the phone's own prompt (`permission_handler`, decision 1). Not now goes to Home without the prompt.
  - It doesn't show when the phone already allows pushes or has them blocked.
  - The first Home after setup still plays Motion 23.
- **Each phone registers for pushes** (`lib/core/pushes/`):
  - With its token and the IANA name of the zone it is in, on sign-in, every open and every token change (`register_device`).
  - The token is forgotten before sign-out (`forget_device`).
  - Firebase starts only when its options are passed at build time. Until then the app runs on `NoPushMessages` (decision 16).
- **Tapping a push opens what it is about:** the event page, or its Secret Santa, inside the Home tab. It works from closed and from the background, and waits until the person is set up and past Allow notifications.
- **The in-app banner** (Motion 9). A push that arrives while the app is open drops a banner in from the top, which leaves after 3 s. Tapping it opens the push's target. Reduce Motion gets the fast crossfade.
- **Notifications** (`MvpInbox`, `MvpInboxEmpty`, `lib/features/inbox/`):
  - It is pushed inside the Home tab from the bell, split into New and Earlier by the time it was last opened. Opening it clears the dot.
  - Each row shows the actor's face, a sentence and when it came. A Reply button sits on invites and nudges you haven't answered.
  - Every row opens what it is about.
  - It has the empty, loading, couldn't load and pull-down states.
  - The list fills from the server whether pushes are on or not.
- **The bell on Home** (`MvpHome`'s header, Motion 9): bell, "+", avatar. It carries the coral dot and "Notifications, N new" while rows are new. A push that arrives rings the bell once (Glide) and pops the dot on (Pop); a dot already on stays still.
- **Nudge** (`MvpGuests`, `MvpSantaHost`, `MvpOwedNudged`, Motion 12's Nudge tile):
  - Only the host sees it: on each No reply yet row of the guest list, and on each "hasn't answered" row of Secret Santa's host setup, before the draw.
  - Tapping it sends at once. A paper plane flies off, and the button settles into a quiet "Nudged" for 24 hours.
  - It never shows on a cancelled or past event.
- **The words held back in Sprint 5 for pushes:**
  - the cancel sheet reads "Everyone who was invited will be told. This can't be undone.";
  - the cancelled banner adds "Everyone who replied has been told.".
- **The server's sender, up to the send** (`supabase/functions/send-push/`, Deno). Woken by the database, it:
  - claims unsent notifications, so no push goes twice;
  - skips anyone who has left the group;
  - writes each push's words in each phone's own zone;
  - sends through FCM's HTTP v1 API once `FIREBASE_SERVICE_ACCOUNT` is set, and until then only logs (LogSender).
- **Push words in the strings file** (decision 4): 22 `push*` keys. `scripts/export_push_words.py` writes them to `supabase/functions/send-push/push_words.json`, and `check_push_words` (in `check_all.py`, with self-test cases) fails when the two differ.
- **Native:**
  - Android: `POST_NOTIFICATIONS` in the manifest, and `compileSdk` 37.
  - iOS: `remote-notification` in Info.plist, `Runner.entitlements` with `aps-environment` development, and the Swift Package Manager pins for Firebase.
  - Both debug builds compile.

## What was left out, and why

- **The entry's "Not yet":** the notification switches and reminder times in Settings (Sprint 11); pushes for polls, chat, money and the bring list (their own sprints).
- **Where a board draws a later sprint's part, also left out:**
  - `MvpInbox`'s Vote, Pay, chat and "joined" rows;
  - the empty state's "paybacks" (it says "reminders" until Money);
  - the cancel sheet's "The chat and the bring list go with it." (Sprints 9 and 12, Sprint 5's decision 5).
- **The Sunday week-ahead digest** is in the spec but not in this sprint's entry.
- **The send itself:** no Firebase project, no Apple push key, `send-push` not deployed.

## Schema changes

**`20261201002555_create_pushes.sql`** (251 new database tests; 1,645 in all, 41 files):

- **New tables, each with row-level security, policies and tests:**
  - `device_tokens` (token, user_id, platform, time_zone, updated_at): the owner reads their own.
  - `notifications` (id, user_id, kind, event_id, actor_id, data, created_at, pushed_at): the owner reads their own while an active member of the event's group.
  - `notification_prefs` (the four switches and `lead_times`): the owner reads their own. Made for every profile by a trigger, existing ones backfilled.
  - `reminders` (event_id, user_id, send_at, kind, sent_at): the owner reads their own while a member.
  - `nudges` (from_user, to_user, kind, event_id, sent_at): the sender reads what they sent while a member. `kind` gains `santa` (decision 9).
  - The app writes none of them directly.
- **`profiles.inbox_seen_at`.** Nobody can select it. It is read through `inbox_seen_at()`, and `mark_inbox_seen()` sets it, returning the value before.
- **Functions the app calls:** `register_device`, `forget_device`, `inbox_seen_at`, `mark_inbox_seen`, `send_nudge(nudge_event_id, nudge_to, nudge_kind)`.
- **Internal functions,** callable only by the database's owner:
  - `notify_people`: the one writer of the bell's rows. It writes only for active members, never the actor.
  - `rebuild_reminders`.
  - `queue_due_reminders(at)`, run by `pg_cron` every minute (job `queue_due_reminders`), which then wakes `send-push`.
  - `kick_send_push()`, through `pg_net`. It wakes the function only when the Vault secrets `send_push_url` and `send_push_secret` exist; today it does nothing.
- **Triggers:** reminders follow an event's time, zone and status, a person's answer, joining or leaving, and lead times. `tell_about_event` (new, changed, cancelled) and `tell_names_drawn` write the bell's rows. `wake_send_push` runs after rows are written.
- **Reminders** go out at 1 week, 1 day and 2 hours before, counted on the event's own clock, so a daylight-saving change doesn't move them. A day-only event gets 1 week and 1 day at 9 AM in its zone (decision 3).
- **New errors:** RD016 `nudge_too_soon`, RD017 `nothing_to_nudge`. The next free code is RD018.
- **`pg_net`** is installed in `extensions`.

`/rls-audit` (Nov 30) passes on all six checks:
- nobody reads another person's tokens, notifications, settings, reminders or nudges;
- a leaver reads and receives nothing new;
- no Secret Santa pair is ever in a notification;
- the internal functions refuse every app role.

It made one low note, which stays waiting on Caleb (known bugs): the trigger functions don't take execute back from `service_role`. Postgres never calls a trigger function directly, so it can't be used.

## Decisions made along the way

Approved by Caleb on Nov 30, before the build:

1. **The phone's permission prompt comes through `permission_handler`,** so Allow notifications works before Firebase exists.
2. **Reminders go to everyone in the group except Can't go:** Going, Maybe and No reply yet.
3. **A day-only event's reminders** are 1 week and 1 day before, each at 9 AM in the event's zone. It has no 2-hour reminder.
4. **Push words live in the strings file** as `push*` keys, exported to `send-push`, with a check that fails when they drift.
5. **"Allow notifications was answered" is kept on the phone** (`shared_preferences`), like the phone's own permission, which a reinstall resets too.
6. **Build up to the send.** The FCM call and the Firebase settings sit behind interfaces until the Firebase project and the Apple key exist.

Made while building, each to keep or change:

7. **Who a push goes to:**
   - **A new event:** every member but the host, including the next event of a repeat that `make_next_repeats` makes.
   - **A change:** only a change of the start (time or day) or the place, to everyone who replied. A title, note or zone-only edit tells nobody, because `update_event` saves the phone's zone on every edit.
   - **A cancel:** everyone who replied.
   - **Names drawn:** everyone who said "I'm in" except the host.
   - **Nobody is told about their own act.**
8. **A cancel tells those who replied** (the spec, and `MvpEventCancelled`'s "Everyone who replied has been told."), but `MvpEditCancel`'s sheet says "Everyone who was invited will be told." The build keeps both as drawn. One should change: see the open questions.
9. **Nudges:**
   - `nudges.kind` gains `santa`, for Secret Santa's host setup.
   - The 24 hours count per person, kind and event, from anyone.
   - The server refuses a nudge on an ended event, and on someone who has answered (RD017).
   - A nudge that lands shows no toast. An already-nudged or just-answered refusal shows a short toast.
   - The plane flies on the tap and comes back if the server refuses.
10. **A reminder processed after its event has started is dropped,** and still marked sent.
11. **People who leave stop reading their old bell rows:** the read policy needs active membership.
12. **Times in a push are 12-hour, in US English** ("Sat, Nov 28 · 5 PM"). The server can't see a phone's 24-hour setting. The weekday and month names in `when.ts` follow the app's formats, not the strings file.
13. **`send-push` marks a row sent before sending it,** so a push goes at most once. A crash mid-wake drops pushes rather than doubling them. Skipped rows count as handled too: someone who left, a switch that is off, no phone. Claiming is a PATCH with `pushed_at=is.null`, so two wakes never take the same row.
14. **Allow notifications:**
    - **Not now is final** until Settings' banner (Sprint 11) can ask again.
    - **Unknown ask state:** while it is still unknown, a set-up person stays where they are. A store that can't be read counts as answered.
    - **Zone fallback:** a phone that can't name its zone registers `UTC`.
    - **Sign-out:** forgetting the token before sign-out gives up after 10 s.
15. **Firebase's options come from build-time settings,** as Supabase's do: `FIREBASE_API_KEY`, `FIREBASE_PROJECT_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_APP_ID_IOS`, `FIREBASE_APP_ID_ANDROID`, `FIREBASE_IOS_BUNDLE_ID`. There is no `google-services.json` or `GoogleService-Info.plist`: those would break the build until the project exists.
16. **Android `compileSdk` is 37,** because `permission_handler_android` needs it. `minSdk` and `targetSdk` are unchanged; iOS stays at 15.0.
17. **iOS builds its plugins through Swift Package Manager,** so `permission_handler`'s calendar and contacts code is compiled in, because Info.plist has their usage lines. This bears on Sprint 5's decision 30.
18. **The in-app banner:**
    - **No avatar:** it shows the Rounds mark on plum where Motion 9 draws a friend's face, because a push carries no face.
    - **Corner:** `radius-md` (the token's "banners") where the board draws 22.
    - **Lift:** it leaves on `durationBase` (450 ms) where the board says 350.
    - **Gestures:** it pauses while touched and swipes up to go, like the toast.
    - **Its 3 s** sits with the other allowed waits in `timing.dart`.
19. **Notifications:**
    - **Reply:** only the first waiting Reply is coral, and later ones are fill (one coral per screen). A row waits on you only while its event is still on.
    - **"Moved" rows** give the new day and time ("to Sat, Nov 21 at 5 PM"), because a row can't tell whether the day changed too.
    - **Reminder rows** show `MvpNotify`'s calendar tile; no board draws one.
    - **The error heading** is "Couldn't load what's new", because "notifications" broke mid-word at the largest text.
    - **When a row came:** "Just now", minutes, hours under 4, then the time, Yesterday, the weekday, Last week, then the date.
    - **Opening the list:** every load marks it seen, and the New and Earlier split stays the one the list opened with.
    - **The newest 50 rows** make up the list and the count.
20. **The bell rings for every Sprint 6 push,** since each one needs you. Chat (Sprint 9) gets the dot only.
21. **The dots** take their boards' sizes, named in `ComponentAmounts`: 10 on a row (`MvpInbox`) and 9 on the bell (`MvpHome`). The tab bar's stays `space-2`. The dot's pop is `durationFast` of wait, then `durationFast` of pop, where the board says 150 and 300 ms.
22. **Motion 12's Nudge tile is built here,** with the first Nudge (`NudgeButton`, shared, for Money and polls later). The plane flies on `durationSlow` where the board says 650 ms. "Nudged" takes `MvpOwedNudged`'s look.
23. **A one-word button label shrinks to fit** at the largest text rather than breaking mid-word (`WidestWordFits` in `AppButton`). This removed the size-test exemptions for "Turn on notifications" and Join's button.
24. **Allow notifications' rows** are a small row of their own, with `MvpNotify`'s stroke-2 check (`AppIcons.checkLight`). Their lines start and stop `space-4` inside the group, as drawn.
25. **CI's database job** starts the local stack without the Edge runtime, which only `send-push` needs.
26. **The repo checks skip folders that are another git worktree,** such as an agent's under `.claude/worktrees/`.

## Names added or changed

- **Tables** (already listed): `device_tokens`, `notifications`, `notification_prefs`, `reminders`, `nudges`. Column `profiles.inbox_seen_at`.
- **Server functions,** each in `docs/names.json` and awaiting Caleb's approval:
  - called by the app: `register_device`, `forget_device`, `inbox_seen_at`, `mark_inbox_seen`, `send_nudge`;
  - internal: `notify_people`, `rebuild_reminders`, `queue_due_reminders`, `kick_send_push`;
  - triggers: `make_notification_prefs`, `reminders_follow_event`, `reminders_follow_rsvp`, `reminders_follow_person`, `tell_about_event`, `tell_names_drawn`, `wake_send_push`.
- **Edge Function:** `send-push`, the spec's name.
- **Routes:** `/notify` (Allow notifications) and `/home/notifications` (Notifications).
- **Packages** (approved Nov 30): `firebase_core`, `firebase_messaging`, `permission_handler`, `shared_preferences`.
- **New shared pieces:**
  - `NudgeButton`;
  - `AppPushBanner` and `PushBannerHost`;
  - `NewDot`'s `size`;
  - `AppIconButton`'s `iconMotion` and `dotMotion`;
  - `RowHairline`'s `endInset`;
  - `AppIcons` `plane`, `gift`, `money` and `checkLight`.

## Known bugs and rough edges

- **No push has been sent.** Firebase, the Apple key, the function's secrets and its deploy are Caleb's (see "Before the phones").
- **The `send-push` tests (59 cases) have never run under Deno,** which isn't installed here; they pass under node through a shim. CI doesn't run them yet.
- **`firebase_messaging` 17 marks `getToken`/`onTokenRefresh` deprecated.** They are kept, because `send-push` sends to FCM registration tokens.
- **Nudge isn't disabled offline** as the build notes ask. The app can't tell it's offline yet (Sprint 1's decision 12); a failed nudge shows the problem toast with Retry.
- **Nudge's plane always flies to the right,** even in a right-to-left language. English only today.
- **The audit's low note:** the trigger functions don't take execute back from `service_role`. It can't be used; a later migration can tidy it.
- **No test pins four of the design-check fixes:**
  - Allow notifications' line inset;
  - the two dot sizes;
  - the tab bar's dot staying `space-2`;
  - the banner's `radius-md`.

  The second design check passed them by reading the code; a later edit could undo one silently. Motion 9's 22 px banner corner is a prototype value with no token, so `radius-md` stays.
- **The phone steps change data by hand** (a reminder's `send_at`, a leaver's `left_at`), because the app has no Leave group and reminders are days away.

## Done-when checks

| Line | Checked by | Result |
| --- | --- | --- |
| A reminder lands on a locked iPhone and a locked Android phone, and tapping it opens the event. | `test/core/navigation/reminder_tap_test.dart` (a tapped reminder opens the event, from closed and from the background, iPhone and Android), `push_taps_test.dart`, `app_pushes_test.dart` | Tapping: passes in tests. Landing on a locked phone: **not run**, needs Firebase (B1, B2) |
| A phone set to Eastern gets the reminder for an 8 PM Central event reading 9 PM. | `reminders_test.sql` (the 2-hour reminder's moment), `test/features/inbox/inbox_words_test.dart` and `pushes_done_when_test.dart` (the bell's row reads 9 PM), `send-push/words_test.ts` and `when_test.ts` (the push's words) | The database and the app pass. The push's words are unrun under Deno. On a phone: **not run** (A6, B3) |
| A second nudge to the same person inside 24 hours is refused by the server. | `send_nudge_test.sql` (refused at 23 h 59 m, allowed after 24 h, per person) | Passes. On a phone: not run (A3) |
| With pushes turned off on the phone, the bell's list still fills. | `notifications_test.sql` (rows with no phone and no send), `pushes_done_when_test.dart` (blocked, no push service, the dot and the row show) | Passes. On a phone: not run (A2, B4) |
| Someone who has left the group gets nothing. | `notifications_test.sql`, `reminders_test.sql`, `send_nudge_test.sql`, `pushes_access_test.sql`, `send-push/send_pending_test.ts` | The database passes; `send-push`'s test is unrun under Deno. On a phone: not run (A5, B5) |
| Changing an event's time moves its reminders. | `reminders_test.sql` (moved, sent ones remade, a note edit leaves them, daylight saving) | Passes. On a phone: not run (A4, B6) |

### Steps on real phones

Part A can be run today, with Sprint 6's migration on live. Part B needs Firebase, the Apple key and `send-push` deployed. The test people are Sam, Jordan, Alex, Riley, Casey, Morgan and Taylor; Sam owns The Usuals.

**A1. Allow notifications, once.**
1. Sign in as Taylor on a phone that has never had Rounds, and set up a profile and a group.
2. Expect Allow notifications before Home, and no phone prompt yet.
3. Tap Not now. Expect Home, and still no prompt.
4. Close the app fully and open it again. Allow notifications must not come back.
5. Sign in as Jordan, who was set up before this sprint. Expect Allow notifications once.
6. Tap Turn on notifications. Expect the phone's own prompt. Answer Don't Allow. Expect Home.
7. Sign out and in as Jordan again. Expect no second ask.

**A2. The bell fills with pushes off.**
1. On Jordan's phone (pushes off since A1), and as Sam on another phone, make "Game night".
2. Pull Home down on Jordan's phone. Expect the dot on the bell.
3. Tap the bell. Expect "Sam invited you to Game night, …" under New, with Reply.
4. Go back. The dot has gone, and the row is under Earlier next time.
5. As Sam, change Game night's time, then cancel it. Expect a "moved" row, then a "cancelled" row.
6. Tap a row. Expect the event, inside Home.

**A3. Nudge, and the 24-hour refusal.**
1. As Sam, make "Dinner". Jordan answers; Alex and Riley don't.
2. Open Dinner's guest list as Sam. Expect Nudge on Alex's and Riley's rows only.
3. Tap Nudge on Alex. Expect the plane, then a greyed "Nudged".
4. Pull down: still "Nudged", and it can't be tapped.
5. Nudge Riley too: the day is per person.
6. As Alex, open the bell. Expect one "Sam nudged you" row with Reply.
7. As Jordan (not the host), open the guest list: no Nudge.
8. Repeat on a Secret Santa's host setup, for someone who hasn't answered.
9. The next day, Alex's Nudge is back and can be sent again.

**A4. Moving the time moves the reminders.**
1. As Sam, make "Picnic" two days away at 8 PM.
2. In the Supabase dashboard's `reminders` table, expect the 1-day and 2-hour rows (the 1-week one would be in the past).
3. Move Picnic a day later. Expect the rows at the new times.
4. Edit only its note. Expect the same rows, not new ones.

**A5. Someone who left gets nothing.**
1. The app has no Leave group yet. In the SQL editor, set `left_at = now()` on Morgan's `memberships` row.
2. As Sam, make an event, change it and nudge.
3. As Morgan: nothing new in the bell, and no `reminders` rows.

**A6. Another zone.**
1. Make an event at 8 PM Central.
2. On a phone set to Eastern, the event and its bell row read 9 PM.

**B1 and B2. A reminder on a locked phone.**
1. As Alex on an iPhone (B1), then Riley on an Android phone (B2), turn on notifications. Android 13 and later shows the phone's prompt.
2. As Sam, make an event a little over two hours away.
3. In the dashboard, bring Alex's 2-hour reminder's `send_at` a minute forward.
4. Lock the phone. Expect the push on the lock screen ("Starts in 2 hours. …").
5. Tap it. Expect the event, inside Home.
6. Repeat with the app swiped away, and with it in the background.
7. With the app open, expect the in-app banner instead. Tapping it opens the event.

**B3. Eastern reads 9 PM.**
1. As Casey, on a phone set to Eastern with notifications on, open the app once.
2. As Sam, make an 8 PM Central event, and bring Casey's reminder forward.
3. Expect the push to read 9 PM.
4. Set the phone to Central, open the app, and repeat on a new event: 8 PM.

**B4. Pushes off.**
1. Jordan turns Rounds' notifications off in the phone's Settings.
2. As Sam, make an event. Expect no push on Jordan's phone, and the dot on the bell when the app opens.

**B5. Someone who left gets no push.**
1. With Morgan's notifications on, mark Morgan left as in A5.
2. As Sam, make an event and nudge. Expect no push and no bell row for Morgan.

**B6. Moving the time moves the push.**
1. Bring a 2-hour reminder a few minutes forward, then move the event a day later.
2. Expect no push at the old time, and the new one when brought forward.

**B7. Names drawn, and the other kinds.**
1. As Sam, draw a Secret Santa. Everyone in it but Sam gets "Names are drawn", which opens the Secret Santa.
2. A new, changed and cancelled event and a nudge each push once to the right people, and never to the person who did it.

**B8. One person, two phones.**
1. Jordan signs in on a second phone with notifications on. Both get pushes.
2. Jordan signs out on the first. Only the second keeps getting them.

### Before the phones (Caleb)

1. Answer decisions 7 to 26, and approve the 17 new server function names.
2. **Live, for Part A:**
   - `pg_net` must be enabled on live (the migration installs it, as `pg_cron` was for Sprint 5).
   - Sprints 3 to 5's migrations went to live on Dec 1 (Caleb's word, after a dry run). Sprint 6's goes after the merge: `supabase db push --remote --dry-run`, then without `--dry-run`.
3. **For Part B,** once the Firebase project and the Apple push key exist:
   - In Firebase, add the iOS and Android apps and upload the APNs key.
   - Pass the six `FIREBASE_*` settings at build time.
   - Set the function secrets `FIREBASE_SERVICE_ACCOUNT` and `SEND_PUSH_SECRET`.
   - Run `supabase functions deploy send-push` (deploying is Caleb's).
   - Add the Vault secrets `send_push_url` and `send_push_secret` on live. `supabase/functions/send-push/README.md` has each step.
   - Turn on the Push Notifications capability for the App ID. The entitlements file says `development`; a TestFlight build needs `production`.

## Checks, Dec 1

- `python3 scripts/check_all.py` (names, references, Dart rules, release guards, push words) and `flutter analyze`: clean. `scripts/selftest.py`: 86 of 86.
- `flutter test`, the whole suite except the `system_tz` tag (those run per zone in CI): 3,134 passed, 16 skipped, after the design-check fixes.
- `supabase test db`: 1,645 passed in 41 files.
- `db lint` and `db advisors --type security`: no issues.
- `flutter build apk --debug` and `flutter build ios --simulator --debug`: build (builder A, before the merge).
- `send-push`: 59 tests pass under node; unrun under Deno. A local run, with LogSender and the Vault secrets set by hand and then removed, logged the right pushes and skipped the person who had left.
- Not run: real phones, live, a real push.

## Where the next sprint picks up

Sprint 7 · Find a date (week of Dec 14):

1. Caleb's part on Sprint 6: the decisions and names, live, and Part A of the phone steps. Part B waits for Firebase and the Apple key.
2. Restate Sprint 7's entry (`/sprint 7`). Its poll pushes come through `notify_people` with a new kind, their words as new `push*` keys, and a row in `PushKind` and the inbox's words.
3. Set the builders' names and interfaces first, as this sprint did.
