---
description: One-time start of Sprint 0. Creates the Flutter project and the Supabase wiring inside this repo.
disable-model-invocation: true
---

Start Sprint 0 · Foundations. Run this once, in a repo that has no `pubspec.yaml` yet. If one exists, stop and say so.

1. Read `docs/HANDOFF.md`, the Sprint 0 entry in `docs/plan/sprint-plan.md`, `design/README.md` and `design/system/README.md`.
2. Check the tools: `flutter --version`, `supabase --version`, `python3 --version`. Report anything missing and stop.
3. Show Caleb the plan below and wait for a yes before creating anything.
4. Create the Flutter project in place for iOS and Android, with the package name from `docs/names.json`. Keep `CLAUDE.md`, `.claude/`, `docs/`, `design/` and `scripts/` untouched.
5. Lay out `lib/` as `CLAUDE.md` describes, and put the app name in the app config, read from one place.
6. Write the theme generator: it reads `design/tokens.json` and writes the theme files. Generate the light theme. Token names stay the same, in camelCase.
7. Run `supabase init`. Add the first migration with `app_config`, and the seed for the seven test people.
8. Run `python3 scripts/check_all.py`, `flutter analyze` and `flutter test`. Fix what fails.
9. Then carry on with `/sprint 0` for the components, the app shell and the "Sign in as" list.

Don't add a package the spec doesn't name without asking.
