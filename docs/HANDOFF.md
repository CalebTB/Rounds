# Hand-off

The one file a new chat reads first. `/handoff` rewrites it at the end of every sprint.

## Where things stand

- **Built so far:**
  - Bootstrap and Sprint 0 (merged to `main`): the Flutter project, the theme from `design/tokens.json`, the app config, the strings file, Supabase with `app_config` and the seven test people, every Sprint 0 shared component, the auth interface with the "Sign in as" stand-in, and the app shell with Home, Events and Crew.
  - Sprint 1, finished in code on Nov 28, on the branch `sprint-1/crew-invites`, with a pull request for Caleb to merge. Built:
    - the database: `profiles`, `groups`, `memberships` and `group_invites`, three server functions, and 289 new access tests;
    - the Flutter groundwork;
    - all five screens: Your profile, Join or start a group, the Crew tab, Invite to group, and Home for a new group;
    - the fixes from the final design check and from three rounds of size sweeps (three phones, three text sizes, Bold Text on and off);
    - the Android toolchain fix.

    `docs/sprints/sprint-1.md` has the details.
  - The live project (Rounds, `jyjgugcyfsbuqwtfzuqo`) has the `app_config` migration, the seven test people and, since Nov 28, Sprint 1's migration (Caleb's yes, after a dry run).
- **Current sprint:** Sprint 1 · Crew and invites, waiting on Caleb: the pull request, then the phone steps. Its last run, Nov 28:
  - `flutter analyze` and `check_all.py` (304 Dart files) are clean, and the self-test passes 65 of 65.
  - `flutter test` passes 962, with 9 skipped, each with its reason.
  - `flutter test --tags local_stack --run-skipped` passes 11.
  - After `supabase db reset`, `supabase test db` passes 302.
  - The iPhone 17 simulator, against the local stack, at the default and the largest text.
- **Sprint 0:** its pull request is merged. Marking it done is Caleb's, after its "Done when" list runs on real phones.
- **Last sprint note:** `docs/sprints/sprint-1.md`. The one before is `docs/sprints/sprint-0.md`.

## Next three tasks

1. **Caleb reviews and merges** Sprint 1's pull request.
2. **Caleb runs the phone steps** in `docs/sprints/sprint-1.md`, "Done-when checks", on the local stack or the live project, and marks Sprint 1 done if they pass. Anything they turn up is fixed on a new `sprint-1/<topic>` branch.
3. **Start Sprint 2** · Events and RSVP with `/sprint 2`. The sprint note's last section lists its first three tasks. Sprint 2 also builds iPhone's date and time wheels (decision 31, Caleb, Nov 28): month, day and year for the event's day, hour, minute and AM/PM for its time, and Your profile's birthday moves onto the date wheel on iPhone. The plan's Sprint 2 entry doesn't list them yet.

## Open questions

Sprint 1's "Waiting on Caleb" list was settled as decisions 19 to 30 in `docs/sprints/sprint-1.md`. Decisions 28 to 30 also settle three of Sprint 0's questions: the 3.1x size tests, the pinned large titles on Events and Crew, and the waits named in `timing.dart`.

From Sprint 1:

- **The EmptyState README and `MvpCrewSolo` disagree** on the just-you empty state's spacing: `space-8` above and below, against no space above and `space-6` below. The build follows the board. Should the README win?
- **Crew's small Invite draws a 16 pt plus on the boards;** the app uses `icon-sm` (18), so it is 2 pt wider. Should the small button's icon be `icon-sm`, or does it need a token of its own?
- **Six Sprint 1 files were folded into shared components** without asking first (none was ever on `main`). The sprint note lists each one and where its job went. Caleb: fine as is?

Carried from Sprint 0:

- **Picture-size tokens** for the empty-state picture (96) and the error picture (120×80). Until they reach `tokens.json`, both use `avatarLg` (64).
- **The sheet's grabber is 36×4** (the boards draw 36×5, which isn't a token), and its 44 pt close button makes the header 44 tall where the boards draw 36.
- **`/prune` candidates:**
  - icons no screen uses yet: bell, more, and Money's pair (Sprint 1 used plus and share);
  - the two `.gitkeep` files in `lib/core/`;
  - Sprint 0's placeholder lines `homeEmptyTitle`, `homeEmptyMessage`, `crewEmptyTitle` and `crewEmptyMessage`, now unused.

## Decisions not yet in the plan

Carried from bootstrap:

- **Versions:** Flutter is 3.50.1 (Dart 3.14), with Riverpod 3.5, go_router 18 and freezed 4.
- **The Flutter SDK lives at `/Volumes/Coding/Code/flutter`** (Nov 28). The shell's PATH doesn't name it, so run `/Volumes/Coding/Code/flutter/bin/flutter`, or add it to your PATH.
- **Material and Cupertino** come from `material_ui` and `cupertino_ui` (flutter.dev), not `package:flutter/material.dart` or `cupertino.dart`, which Flutter 3.47 deprecated. The localization delegates are listed once, as `appLocalizationsDelegates` in `lib/l10n/app_locale.dart`, which `lib/app.dart` and the tests use. `lib/l10n/generated/` is left out of analysis because gen-l10n still names the old ones.
- **The file line limit** is 1000, not the 400 the plan suggests (`scripts/guard_config.json`).
- **Packages beyond the spec, approved:**
  - `flutter_localizations` and `intl` for the strings file;
  - `json_annotation` and `json_serializable` for models;
  - from Sprint 0, `flutter_svg` for the icons;
  - from Sprint 1, `share_plus` for the phone's share sheet.
