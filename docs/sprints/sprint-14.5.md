# Sprint 14.5 · Hardening

Dates: Dec 5 to Dec 6, 2026. Status: in progress. Built on `sprint-14.5/hardening` and merged in PR 30 on Dec 6. The migration and `ics` version 2 are on live. It is done when Caleb confirms it, after the phone steps in `docs/sprints/sprint-14.5-phone-steps.md` and the dashboard steps below.

From plan revision 52: the must-fix and should-fix items from the security and performance review of Dec 5, pulled forward from Sprint 15's hardening pass. No screen, board or motion is new. Chat loads differently, and nothing on screen changes.

## What was built

**The database.** One migration, `20261206060533_hardening.sql`, with four new test files.

- **A private rate check.** The table `rate_counts` and the function `check_rate(kind)`. A write past its limit is refused with RD047 `too_many_writes`, and the error's detail names the kind. The limits sit in `app_config`, per person in one shared window (`rate_window_minutes` 60):

  | Kind | `app_config` key | Limit | Counted by |
  | --- | --- | --- | --- |
  | Messages | `rate_messages_max_count` | 300 | `send_message` |
  | Events | `rate_events_max_count` | 20 | the trigger `events_check_rate` (`check_rate_on_insert`), which covers both `create_event` and direct inserts |
  | Expenses | `rate_expenses_max_count` | 30 | `add_expense` |
  | Devices | `rate_devices_max_count` | 10 | `register_device` |
  | Reports | `rate_reports_max_count` | 10 | `report_message`, plus a trigger on direct inserts into `reports` |

  Old rows are pruned as new ones are written.
- **Photos.** At most 5 in one folder (`photo_folder_max_count`), in `profile-photos` and `group-photos`. Both insert policies keep their checks and add the new helper `photo_folder_has_room(bucket_id, name)`. Two uploads at once take turns on an advisory lock.
- **Wrong join codes per address.** `join_group` now also limits wrong codes per network address: 10 an hour (`invite_code_address_misses_max_count` and `_window_minutes`). It picks the address the way `invite_preview` does, stores only a sha256 of it, and reuses RD014. The limit per account stays.
- **Clearing old chats.** `clear_old_chats` looks back only `chat_clear_lookback_days` (3) past the clear day. It uses a full `events_ends_at_idx`, plus a partial `events_cancelled_at_no_end_idx` for cancelled polls.
- **The birthday job** uses `profiles_birth_month_day_idx`.
- **The cron log.** A daily cron job, `clear_old_cron_runs` (03:17 UTC), deletes `cron.job_run_details` rows older than `cron_runs_keep_days` (7).
- **Invites.** An index on `group_invites.created_by`.
- **Reports.** At most one open report of a person per reporter, through a partial unique index. Duplicates already open on live are settled first: the oldest stays open and the rest are dismissed, with nothing deleted.

**The calendar feed** (`supabase/functions/ics/handler.ts`). A token that isn't 48 lowercase hex characters, the only shape the database makes, answers 404 before the database is asked.

**Chat** (`lib/features/chat/`).
- `ChatRepository.messages(eventId, {before, limit = chatPageSize})` reads in pages of 100. The Supabase side reads newest first with a keyset on `created_at`, then `id`.
- The thread opens on the newest 100 and loads older pages about a screen before the reader reaches the top. The list is a reversed `CustomScrollView` built lazily from two `SliverList`s, so rows coming in above or below never move what's on screen.
- A re-read merges the newest page over the pages already loaded (`chat_pages.dart`).
- Chat copies on the phone carry `clearsAt`, the event's end plus the chat's keep days. `ChatThreadCopies.dropCleared` runs once at start-up in `main.dart`.

**The session** (`lib/core/auth/`).
- `SecureSessionStorage` is the `LocalStorage` given to `Supabase.initialize`. It sits over `flutter_secure_storage`, behind the small interface `SecureValues`: the Keychain on iPhone (`first_unlock`, so a push woken in the background can read it) and the Keystore on Android.
- On first start it works in this order:
  1. If the preferences flag `session_store_ready` is missing, which is what a reinstall looks like, it deletes any session in the Keychain.
  2. It moves the old session out of preferences (key `sb-<ref>-auth-token`) into the Keychain.
  3. It sets the flag.
- Android's `allowBackup` is now false.

