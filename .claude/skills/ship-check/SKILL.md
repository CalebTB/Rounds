---
description: Checklist before a build goes to friends. Reports what is ready and what is not.
disable-model-invocation: true
---

Check whether the app is ready to send to friends. Change nothing; report.

1. `python3 scripts/check_all.py`, `flutter analyze`, `flutter test` and the database tests: all clean.
2. `/rls-audit` passes with nothing left "not tested" for Secret Santa.
3. The "Sign in as" list is not in the release build, and the live project has no test people.
4. No secret is in the repo: search for keys, tokens and service-account files, and confirm env files are ignored by git.
5. The app holds no key that bypasses row-level security.
6. Version and build number are raised, and the bundle id in `docs/names.json` matches the project.
7. The sprint's "Done when" list: which lines are checked on a real phone, and which are not.
8. Known bugs from the newest sprint note, and whether any should stop the build.

End with a clear ready or not ready, and the list of what stands in the way.
