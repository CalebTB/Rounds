---
description: Find unused code, files, routes, strings and theme values, and remove only what Caleb confirms.
disable-model-invocation: true
---

Find what is no longer used. Remove nothing until Caleb says which.

1. Look for: Dart files nothing imports, public names nothing references, routes nothing navigates to, strings nothing reads, theme values nothing uses, packages nothing imports, and scripts or skills nothing runs.
2. For each, give the evidence (how you know it is unused) and the risk (generated code, reflection, platform entry points, things a later sprint in `docs/plan/sprint-plan.md` or an approved plan in `docs/sprints/` will need).
3. Never list anything under `design/`, `docs/plan/` or `docs/spec/`.
4. Show the list and wait. Remove only the items Caleb names.
5. Run `python3 scripts/check_all.py`, `flutter analyze` and `flutter test`.
6. Note what was removed in the sprint note, or the part note when it runs inside a part.