- **The bundle ID** is the placeholder `com.example.rounds` until Sprint 4.
- **The test people** are Sam, Jordan, Alex, Riley, Casey, Morgan and Taylor, `<first name>@example.test`, with fixed ids ending 001 to 007 (`supabase/seed.sql`).
- **Build-time settings:** the app reads `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` and, for "Sign in as", `TEST_PEOPLE_PASSWORD` from `--dart-define-from-file=.env.json`, which is git-ignored. Only `.env.live.json` exists today; the local stack's `.env.json` has to be made again, or the three values passed as `--dart-define` flags (the local key from `supabase status`, the local password `test-person-local`).
- **The theme generator** is `tool/generate_theme.dart`. A test fails when the generated files are older than `tokens.json`. Never run `dart format` on `lib/core/theme/generated/`: it changes the files, and that test fails.
- **The local stack** runs only what the December build uses: the database, auth, the REST API, its gateway and Studio. Each one turned off in `supabase/config.toml` comes back when it's needed:
  - `local_smtp` (local email): Sprint 4, for the emailed sign-in code.
  - `realtime`: live chat and RSVP counts, after December.
  - `storage`: profile and group photos, after December.
  - `edge_runtime`: the first Edge Function (`send-push`, `ics`), after December.
  - `analytics` (logs explorer): only when debugging needs logs.
- **Docker Desktop** keeps its disk image on the external Coding drive (`/Volumes/Coding/Docker/DockerDesktop`). Plug the drive in before starting Docker.
- **The project's home** is `/Volumes/Coding/Code/Rounds`. `~/Code/Rounds` is the old copy until it's removed.

From Sprint 0 (details in `docs/sprints/sprint-0.md`):

- **Icons** are the boards' own SVGs in `assets/icons/`, drawn by `AppIcon`.
- **"Sign in as"** and the empty tabs are built from the design system with no board. Sign out is behind the avatar in every tab's top bar, in development and profile builds only. A release build has no sign-in until Sprint 4.
- **Motions 13 and 15** come with the first screen that shows them. Sprint 1 built Pull to refresh and Field error.
- **Sheets:** the scrim only, with no sink behind, and a close button on every sheet. Padding follows the 24 screen boards (`space-6` sides, `space-4` gaps), not the Sheet preview.
- **Toast lifetimes** (3 s and 5 s) are an allowed exception, named once in `lib/core/theme/timing.dart`.
- **Amounts with no token** (hairlines, motion amounts, gestures, component amounts, timings) are named once, with their source, in hand-written files in `lib/core/theme/`.
- **Where a component README and a motion board disagree,** the motion board wins (sheet and toast timing, and from Sprint 1 the "Refreshing" label). The text field's label crossfades instead of scaling.
- **The phone-size tests** load Roboto from the Flutter SDK, so text is measured at real widths.
- **Every migration** revokes the default privileges and grants back only what it needs, because new tables and functions get every privilege by default.
- **The live project** is `jyjgugcyfsbuqwtfzuqo` (Canada Central), linked in `supabase/.temp/`.
  - The app runs against it with `.env.live.json` (git-ignored). The local stack keeps `.env.json`.
  - The seven test people there have the seed's ids and emails. Their password is Caleb's, in `.env.live.json`, and is never in the repo: `supabase/seed.sql` keeps `test-person-local` for the local stack only.
  - This Supabase CLI aims at the local stack by default: push to live with `supabase db push --remote`, after a `--dry-run`.
  - `supabase db push` is no longer on the deny list (Caleb, Nov 27). Deploying functions and resetting live still are.
- **Git:** nothing is pushed to `main`. Work is pushed to its own branch (`sprint-<n>/<topic>`) and reaches `main` through a pull request that Caleb merges (Caleb, Nov 28). `CLAUDE.md`'s "Never" list says so, along with the live-project rule above.
  - `.claude/hooks/pre_bash.py` enforces it. Before a command runs, it blocks a push that would update `main`, a commit on `main`, `gh pr create` from `main`, and `gh pr merge`.
  - It reads compound commands, `cd`, `git -C`, `bash -c` and git aliases. `scripts/selftest.py` covers each case.
- **CI** (`.github/workflows/ci.yml`, Caleb, Nov 28): a push that changes only files under `docs/` and Markdown files runs the names and references checks and the Flutter tests that read `docs/` or `design/`, found by searching `test/` for those paths. Analyze, the rest of the suite and the database tests are skipped. Anything else, or a push the runner can't compare with the last one, runs everything. Every push's run finishes; a newer push no longer cancels an older one (Caleb, Nov 29). The Flutter tests run in four parts, one runner each.

