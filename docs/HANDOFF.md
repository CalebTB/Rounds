# Hand-off

The one file a new chat reads first. `/handoff` rewrites it at the end of every sprint.

## Where things stand

- **Built so far:**
  - Bootstrap: the Flutter project, the theme from `design/tokens.json`, the app config, the strings file, Supabase with the `app_config` migration, and the seven test people.
  - Sprint 0's foundations:
    - every shared component in `lib/core/widgets/`, with their motions;
    - the auth interface and the "Sign in as" stand-in in `lib/core/auth/`;
    - the app shell with Home, Events and Crew in `lib/core/navigation/`;
    - an empty root for each tab in `lib/features/`.
  - Every check passes: guards, analyze, 164 Flutter tests, 13 database tests and the self-test.
  - The live project (Rounds, `jyjgugcyfsbuqwtfzuqo`) has the `app_config` migration and the seven test people. "Sign in as" works against it: Sam signed in on the simulator on Nov 27.
- **Current sprint:** Sprint 0 · Foundations. Built, and waiting on Caleb's run of the "Done when" list on real phones (see `docs/plan/sprint-plan.md`).
- **Last sprint note:** `docs/sprints/sprint-0.md`.

## Next three tasks

1. Run Sprint 0's "Done when" steps on a real iPhone and a real Android phone (`docs/sprints/sprint-0.md`, "Steps on real phones"), against the live project with `--dart-define-from-file=.env.live.json`. Watch CI on [CalebTB/Rounds#2](https://github.com/CalebTB/Rounds/pull/2), and mark Sprint 0 done.
2. Turn off sign-ups on the live project (Authentication → Sign In / Providers). Nothing needs them until Sprint 4.
3. Run `/sprint 1`: Crew and invites. Schema first: `profiles`, `groups`, `memberships` and `group_invites`, with row-level security anchored on `memberships`.

## Open questions

- **The 300 ms wait before a skeleton shows** (`LoadingTiming.quietFor`, from the Loading README) isn't a token. Is it covered by the toast-lifetime exception, or should it become a token?
- **Picture-size tokens** for the empty-state picture (96) and the error picture (120×80): Caleb is adding them on the canvas. Until they reach `tokens.json`, both use `avatarLg` (64).
- **Events and Crew pin their large title in the top bar,** as the boards draw it. The TopBar README says the large title scrolls with the content. Which is meant?
- **Should the phone-size tests run at about 3.1x,** an iPhone's largest text size, as well as 2x?
- **The sheet's grabber is 36×4** (the boards draw 36×5, which isn't a token), and its 44 pt close button makes the header 44 tall where the boards draw 36. Keep both?
- **Six icons aren't used by a screen yet:** bell, plus, share, more, and Money's pair. Sprints 1 and 2 use them. The two `.gitkeep` files in `lib/core/` are no longer needed. Keep them, or `/prune`?

## Decisions not yet in the plan

Carried from bootstrap:

- **Versions:** Flutter is 3.50.1 (Dart 3.14), with Riverpod 3.5, go_router 18 and freezed 4.
- **Material and Cupertino** come from `material_ui` and `cupertino_ui` (flutter.dev), not `package:flutter/material.dart` or `cupertino.dart`, which Flutter 3.47 deprecated. The localization delegates are listed in `lib/app.dart`, and `lib/l10n/generated/` is left out of analysis because gen-l10n still names the old ones.
- **The file line limit** is 1000, not the 400 the plan suggests (`scripts/guard_config.json`).
- **Packages beyond the spec, approved:** `flutter_localizations` and `intl` for the strings file, `json_annotation` and `json_serializable` for models, and from Sprint 0 `flutter_svg` for the icons.
- **The bundle ID** is the placeholder `com.example.rounds` until Sprint 4.
- **The test people** are Sam, Jordan, Alex, Riley, Casey, Morgan and Taylor, `<first name>@example.test`, with fixed ids ending 001 to 007 (`supabase/seed.sql`).
- **Build-time settings:** the app reads `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` and, for "Sign in as", `TEST_PEOPLE_PASSWORD` from `--dart-define-from-file=.env.json`, which is git-ignored.
- **The theme generator** is `tool/generate_theme.dart`. A test fails when the generated files are older than `tokens.json`. Never run `dart format` on `lib/core/theme/generated/`: it changes the files, and that test fails.
- **The local stack** runs only what the December build uses: the database, auth, the REST API, its gateway and Studio. Each one turned off in `supabase/config.toml` comes back when it's needed:
  - `local_smtp` (local email): Sprint 4, for the emailed sign-in code.
  - `realtime`: live chat and RSVP counts, after December.
  - `storage`: profile and group photos, after December.
  - `edge_runtime`: the first Edge Function (`send-push`, `ics`), after December.
  - `analytics` (logs explorer): only when debugging needs logs.
- **Docker Desktop** keeps its disk image on the external Coding drive (`/Volumes/Coding/Docker/DockerDesktop`). Plug the drive in before starting Docker.
- **The project's home** is `/Volumes/Coding/Code/Rounds`. `~/Code/Rounds` is the old copy until it's removed.

New in Sprint 0 (details in `docs/sprints/sprint-0.md`):

- **Icons** are the boards' own SVGs in `assets/icons/`, drawn by `AppIcon`.
- **"Sign in as"** and the empty tabs are built from the design system with no board. Sign out is behind the avatar in every tab's top bar, in development and profile builds only. A release build has no sign-in until Sprint 4.
- **Motions 13 and 15** come with the first screen that shows them; the static looks are built.
- **Sheets:** the scrim only, with no sink behind, and a close button on every sheet. Padding follows the 24 screen boards (`space-6` sides, `space-4` gaps), not the Sheet preview.
- **Toast lifetimes** (3 s and 5 s) are an allowed exception, named once in `lib/core/theme/timing.dart`.
- **Amounts with no token** (hairlines, motion amounts, gestures, component amounts, timings) are named once, with their source, in hand-written files in `lib/core/theme/`.
- **Where a component README and a motion board disagree,** the motion board wins (sheet and toast timing). The text field's label crossfades instead of scaling.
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

## For the source docs on claude.ai

Decisions to carry back, so the docs and the repo agree:

- **Design system:**
  - The icon approach: board SVGs, drawn with `flutter_svg`.
  - The toast-lifetime exception.
  - Picture-size tokens for the empty and error states.
- **Sheet component:**
  - Scrim only.
  - A close button on every sheet; the `MvpSettingsSignOut` board has none.
  - The preview's padding should match the screen boards (`space-6` and `space-4`).
  - The README's motion (ease-settle) should match Motion 10.
- **Toast component:**
  - The README's motion (ease-pop, 300 ms) should match Motion 12.
  - Motion 12's Undo label is coral; the README says `on-plum`.
- **Motion 11's text field** scales the label. The build crossfades it instead.
