---
description: Checklist before a release goes to friends, run on `dev` before the release pull request. Reports what is ready and what is not.
disable-model-invocation: true
---

Check whether the app is ready to send to friends. Change nothing; report.

1. `python3 scripts/check_all.py`, `flutter analyze`, `flutter test` and the database tests: all clean.
2. `/rls-audit` passes with nothing left "not tested" for Secret Santa.
3. The "Sign in as" list is not in the release build, and the live project has no test people.
4. No secret is in the repo: search for keys, tokens and service-account files, and confirm env files are ignored by git.
5. The app holds no key that bypasses row-level security.
6. `python3 scripts/release.py check` says the release is ready: a new version and a higher build, its notes in `docs/releases/` with at least one card under "Preview cards", and the app's What's new cards for that version (`whatsNewVersion` in `lib/features/whats_new/release_cards.dart`, `docs/RELEASES.md`). Open What's new from Settings on the build and check its cards match the notes. The bundle id in `docs/names.json` matches the project.
7. Each sprint the release carries: which "Done when" lines are checked on a real phone, and which are not.
8. Known bugs from those sprints' notes, and whether any should stop the build.

End with a clear ready or not ready, and the list of what stands in the way.
