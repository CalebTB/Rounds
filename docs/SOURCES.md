# Where these docs come from

The planning docs live on claude.ai. The files here are copies, so Claude Code can read them from the repo.

| File | Source doc | Revision | Copied |
| --- | --- | --- | --- |
| `docs/plan/sprint-plan.md` | Rounds Sprint Plan | 205 | Dec 8, 2026 |
| `docs/plan/screen-build-notes.md` | Rounds MVP Screen Plan | 162 | Dec 6, 2026 |
| `docs/plan/v2-screen-build-notes.md` | Rounds V2 Screen Plan | 157 | Dec 6, 2026 |
| `docs/spec/v1-feature-spec.md` | Friends App — v1 Feature Spec | 46 | Dec 6, 2026 |
| `design/` | Rounds design system and the design canvas (pages MVP, MVP · Dark, Motion, V2 and V2 · Dark) | canvas version 1796785455-df43 | Dec 8, 2026 |

## When they disagree

1. `docs/plan/sprint-plan.md` decides what is built in which sprint, and what waits. From Sprint 18, a sprint's approved plan (`docs/sprints/sprint-<n>-plan.md`) is newer and wins for that sprint.
2. `docs/plan/screen-build-notes.md` decides how a screen behaves.
3. `design/` decides how a screen looks and moves, until it ships. Once a screen is in a store release (`docs/built-boards.json`, `shipped` set), the app and its goldens in `test/goldens/` decide how it looks, and its board on the canvas becomes a screenshot of the app (`docs/board-shots.md`). Motion boards stay the source for motion.
4. `docs/spec/v1-feature-spec.md` decides the data model and the stack. Its sign-in rows and build order are out of date.

## Keeping them current

- A mirror is replaced whole, never edited. Ask for a fresh copy when a source doc changes.
- `design/` is read-only in this repo. A design change is made on the canvas first, then copied here.
- Decisions made while building go in the sprint's hand-off note first, then back into the source doc.
