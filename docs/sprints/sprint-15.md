# Sprint 15 · Release

Dates: Dec 6, 2026 to when App Review approves the build. Status: in progress. Built on `sprint-15/release`, cut from `origin/main` at `a6131da` (PR 32 already merged), not yet pushed or opened as a pull request. Caleb marks it done after the phone steps in `docs/sprints/sprint-15-phone-steps.md` and the store submission.

Caleb approved the scope on Dec 6, with two decisions the plan didn't cover:
- Done-when line 3 needs Home's plans kept on the phone, so this sprint builds that.
- Update required gets the App Store ID from a build-time setting, `APP_STORE_ID`.

## What was built

**No connection** (`MvpSysOffline`, dark `DarkSysOffline`) and **Update required** (`MvpSysUpdate`, dark `DarkSysUpdate`), in `lib/features/system/`. Both use one frame, `SystemScreenFrame`: the brand top bar and the error state's layout, the same as "You've been signed out".
- **No connection:** the error picture, "No connection", the board's line, and a fill Try again with the refresh icon. Try again asks the phone again and stays, its button loading, until the answer is in.
- **Update required:** the logo mark, "Rounds needs an update", "… Nothing was lost.", and a plum "Update Rounds" button.
  - It can't be closed: `PopScope(canPop: false)` and no back button.
  - The button opens `https://apps.apple.com/app/id<APP_STORE_ID>` on iPhone, or Google Play's page for `com.calebbyers.rounds` (`lib/core/links/store_links.dart`).
  - A page that won't open shows a problem toast with Retry.
- `ErrorState.action` takes an optional `picture`.

**The launch gate.** At launch the app checks the connection, then the version, then sign-in.
- **The check:** `launchCheckProvider` (`lib/core/launch/launch_check_notifier.dart`) decides a `LaunchCheck` once per start: `checking`, `noConnection`, `updateRequired` or `clear`.
  - **Offline at start:** `clear` if Home's plans are saved for the person signed in, otherwise `noConnection`.
  - **Online:** `checking`, then `updateRequired` if the installed version (`package_info_plus`) is below the server's minimum, otherwise `clear`.
- **The minimum:** `app_config`'s `min_app_version_ios` or `min_app_version_android`, read through `MinimumVersionRepository`.
- **The router:** `launchRedirect` runs before `authRedirect`. `RouteGate` carries `launch`. The routes are `/no-connection` and `/update-required`.
- **The launch cover** keeps spinning on a signed-in start until the check is known. The existing cap still wins.
- **`main.dart`** reads the connection before the first frame and plugs in the real version readers. Tests run with the gate off (`launchCheckOnProvider`).

**Home's saved plans** (`lib/features/home/saved/`).
- **What's saved:** Home's last load (the group, whether it has events, the upcoming events with polls, and the money overview), kept per person in shared preferences under `home_plans:<id>`, as JSON version 1. A broken or old copy reads as none.
- **When it's written:** each time Home's three reads land, never twice in a row for the same plans.
- **Offline:** when Home's reads fail or are still loading, Home shows the saved plans under the offline banner (`HomeOfflineBanner`, after `MvpHomeOffline`): "You're offline · Saved at 4:12 PM". Back online, the reads load again and the banner says "Back online" for 2 seconds. The saved plans stay until the fresh ones land.
- **The setup gate:** when its look-up fails, it lets the person in on the saved plans' group. It looks again on the first "online" it hears, and a look-up that lands always wins.
- **When the copy is dropped:**
  - at sign-out and Delete account, through `SignOutFlow`;
  - when the person leaves or is removed from the group;
  - when a look-up names another group.
- **The store:** until `main.dart` plugs in the phone's storage, the store keeps nothing (`NoSavedPlansStore`).

**The release drafts** (`docs/release/`):
- `store-listing.md`: words, categories, screenshot plan;
- `privacy-answers.md`: Apple's App Privacy, Google's Data safety, and gaps in the terms page;
- `reports.md`: who reads reports and how fast, for Caleb to decide;
- `app-store-submission.md`: every step from the app record to release.

**Local demo plans for the screenshots:** `scripts/store_screenshots/demo_plans.sql`, for the local stack only. It refuses to run without the seven seed accounts.

## What was left out, and why

- **The store screenshots** aren't taken yet. The simulator access prompt went unanswered. The build and the demo plans are ready.
- **Android, Google Play's listing, Data safety and the production application:** Android is on hold (Caleb, Dec 4). The Data safety answers are drafted.
- **Every motion on a mid-range Android phone:** Android is on hold.
- **Leaked-password protection** is a dashboard setting, so it's Caleb's.
- **The App Review submission and the Google application** are Caleb's, using the steps in `docs/release/app-store-submission.md`.
- **Deleting the seven test accounts on live** is Caleb's, before friends use the live build.
- **Not in the entry, so not built:** the 8-character invite code, Home's half of Motion 2, Welcome's buttons rising one by one, and a "not the same as last year" Secret Santa rule (Caleb asked on Dec 6 how the draw works).

