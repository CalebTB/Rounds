# Hand-off

The one file a new chat reads first. `/handoff` rewrites it at the end of every sprint.

## Where things stand

- **Built so far:**
  - Bootstrap and Sprint 0 (merged to `main`): the Flutter project, the theme from `design/tokens.json`, the app config, the strings file, Supabase with `app_config` and the seven test people, every Sprint 0 shared component, the auth interface with the "Sign in as" stand-in, and the app shell with Home, Events and Crew.
  - Sprint 1, partway through, on the branch `sprint-1/crew-invites` (pushed, no pull request yet). Built:
    - the database: `profiles`, `groups`, `memberships` and `group_invites`, three server functions, and 289 new access tests;
    - the Flutter groundwork;
    - all five screens: Your profile, Join or start a group, the Crew tab, Invite to group, and Home for a new group;
    - the Android toolchain fix.

    `docs/sprints/sprint-1.md` has the details.
  - The live project (Rounds, `jyjgugcyfsbuqwtfzuqo`) has the `app_config` migration and the seven test people. Sprint 1's migration is **not** on it yet.
- **Current sprint:** Sprint 1 · Crew and invites. Paused on Nov 28, partway through. At the pause:
  - `flutter analyze` and `check_all.py` are clean, and the self-test passes 65 of 65.
  - `flutter test` passes 635, with 7 older shared tests failing because this sprint changed what they expect.
  - The 302 database tests last passed before the pause; Docker was stopped at the pause.
- **Sprint 0:** its pull request is merged. Marking it done is Caleb's, after its "Done when" list runs on real phones.
- **Last sprint note:** `docs/sprints/sprint-1.md` (in progress). The one before is `docs/sprints/sprint-0.md`.

## Next three tasks

All three are from `docs/sprints/sprint-1.md`, "Where work resumes", which has the full list.

1. **Make the checks green.**
   - Start Docker, then `supabase start`, `supabase db reset` and `supabase test db`. Expect 302 passing.
   - Bring the 7 outdated Flutter tests up to date with Sprint 1's screens and decision 17, without weakening any of them, and fix the `AppRoutes.join` comment.
   - Give the pull-down loader its "Refreshing" label.
2. **Turn Sprint 1's "Done when" list into tests and phone steps** with the `test-writer` subagent.
   - Then run `/design-check` on the five screens.
   - Then run the app on the iPhone simulator against the local stack and compare each screen with its board. That needs a git-ignored `.env.json` with the local stack's URL and key and the local test password.
3. **Bring Caleb what's waiting on him:**
   - the "Waiting on Caleb" list in the sprint note;
   - whether to push the Sprint 1 migration to the live project (`supabase db push --remote`, after `--dry-run`).

   Then `/handoff` and the pull request.

## Open questions

Sprint 1's own open questions are its "Waiting on Caleb" list, ten items: Home's disabled Start colour, the haptic, the letter tile's "The", the date locale, Motion 13's flash, the Invite spacing, the number pad's missing return key, Motion 15's fix half, two unused fields, and 3.1x text.

Carried from Sprint 0:

- **The 300 ms wait before a skeleton shows** (`LoadingTiming.quietFor`) isn't a token. Sprint 1 named two more timings the same way:
  - `CopyTiming.copiedFor`: 1600 ms, from the kit board's script;
  - `LoadingTiming.giveUpAfter`: 10 s, from the Loading README.

  Are these covered by the toast-lifetime exception?
- **Picture-size tokens** for the empty-state picture (96) and the error picture (120×80). Until they reach `tokens.json`, both use `avatarLg` (64).
- **Events and Crew pin their large title in the top bar,** as the boards draw it. The TopBar README says it scrolls with the content.
- **Should the phone-size tests run at about 3.1x,** an iPhone's largest text size, as well as 2x?
- **The sheet's grabber is 36×4** (the boards draw 36×5, which isn't a token), and its 44 pt close button makes the header 44 tall where the boards draw 36.
- **`/prune` candidates:**
  - icons no screen uses yet: bell, more, and Money's pair (Sprint 1 used plus and share);
  - the two `.gitkeep` files in `lib/core/`;
  - Sprint 0's placeholder lines `homeEmptyTitle`, `homeEmptyMessage`, `crewEmptyTitle` and `crewEmptyMessage`, unused once the 7 outdated tests are updated.