From Sprint 1: decisions 1 to 31 in `docs/sprints/sprint-1.md`, plus the choices made within the rules. The ones a later sprint must know:

- **On iPhone every date and time is picked on a wheel** (decision 31): month, day and year in the phone's region order, and hour, minute and AM/PM (or 24-hour, as the phone is set), with ‹ › and Done above. Their text stops growing at the larger sizes, as iPhone's own wheels do. Sprint 2 builds them. Android keeps its own pickers. A birthday's Year column starts with "No year".

- **Nobody can read `profiles.birth_year`,** its owner included. Name your columns, because `select *` on `profiles` is refused. Sprint 11's edit form needs its own way to show the owner their year.
- **Every SECURITY DEFINER function sets `search_path = pg_catalog, pg_temp`.** An empty search path still lets a caller's temporary types run as the owner (`supabase/tests/definer_search_path_test.sql`).
- **Server errors are told apart by SQLSTATE,** never by message text: RD001 to RD006, listed at the top of `20261128163602_create_crew_and_invites.sql`. A new function picks the next free RD code.
- **Limits the app shows live in `app_config`,** read through `LimitsRepository`.
- **Sprint 4 must add a limit on wrong invite-code guesses** before friends get the build (decision 13). It must also remove the test people's groups before removing the test people, because an owner can't be deleted yet, and look at Supabase's leaked-password protection, which is off on live (the security advisor flags it).
- **Android** uses Gradle 9.5.0, the Android plugin 9.3.1 and Kotlin 2.4.20, Flutter 3.50's template versions (decision 14).
- **Dates follow the phone's region** (decision 22). Put a date in the strings file as a `DateTime` placeholder with an intl format, and `lib/l10n/app_locale.dart` formats it in the phone's English region. Tests pump through `appLocalizationsDelegates` too.
- **Every phone-size test runs at 1x, 2x and 3.1x** (`phoneTextScales` in `test/support/app_harness.dart`, decision 28).
- **Shared patterns from Sprint 1's fixes:**
  - `LoadView` for a screen's first load, give-up and pull down;
  - `PinnedActionBody` for a step with a pinned main button;
  - `AppSectionHeading` for a `title-2` section heading, and its skeleton;
  - `SkeletonList(holds:)` to size skeleton rows from a real row, and a skeleton holds the tallest shape that can land;
  - `TextAndEnd` for words with something at their end (a chip, a button, a tile, a circle): the end part goes over or under the words once a word wouldn't fit, so a word breaks only when it is wider than its whole box;
  - every phone-size test ends with `expectNoBrokenWords` (`test/support/reachable.dart`), at 1x, 2x and 3.1x;
  - an `AppButton` that can load gets its `loadingLabel`: only then does it keep room for the loader while it rests. A button that never loads is the boards' width.

## For the source docs on claude.ai

Decisions to carry back, so the docs and the repo agree:

- **Design system:**
  - The icon approach: board SVGs, drawn with `flutter_svg`.
  - Waits that aren't motion are allowed, like the toast lifetimes: the 300 ms before a skeleton, Copy's 1.6 s reset and the 10 s give-up (decision 30).
  - Picture-size tokens for the empty and error states.
  - At the largest text, what doesn't fit gives way rather than break a word: a row's end part goes under its words, a one-word title shrinks to fit (decision 28 and the sprint note's choices within the rules).
- **Sheet component:**
  - Scrim only.
  - A close button on every sheet; the `MvpSettingsSignOut` board has none.
  - The preview's padding should match the screen boards (`space-6` and `space-4`).
  - The README's motion (ease-settle) should match Motion 10.
- **Toast component:**
  - The README's motion (ease-pop, 300 ms) should match Motion 12.
  - Motion 12's Undo label is coral; the README says `on-plum`.
  - Motion 23's toast arrives on Settle (decision 18), so the README should name the two entrances.
- **Loading README:** the pull-down loader is labelled "Refreshing", as the motion boards have it.
- **Button README:** "width does not change while loading" holds for a button that can load. A button that never loads is its label and padding, as the boards draw Invite, Invite more and Start. A working button's loader goes over its label once a word won't fit beside it.
- **EmptyState README:** its spacing against `MvpCrewSolo`'s (the open question above).
- **Motion 11's text field** scales the label. The build crossfades it instead.
- **Sprint plan, Sprint 1:**
  - Invite to group is a pushed screen, not a sheet.
  - Codes are 6 characters.
  - Two step dots in December.
  - Join's field label is "Invite code" until the invite link comes.
- **Screen build notes, set 1:** Join has no back arrow on a cold start (decision 17).
- **Sprint plan, Sprint 2, and the build notes (decision 31):** on iPhone, dates are picked on one month, day and year wheel and times on an hour, minute and AM/PM wheel, for the event's day and time and, from Sprint 2, Your profile's birthday. The wheels' text stops growing at the larger sizes. Decisions 5 and 23, Month from a list and Day and Year typed, now hold on Android only.