## Schema changes

None. `app_config` already holds `min_app_version_ios` and `min_app_version_android` at `"1.0.0"` (`20261127190032_create_app_config.sql`).

## Decisions made along the way

Each is Caleb's to keep or change.

1. Any failure of the version check (an error, a timeout, an unreadable value) counts as clear, so a server that can't be reached never locks anyone out. (Caleb, Dec 6)
2. `APP_STORE_ID` is a build-time setting. (Caleb, Dec 6)
3. Home's plans are saved this sprint. (Caleb, Dec 6)
4. Update required's mark is 64 pt (`avatarLg`), not the board's 96, following Sprint 0's picture-size decision.
5. A store page that won't open, or an iPhone build with no `APP_STORE_ID`, shows a problem toast with Retry. One new string, `updateRequiredOpenFailed`.
6. No connection stays on screen during Try again, its button loading. It doesn't drop back to a checking state.
7. The release guards don't check `APP_STORE_ID`. They only cover the stand-in sign-in, so it's on the submission checklist instead.
8. The offline banner also shows over Home's live plans while offline, not only the saved ones. The OfflineBanner README says it shows on every tab while offline.
9. "Back online" lasts 2 seconds, from the README. No token held that, so it is `OfflineBannerTiming.backOnlineFor` in `timing.dart`.
10. Back online, the saved plans stay until the fresh reads land, so Home never drops to the skeleton in between.
11. **No 2-second wait before the offline banner shows.** The README asks for one. Chat, Money, the expense form and Member all show theirs at once, after Sprint 9 left it out. Home matches them rather than becoming the only screen with a wait. The review called this a must-fix; it was downgraded for that reason.
12. The board's banner has `space-2` vertical padding, and the shared `OfflineBanner` (and its README) has `space-3`. The shared component is unchanged. The board and the README disagree.
13. On one line, the banner's saved time drops under "You're offline" once the two won't fit side by side (`TextAndEnd`, as chat's line does). Before, the time squeezed the title into breaking inside a word at the largest text on the smallest phone. This changes the shared `OfflineBanner` for every tab root.
14. Leaving a group, or a look-up naming another group, drops the saved plans. Found in review: without this, a group someone had left could open again offline.
15. The two direct packages a patch or minor version behind, `go_router` 18.1.5 and `material_ui` 1.12.0, weren't upgraded. No advisory is filed against them or anything else.
16. The demo plans put their costs on a past "Game night", because costs can't sit on a poll.

Added on Dec 6, after the release review (Caleb: "Yes, build them"):

17. **Delete account revokes Apple's token** (App Review 5.1.1(v)). The new edge function `apple-revoke` exchanges a fresh authorization code from Apple's own sheet for the token, then revokes it. It's `verify_jwt` on, and logs only the outcome. In the app, `AppleRevoke` runs first in `DeleteAccountFlow`:
    - closing Apple's sheet stops the deletion with nothing removed, and the confirm sheet stays open (a new optional `stayOpen` on `showAppConfirmSheet`);
    - revoked, not an Apple account, or any failure all go on, so a failure never traps someone in an account they want gone. An error from Apple's sheet other than a cancel counts as a failure;
    - any failure inside the function after the key is read answers 502;
    - it does nothing until Caleb makes a Sign in with Apple key and sets four secrets (`supabase/functions/apple-revoke/README.md`). Until then every Apple deletion goes on unrevoked.
18. **Welcome's terms line** (`MvpWelcome`: "By continuing you agree to the Terms and Privacy Policy."), now that `roundsapp.net/terms` exists. This closes Sprint 4's decision 4.
    - It shows only when `WEB_BASE` is set.
    - The link is `on-plum`, underlined, because the board's `text` colour would vanish on plum.
    - It arrives with Motion 1's buttons.
    - The invite sheet now uses the same shared `TermsLine`.
19. **Retrying a deletion after a failed photo delete** shows Apple's sheet a second time, since the token is already revoked by then. It's harmless; the review noted it as a should-fix and it was left.
20. **The help address is `help@roundsapp.net`** (Caleb, Dec 6), a Google Workspace inbox. It's in `AppConfig.helpEmail`, so Settings shows Help and contact, and on both web pages. The terms page's date and its wording changes still wait on Caleb.
21. **The iPhone app icon** was still Flutter's default. It's now drawn from the Logos README's geometry: a plum square, a white and a coral circle, a plum lens, and the mark at five sevenths of the width, with no transparency. Every size in the asset catalog is drawn the same way. The design files' `rounds-app-icon.svg` isn't in the repo; only the README is. Android's icons are still the default, held with Android.

## Names added or changed

No table or server function. New Dart names:
- `LaunchCheck`, `launchCheckProvider`, `launchRedirect`, `AppRoutes.noConnection`, `AppRoutes.updateRequired`;
- `NoConnectionScreen`, `UpdateRequiredScreen`, `SystemScreenFrame`;
- `AppVersion`, `InstalledVersion`, `MinimumVersionRepository`;
- `SavedPlans`, `SavedPlansStore`, `savedPlansStoreProvider`, `HomeOfflineBanner`;
- `AppConfig.appStoreId`.