## Decisions not yet in the plan

Carried from bootstrap:

- **Versions:** Flutter is 3.50.1 (Dart 3.14), with Riverpod 3.5, go_router 18 and freezed 4.
- **The Flutter SDK lives at `/Volumes/Coding/Code/flutter`** (Nov 28). The shell's PATH doesn't name it, so run `/Volumes/Coding/Code/flutter/bin/flutter`, or add it to your PATH.
- **Material and Cupertino** come from `material_ui` and `cupertino_ui` (flutter.dev), not `package:flutter/material.dart` or `cupertino.dart`, which Flutter 3.47 deprecated. The localization delegates are listed in `lib/app.dart`, and `lib/l10n/generated/` is left out of analysis because gen-l10n still names the old ones.
- **The file line limit** is 1000, not the 400 the plan suggests (`scripts/guard_config.json`).
- **Packages beyond the spec, approved:**
  - `flutter_localizations` and `intl` for the strings file;
  - `json_annotation` and `json_serializable` for models;
  - from Sprint 0, `flutter_svg` for the icons;
  - from Sprint 1, `share_plus` for the phone's share sheet.
- **The bundle ID** is the placeholder `com.example.rounds` until Sprint 4.
- **The test people** are Sam, Jordan, Alex, Riley, Casey, Morgan and Taylor, `<first name>@example.test`, with fixed ids ending 001 to 007 (`supabase/seed.sql`).
- **Build-time settings:** the app reads `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` and, for "Sign in as", `TEST_PEOPLE_PASSWORD` from `--dart-define-from-file=.env.json`, which is git-ignored. Only `.env.live.json` exists today; the local stack's `.env.json` has to be made again.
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

From Sprint 1 so far: decisions 1 to 18 in `docs/sprints/sprint-1.md`, plus the choices made within the rules. The ones a later sprint must know:

- **Nobody can read `profiles.birth_year`,** its owner included. Name your columns, because `select *` on `profiles` is refused. Sprint 11's edit form needs its own way to show the owner their year.
- **Every SECURITY DEFINER function sets `search_path = pg_catalog, pg_temp`.** An empty search path still lets a caller's temporary types run as the owner (`supabase/tests/definer_search_path_test.sql`).
- **Server errors are told apart by SQLSTATE,** never by message text: RD001 to RD006, listed at the top of `20261128163602_create_crew_and_invites.sql`. A new function picks the next free RD code.
- **Limits the app shows live in `app_config`,** read through `LimitsRepository`.
- **Sprint 4 must add a limit on wrong invite-code guesses** before friends get the build (decision 13). It must also remove the test people's groups before removing the test people, because an owner can't be deleted yet.
- **Android** uses Gradle 9.5.0, the Android plugin 9.3.1 and Kotlin 2.4.20, Flutter 3.50's template versions (decision 14).

## For the source docs on claude.ai

Decisions to carry back, so the docs and the repo agree:

- **Design system:**
  - The icon approach: board SVGs, drawn with `flutter_svg`.
  - The toast-lifetime exception, and whether it covers Copy's reset time and the 10-second give-up.
  - Picture-size tokens for the empty and error states.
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
- **Motion 11's text field** scales the label. The build crossfades it instead.
- **Sprint plan, Sprint 1:**
  - Invite to group is a pushed screen, not a sheet.
  - Codes are 6 characters.
  - Two step dots in December.
  - Join's field label is "Invite code" until the invite link comes.
- **Screen build notes, set 1:** Join has no back arrow on a cold start (decision 17).