**Turnstile** (`lib/core/auth/`).
- The sources: `CaptchaTokens`, `TurnstileCaptchaTokens` and `NoCaptchaTokens`.
- **When a token is fetched:** every email send, resend and password sign-in fetches a fresh one, from an invisible `cloudflare_turnstile` challenge that is never placed on screen.
- **The site key** comes from `AppConfig.turnstileSiteKey` (`TURNSTILE_SITE_KEY`). With none set, no token is sent.
- **The challenge page** is `AppConfig.webBase`.
- **On failure:** if a token fails or takes longer than about 10 s, the send goes without one.
- The token reaches Supabase only through the auth interface: `sendCode`, `signInWithPassword` and `SignInAs.signInAs` each take `{captchaToken}`.

**Reports.** `SupabaseReportsRepository.reportMember` treats a unique violation (23505) as done, so reporting a person again while the first report is open changes nothing, as before.

**iOS.** `flutter_inappwebview_ios`, which Turnstile uses, has no Swift package, so CocoaPods brings it in: `Podfile.lock`, and an Embed Pods Frameworks phase in `project.pbxproj`. The pbxproj also carries Xcode's own rewrite (objectVersion 60).

**How it was built.** Four builders ran in parallel worktrees from `efc4088`: the migration, chat, the session and Turnstile. The calendar feed and the reports fix were done in the main session. Each slice was merged with no conflicts.

## What was left out, and why

- **The sprint's own "Not yet":**
  - deleting the seven test accounts (Release);
  - the longer invite code, which waits for the Join board;
  - Turnstile for the invite preview's overall cap;
  - moving chat copies out of preferences into a file;
  - device attestation and alerts on spikes;
  - the review's Low items.
- **The dashboard steps are Caleb's:**
  - the Site URL;
  - leaked-password protection, and a minimum length of 8;
  - Turnstile on, then the sign-in rate limit lowered;
  - pushing the migration to live and deploying `ics`. Nothing is deployed from here.
- **The access audit's two nits.** `service_role` keeps its table rights on `rate_counts`, and keeps execute on `check_rate_on_insert` and `photo_folder_has_room`. The app can't reach either. Tidying them means a second migration, since a committed migration isn't edited.
- **No strings were added.** A refused write shows each screen's existing failure words.

## Schema changes

`20261206060533_hardening.sql`:

- **New table:** `rate_counts` (`id`, `kind`, `user_id`, `address_hash`, `counted_at`). It is private: row-level security is on, with a deny-all policy and no grants to anon or authenticated.
- **New functions:**
  - `check_rate`: security definer, executable by no app role;
  - `check_rate_on_insert`: the trigger function;
  - `photo_folder_has_room`: security definer, executable by authenticated;
  - `clear_old_cron_runs`.
- **New triggers:** `events_check_rate`, and the same check on `reports`.
- **Functions changed:**
  - `send_message`, `add_expense`, `register_device` and `report_message` call `check_rate`;
  - `join_group` gains the limit per address;
  - `clear_old_chats` gets its lookback;
  - `queue_birthday_pushes` is rewritten so its index can be used.
- **Policies changed:** the storage insert policies "People add their own photo" and "Owners add their group's photo".
- **Indexes:**
  - `events_ends_at_idx` and `events_cancelled_at_no_end_idx`;
  - `profiles_birth_month_day_idx`;
  - an index on `group_invites (created_by)`;
  - the partial unique index on open member reports.
- **`app_config` keys:**
  - `rate_messages_max_count`, `rate_events_max_count`, `rate_expenses_max_count`, `rate_devices_max_count`, `rate_reports_max_count` and `rate_window_minutes`;
  - `invite_code_address_misses_max_count` and `invite_code_address_misses_window_minutes`;
  - `photo_folder_max_count`, `chat_clear_lookback_days` and `cron_runs_keep_days`.
- **Cron job:** `clear_old_cron_runs`.
- **New tests:** `rate_limits_test.sql` (50), `photo_folder_cap_test.sql` (23), `join_group_address_limit_test.sql` (21) and `hardening_jobs_test.sql` (24).
- **Existing tests changed, with no assertion loosened:**
  - in `blocks_reports_test.sql`, one fixture's second open report now comes after the first is dismissed;
  - `crew_access_test.sql` lists the new security definer functions.

## Decisions made along the way

Caleb approved 1 to 4 on Dec 5, before the build. Each of the rest is for Caleb to keep or change.

