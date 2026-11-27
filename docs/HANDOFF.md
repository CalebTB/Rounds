# Hand-off

The one file a new chat reads first. `/handoff` rewrites it at the end of every sprint.

## Where things stand

- **Built so far:** `/bootstrap` is done. The Flutter project (iOS and Android), the theme generated from `design/tokens.json` (light), the app config, the strings file, `supabase init`, the `app_config` migration with its access tests, and the seed for the seven test people.
- **Current sprint:** Sprint 0 · Foundations (see `docs/plan/sprint-plan.md`).
- **Last sprint note:** none yet.

## Next three tasks

1. Run `/sprint 0`: the shared components, the app shell with Home, Events and Crew, and the "Sign in as" list behind the auth interface.
2. Prove each guard check in CI fails when its rule is broken on purpose.
3. Create the seven test people on the live project, so "Sign in as" works against it as well as the local stack. The database tests pass locally and in CI, and Sam signs in to the local stack with the seed password.

## Open questions

- None yet.

## Decisions not yet in the plan

- Flutter is 3.50.1 (Dart 3.14), with Riverpod 3.5, go_router 18 and freezed 4.
- Material and Cupertino come from `material_ui` and `cupertino_ui` (flutter.dev), not `package:flutter/material.dart` or `cupertino.dart`, which Flutter 3.47 deprecated. The localization delegates are listed in `lib/app.dart`, and `lib/l10n/generated/` is left out of analysis because gen-l10n still names the old ones.
- The file line limit is 1000, not the 400 the plan suggests (`scripts/guard_config.json`).
- Packages beyond the spec, approved: `flutter_localizations` and `intl` for the strings file, `json_annotation` and `json_serializable` for models.
- The bundle ID is the placeholder `com.example.rounds` until Sprint 4.
- The test people are Sam, Jordan, Alex, Riley, Casey, Morgan and Taylor, `<first name>@example.test`, with fixed ids ending 001 to 007 (`supabase/seed.sql`).
- The app reads `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` from `--dart-define-from-file=.env.json`, which is git-ignored.
- The theme generator is `tool/generate_theme.dart`. A test fails when the generated files are older than `tokens.json`.
- The local stack runs only what the December build uses: the database, auth, the REST API, its gateway and Studio. Turned off in `supabase/config.toml`, and when each comes back:
  - `local_smtp` (local email): Sprint 4, for the emailed sign-in code.
  - `realtime`: live chat and RSVP counts, after December.
  - `storage`: profile and group photos, after December.
  - `edge_runtime`: the first Edge Function (`send-push`, `ics`), after December.
  - `analytics` (logs explorer): only when debugging needs logs.
- Docker Desktop keeps its disk image on the external Coding drive (`/Volumes/Coding/Docker/DockerDesktop`). Plug the drive in before starting Docker.
- The project's new home is `/Volumes/Coding/Code/Rounds`, the folder for all coding projects. `~/Code/Rounds` is the old copy until it's removed.