## Known bugs and rough edges

- **The system screens are narrower than the boards.** `ErrorState` pads its own content, and the frame adds `space-2`, so the text column is narrower than the boards draw. The 30-character cap makes it show only on the smallest phone at the largest text. "You've been signed out" has the same layout. Not checked at 320 wide yet.
- **The minimum version is read once per start.** A build kept open across a raised minimum carries on until it's next opened.
- **`apple-revoke` has run only under Node**, not Deno, and never against Apple or a real Auth endpoint. It needs a real Apple account deleted once on TestFlight, with the secrets set.
- **The terms page needs providers added.** It leaves out Resend, Cloudflare Turnstile and Sign in with Apple, and still has `HELP_EMAIL` and `DATE` placeholders (`docs/release/privacy-answers.md`).
- **iPhone only** (Caleb, Dec 6): `TARGETED_DEVICE_FAMILY` is now `1` in all three build configurations, so no iPad screenshots or iPad review. iPad owners can still install the app, which runs phone-sized. An iPad layout would need boards first. **Portrait only** too (Caleb, Dec 6): `UISupportedInterfaceOrientations` holds just portrait, since every board is drawn upright; the unused iPad orientations are gone. Android, when it's back, needs the same in its manifest.
- **The access audit's nit stands:** `service_role` keeps full table rights on `rate_counts`. It's cosmetic.

## Done-when checks

From the Sprint 15 entry in `docs/plan/sprint-plan.md`. Tests ran on Dec 6. The phone steps are in `docs/sprints/sprint-15-phone-steps.md`.

| Done when | Tests | Simulator / local stack | Real phone / store |
| --- | --- | --- | --- |
| Someone who has never had a test build can find Rounds on the App Store and on Google Play and install it | n/a | n/a | Not run: waits for App Review. Google Play waits for Android |
| A build older than the server's oldest supported version shows Update required and can't be closed | Passed: `sprint15_done_when_test.dart` (signed in and out; a system back leaves it; Update asks for the store link), the notifier's and `launchRedirect`'s tests, and the screen's tests | Not run | Not run (phone step 2) |
| A first open with no connection shows No connection. With plans saved, Home opens with the offline banner | Passed: `sprint15_done_when_test.dart` (No connection, Try again offline stays, online goes on to Welcome; offline with saved plans opens Home with "You're offline" and the saved event), `home_offline_test.dart`, `setup_gate_test.dart` | Not run | Not run (phone steps 3 to 5) |
| A stranger can make an account, start a group and delete the account, with no help from you | Passed: `sprint15_done_when_test.dart` (email code, profile, a group of their own, Delete account, Welcome), with the server side in `sole_owner_delete_account` tests | Not run | Not run (phone step 6) |

## Checks, Dec 6

- **Flutter:** 5,121 passed, 25 skipped (the local-stack tests), 0 failed, at `df978c0`. The Done-when file added afterwards passes, along with the rest of `test/done_when` (38). `flutter analyze` is clean.

  The first full run failed 85 tests, from two causes, both fixed in `df978c0`:
  - the saved-plans store read the real preferences by default, leaving a 10-second timer pending in tests;
  - the banner broke inside a word at the largest text.
- **Database:** `supabase test db`, 74 files, 3,080 tests, pass. That was the access audit's run. Nothing in the database changed after it.
- **Checks:** `check_all.py` is clean (1,429 Dart files). `selftest.py` is 85 of 85.
- **Dependencies:** none of the 194 locked pub packages has an advisory in OSV. The edge functions import nothing at run time beyond Deno's standard library in their tests.
- **Access audit:** full pre-release scope, with no must-fix. Every table has row-level security and policies. All 84 definer functions set `search_path`. `anon` reads only `app_config` and runs only `invite_preview`. The storage buckets are private. Neither the app nor the repo holds a key that bypasses row-level security. The edge functions weren't called over HTTP, and live's secrets weren't checked.
- **Design checks:**
  - **No connection and Update required:** no must-fix. Should-fixes: the narrower column (a known rough edge, above) and a comment, fixed.
  - **Home offline:** two must-fixes. The group leak is fixed, with tests. The 2-second wait was downgraded (decision 11). Should-fixes: the banner gap doubled above the title (fixed), the README and the board disagreeing on padding (decision 12), and an over-long comment (fixed).

## Where the next sprint picks up

1. **Caleb:** grant simulator access so the screenshots can be taken. Fill in the help address and date on the web pages. Then follow `docs/release/app-store-submission.md` to App Review.
2. **The phone steps** in `docs/sprints/sprint-15-phone-steps.md`, plus the earlier sprints' still waiting.
3. **After approval:** deleting the test accounts on live, the join page's `APP_STORE_URL`, and Android when it's back.