1. **The limits** in the table above, and 10 wrong join codes per address an hour, all in `app_config`.
2. **The names** `rate_counts`, `check_rate` and `clear_old_cron_runs`.
3. **The packages:**
   - `flutter_secure_storage` ^11.2.0;
   - `cloudflare_turnstile` ^3.8.0, invisible. It brings in `flutter_inappwebview` 6.1.5.
4. **Apple sign-in and the token. It came out the other way.** On the local stack with CAPTCHA on (Cloudflare's test secret):
   - an email send without a token was refused (`captcha_failed`), and accepted with one;
   - a password sign-in without a token was refused;
   - Apple's `id_token` sign-in and the typed code (`verify`) were not checked.

   So Apple sends nothing. The password sign-ins, the reviewer's and Sign in as, send a token.
5. **One open report covers reports of a person only.** Covering message reports too would refuse a second reported message from the same sender, and that message wouldn't be hidden. Message reports are already one per message, and now rate-limited.
6. **Devices** count only a new token, or one moving from someone else. The app registers on every open, so counting every call would lock people out.
7. **Not counted:**
   - `create_poll`, which runs as its owner;
   - the repeats job, `make_next_repeats`;
   - inserts from the dashboard (the trigger counts only `current_user = 'authenticated'`);
   - retries with the same id;
   - `report_message` on a message already reported.
8. **`join_group` with no address header** skips the count per address, where `invite_preview` fails closed. Only a session straight to the database lacks the headers, and the limit per account still applies.
9. **Address misses share `rate_counts`** as the kind `join_misses`, keeping to one counter table.
10. **`photo_folder_has_room` is executable by authenticated**, because the policies call it. It answers false for any folder that isn't the caller's own or a group they own.
11. **`clear_old_chats`' 7 days are now 7 × 24 hours**, as its own comment already said.
12. **The Turnstile page is at `WEB_BASE`**, not the package's `http://localhost`, so Cloudflare's widget lists `roundsapp.net`. A widget that allowed `localhost` would hand out tokens to any app. A build with no `WEB_BASE` keeps `localhost`.
13. **The token's wait reuses `LoadingTiming.giveUpAfter` (10 s).** At worst the button waits about 10 s for the token before the send.
14. **Chat paging:**
    - a newest page shorter than 100 is the whole chat;
    - if a re-read leaves a gap, only the newest page shows, and older pages load again on scroll;
    - the first read online replaces the offline copy whole;
    - after a failed older page, it tries again once per scroll gesture.
15. **The New line is worked out from the first page.** With more than 100 unread, it sits at the top of that page, not at the first unread message.
16. **Copies with no `clearsAt` are dropped at start-up:** copies from older builds, and a dateless poll's copy. So is a copy that can't be read. The next read online writes it again.
17. **Rows that already rose** are released from keep-alive once their arrival ends, and never rise twice.
18. **The session store:**
    - a carry-over that fails leaves the preferences session and the flag unset, so the next launch tries again;
    - a session that can't be read counts as signed out;
    - a new flag, `session_store_ready`, rather than reusing `launch_seen`.
19. **`allowBackup="false"` on Android**, as the package asks: a restored backup can't be decrypted. It also stops backing up the other preferences, such as the theme choice.
20. **Reporting a person twice** while the first report is open is treated as done (23505), not a failure.
21. **The `clear_old_chats` plan test** now gathers statistics first. It checks that undated events are found through an index, not which index. Asserting `events_cancelled_at_no_end_idx` failed on every fresh database once statistics were gathered, and passed only after autovacuum had run. With real statistics the planner reads `ends_at is null` from the full index, which also holds the nulls.
22. **The calendar feed on the domain is a redirect** (Caleb, Dec 6). `web/_redirects` sends `/ics/*` to the `ics` function at the Supabase project's address with a 302. Pages can't proxy to another domain. Calendar apps follow the redirect, and the link people subscribe to stays on `roundsapp.net`. A Pages Function that fetches the feed itself would keep one address throughout, but it's more code and may need a change to the Pages project's settings. PR 32.

## Names added or changed

- **In `docs/names.json`:**
  - the table `rate_counts`;
  - the server functions `check_rate`, `check_rate_on_insert`, `photo_folder_has_room` and `clear_old_cron_runs`.
- **In the spec's data model:** `rate_counts`, added by Caleb on claude.ai and copied in on Dec 6 (`6662639`).
- **In Dart:**
  - chat: `chatPageSize`, `chat_pages.dart` (`compareChatOrder`, `mergeNewestPage`, `prependOlderPage`), `ChatThreadCopy.clearsAt`, `ChatThreadCopies.dropCleared`, `ChatClearing.momentOf`, `ChatArrival.onArrived`;
  - the session: `SecureSessionStorage`, `SecureValues` and `KeychainSecureValues`;
  - Turnstile: `CaptchaTokens`, `TurnstileCaptchaTokens`, `NoCaptchaTokens`, `captchaTokensFor` and `captchaTokensProvider`;
  - the settings `AppConfig.turnstileSiteKey` and `TURNSTILE_SITE_KEY`.
- **Removed:** `ChatScrollController.keepPlace`, which the reversed list replaced.
- **Error code:** RD047 `too_many_writes`. The next free code is RD048.

## Known bugs and rough edges

- **No token, no sign-in.** A build with no site key, including a dev build's Sign in as list, can't sign in on a stack with CAPTCHA on. Cloudflare's always-pass test site key `1x00000000000000000000AA` keeps a dev build working.
- **The New line** sits at the top of the first page when more than 100 messages are unread (decision 15).
- **Deletes in older pages.** A message deleted inside an older page already loaded stays until the chat is reopened. A delete carries only an id, and the re-read covers the newest page.
- **The Turnstile page's hostname.** The widget's allowed hostnames must include `roundsapp.net`, or every token fails and sends go without one, which Auth refuses once CAPTCHA is on.
- **Android's release manifest has no INTERNET permission of its own.** Plugins add it, and Supabase already works in release, but it's worth confirming once Android is back.
- **The cold-start local-stack test** still has its two older failures, from the gate's `notify` field added in Sprint 6. The session checks inside it pass.
- **The calendar feed through the domain was broken from Sprint 13 until PR 32.** With `WEB_BASE` set, Settings hands out `https://roundsapp.net/ics/<token>.ics`. `web/_redirects` forwarded only `/join/*`, so Pages answered its own 404 and iOS Calendar reported the subscription as failed. Caleb found it on his iPhone on Dec 6. The function was fine at its Supabase address, and all 10 live tokens have the 48-hex shape, so the 404 change didn't cause it. PR 32 adds the redirect (decision 22). On that PR's Pages preview, a `webcal://` link with a live test person's token (Sam) opened iOS Calendar's subscribe sheet in the simulator. Find validated it: the calendar was titled Rounds and previewed Sam's events, the step that had said "validation failed" on Caleb's phone. Caleb's phone works once PR 32 is merged, since `roundsapp.net` serves `main`.
- **`ics` runs on Node here.** Deno isn't installed, so its tests ran under Node with type stripping. CI or a machine with Deno should run `deno test` in `supabase/functions/ics`.

## Done-when checks

From the Sprint 14.5 entry in `docs/plan/sprint-plan.md`. Tests ran on Dec 6. The simulator was an iPhone 17 against the local stack. The phone steps are in `docs/sprints/sprint-14.5-phone-steps.md`.

| Done when | Tests | Simulator / local stack | Real phone / live |
| --- | --- | --- | --- |
| Database tests prove each kind of write is refused past its limit, a sixth photo in one folder is refused, and wrong codes from one address are refused across several accounts | Passed: `rate_limits_test.sql`, `photo_folder_cap_test.sql`, `join_group_address_limit_test.sql` | n/a | n/a |
| A test proves the calendar feed answers 404 to a malformed token without asking the database | Passed: `handler_test.ts` "a malformed token answers 404 without asking the store", 10 of 10, run under Node | n/a | Partly, Dec 6: `ics` version 2 was deployed after PR 30 merged, and live answers 404 to a malformed token. The old code also answered 404 to an unknown token, so the deploy date is the evidence. Through `roundsapp.net` the feed waits for PR 32 |
| A thread of 1,500 messages opens on the newest, scrolling up loads the rest, and none is dropped | Passed: `chat_paging_test.dart` (shared timestamps across every page seam) and `chat_thread_scroll_test.dart` | Not run | Not run |
| After updating from Sprint 14's build, a signed-in person stays signed in, and no session is left in the app's preferences | Passed: `secure_session_storage_test.dart` (the carry-over, reinstall, a normal launch, a failed copy) | Partly: after sign-in, the preferences held only `session_store_ready` and the PKCE verifier, and a cold restart stayed signed in. A reinstall opened signed out. An update over a signed-in Sprint 14 build was not run | Partly, Dec 6, Caleb's iPhone: the Sprint 14.5 build was installed in place over the Sprint 14 build (`devicectl`), and it opened still signed in (Caleb, phone step 1, passed). A reinstall asked to sign in again (phone step 2, passed) |
| With CAPTCHA on, an email sign-in without a token is refused, and the app still signs in | Passed: `email_code_auth_test.dart` and the sign-in screen tests (the token passed through, fresh on each send) | Passed on the local stack with CAPTCHA on (Cloudflare's test secret and site key): a send without a token was refused, and the app's send, then its code, signed in | Partly, Dec 6: Caleb switched CAPTCHA on live (Turnstile), and a send and a password sign-in with no token were both refused with `captcha_failed`. On Caleb's iPhone the Sprint 14.5 build (profile, live settings, the real site key) signed in fine; which sign-in path that was is still to be confirmed. |
| The live Site URL, leaked-password protection and minimum length are set | n/a | n/a | Not confirmed: Caleb's Auth settings. They can't be read from here |
| The access audit, the database tests, the Flutter tests and the build checks are clean | See Checks | | |

## Checks, Dec 6

- **Flutter:** 5,035 passed, 10 skipped (the local-stack tests), 0 failed. `flutter analyze` is clean.
- **Database:** `supabase test db`, 74 files, 3,080 tests, pass. It ran twice straight after `supabase db reset` and once warm, after the plan-test fix (decision 21).
- **Checks:**
  - `check_all.py` is clean (names, references, Dart rules on 1,386 files, release guards, push words), once the `rate_counts` spec row was copied in;
  - `selftest.py` is 85 of 85. It was 81 of 85 before that row: its four failures were the "a clean copy passes" cases, all caused by the missing row.
- **Access audit:** no must-fix, two nits (left out, above). It diffed every re-created function against its last definition, and none lost a check.
- **Design check of chat:** one must-fix, two should-fixes and a note:
  - must-fix: rows that already rose faded in again when the two lists joined;
  - should-fix: an older page that failed was asked for again on every scroll tick;
  - should-fix: rows that arrived stayed built all session;
  - note: a missing comment on a subtle rule.

  All four are fixed (`fa4d2fd`), with a test for the replay and one for the retry. The re-check was clean.

## Dashboard steps (Caleb's)

| Step | State, Dec 6 |
| --- | --- |
| Merge PR 30 | Done, 07:03 UTC |
| Push the migration | Done: `20261206060533_hardening` is on live (`supabase migration list --remote`) |
| Deploy `ics` | Done: version 2 |
| A Turnstile widget for `roundsapp.net`, invisible | Done. The site key is in `.env.live.json` as `TURNSTILE_SITE_KEY`, and builds made with it pass the challenge |
| CAPTCHA on, with the widget's secret | Done, ahead of shipping a build. No friend has a build yet, so nothing broke (Caleb). Live refuses a sign-in with no token |
| Supabase Auth: Site URL `https://roundsapp.net`, a minimum password length of 8, leaked-password protection if the plan has it | Not confirmed |
| Lower the sign-in rate limit | Not confirmed |
| Merge PR 32, the feed redirect | Open |

From now on, every build given to friends needs `TURNSTILE_SITE_KEY`, or it can't sign in.

## Where the next sprint picks up

Sprint 15 · Release.

1. **The rest of Sprint 14.5 on an iPhone** (`docs/sprints/sprint-14.5-phone-steps.md`):
   - confirm the update kept you signed in (step 1);
   - a long chat (3) and an old copy gone (4);
   - email, Apple and reviewer sign-in with CAPTCHA on (6);
   - normal use under the limits (7), including subscribing to the calendar feed once PR 32 is merged.

   Plus Sprint 14's phone steps.
2. **The two launch screens,** No connection and Update required (`MvpSysOffline`, `MvpSysUpdate`). They check, in this order, connection, then version (`app_config`'s oldest supported version), then sign-in.
3. **Store listings and the rest of the hardening pass:**
   - screenshots in light and dark;
   - Apple's privacy answers and Google's Data safety. The session now lives in the Keychain, and Turnstile sends data to Cloudflare;
   - the dependency check;
   - the full access audit.
