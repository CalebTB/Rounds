# Sprint 17.5 · Part B · The CI Android build

Built Dec 13, 2026 on `sprint-17.5/android-ci`, pull request 88 into `dev`. From `docs/sprints/sprint-17.5-plan.md`, Part B.

The close folds this note into `docs/sprints/sprint-17.5.md`. Keep it short and factual.

## What was built

- Builds line 8: a new `android` job, "Android build", in `.github/workflows/ci.yml`. On every pull request, and every push to `dev` and `main`, it runs `flutter pub get` and `flutter build apk --debug` on a GitHub-hosted `ubuntu-latest` runner, with Java 17 (Temurin) and the Gradle cache from `actions/setup-java`, and the Flutter cache as the test job has it. It is skipped on a docs-only push, like the database and function jobs (`needs.changes.outputs.code`), and stops itself at 15 minutes. The existing jobs are unchanged.
- The approved plan, committed unchanged as `docs/sprints/sprint-17.5-plan.md`. It wasn't in the repo: Part A shipped from `hotfix/android` without it.

No screens or boards.

## What was left out, and why

- Caching the Android NDK. Each run installs NDK 28.2 and CMake 3.22.1 into the runner's SDK, about 4 of the job's 7 minutes on the first run. The job is well inside the plan's 15 minutes without it, and a cache of the NDK would add over a gigabyte to the repo's 10 GB Actions cache, which already holds the 1.6 GB Flutter cache.

## Schema changes

None.

## Decisions made along the way

- B1. The job builds a debug APK with no keys and no env files: nothing about signing or Google Play reaches CI. Default, waiting on Caleb.
- B2. "Android build" isn't made a required check. Branch protection is a GitHub setting only Caleb can change; until he adds it for `dev` and `main`, a red Android build shows on the pull request but doesn't block the merge button. Default, waiting on Caleb.

## Names added or changed

None.

## For the other parts

- The close: the job is there for "all of them on `dev`". Its first run on `dev` after this merges fills the Gradle cache that later pull requests read.
- PR 85 (Chat piece 1) and the Sprint 18 work don't touch `ci.yml`.

## Known bugs and rough edges

- A pull request's first run, before `dev` has a Gradle cache, takes about 7 minutes. Later runs read the cache; the NDK install stays (above).

## Done-when checks

- Line 6, CI builds the debug APK on a pull request and fails when the Android build is broken: **passed.**
  - Pull request 88: "Android build" passed in 6 min 51 s, ending `✓ Built build/app/outputs/flutter-apk/app-debug.apk`.
  - Throwaway draft pull request 89 (into this branch, closed without merging) added a line that isn't Kotlin to `android/app/build.gradle.kts`. "Android build" failed with `Script compilation errors: Line 85` and `BUILD FAILED`.

## Phone steps

None: this part is CI only.

## Checks

- `python3 scripts/check_all.py`: clean.
- On pull request 88, every CI job passed: names, references and Dart rules; analyze and test, all eight parts; migrations and access tests; Edge Function tests; Android build.
- `flutter analyze` and `flutter test` weren't run in the container (no Flutter there); CI ran both on this branch.
