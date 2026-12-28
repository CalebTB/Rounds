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
- `design/` is read-only in this repo. A design change is made on the feature's design canvas first, then copied here.
- Decisions made while building go in the sprint's hand-off note first, then back into the source doc.

## The design canvases

Since Dec 12, 2026 the boards live on one design canvas per feature, not on the one Screen Board, which is now a page that links to these. Each canvas has the pages In the app (shipped in a store release, light with its dark twin below), Planned and Motion. A board keeps its file name, the same as in `design/`. A motion used by several features is a copy on each canvas.

| Canvas | Link |
| --- | --- |
| Rounds · Getting in | https://claude.ai/artifact/HXRfWG8PePYij1Z6Asa3rt |
| Rounds · Home and groups | https://claude.ai/artifact/Y7LuzK7dv1TBCAqP8DL3YG |
| Rounds · Events and RSVP | https://claude.ai/artifact/W7Fe6U77vGeaH5gf1M9W8F |
| Rounds · One-offs and guests | https://claude.ai/artifact/4wtpAbTuik5iSmzL2VJzjd |
| Rounds · Find a date | https://claude.ai/artifact/2jBKhR5gGFsGfaB8qzsPrt |
| Rounds · Chat | https://claude.ai/artifact/WCP23Azerp2ccZUAenej62 |
| Rounds · Search | https://claude.ai/artifact/L1SnMn24ZVBngcdzsYrD24 |
| Rounds · What's new | https://claude.ai/artifact/9K6fDEjbjkzf516w3Y3uTo |
| Rounds · Onboarding tour | https://claude.ai/artifact/73Mx9xjc4Z91Rv3YLevDau |
| Rounds · Crew | https://claude.ai/artifact/87qzEuUrYER6BrVsyJZBq2 |
| Rounds · Money | https://claude.ai/artifact/Qf1u4T4fuGuuMqJsUMpqvW |
| Rounds · You and notifications | https://claude.ai/artifact/KgyZBJ18b7ExWoY4L24kwZ |
| Rounds · Bring list | https://claude.ai/artifact/8HEAV4pYbSkV7M1bMbzBR4 |
| Rounds · Secret Santa | https://claude.ai/artifact/9FS88E4WQ5XEUhVj7QwPB2 |
| Rounds · Birthdays | https://claude.ai/artifact/9Sd4DzpPUN3GwMS2qmAPG3 |
| Rounds · Rounds+ | https://claude.ai/artifact/1jMmM4G8gbhyNBnSXxDF8e |
| Rounds · Traditions and rotation | https://claude.ai/artifact/WDA5yrPLerppD7tCNhEXAc |
| Rounds Themes | https://claude.ai/artifact/JqRWGzoDzrkwPiS1n7qD6Q |
| Rounds · Website | https://claude.ai/artifact/6bFYvHMD5ot8NuPBayezJ8 |
| Rounds · Foundations | https://claude.ai/artifact/QuXnqD3uN5TnD8pxou9GNA |
| Rounds · Early ideas | https://claude.ai/artifact/XJZfHS7MuLn1qWzGiTLtEc |

Links in `docs/plan/` that open the old Screen Board still work, but land on that page: find the board by its file name on its feature's canvas.
