# Rounds

Rounds is a private app for one friend group: events and RSVPs, birthdays, reminders, splitting costs, event chat, a bring list and Secret Santa. One Flutter codebase for iPhone and Android, on Supabase.

## Start here

1. Read `docs/HANDOFF.md`. It says which sprint is running and the next three tasks.
2. Read that sprint's approved plan, `docs/sprints/sprint-<n>-plan.md`, and the part you were given. A sprint before Sprint 18 has its entry in `docs/plan/sprint-plan.md` instead.
3. Or run `/pickup`, which does both and checks them against the repo.

## How a sprint runs

From Sprint 18 (Caleb, Dec 9, 2026), planning and building are separate. Sprint 17 was started the old way, with its entry from `docs/plan/sprint-plan.md`, and finishes that way.

1. **Plan.** The coordinator, the Claude in the project chat, writes the sprint's plan from `docs/sprints/PLAN-TEMPLATE.md`: the entry, every open question decided, and the work cut into parts a thread can each build alone.
2. **Approve.** Caleb says yes, and the plan gets its "Approved by Caleb on" line. Nothing is built before it.
3. **Build.** Each part goes to its own thread, which runs `/sprint <n> <part>`: one branch, one part note, one pull request into `dev`. Parts with nothing to wait for run at the same time.
4. **Close.** Once every part is merged, one thread runs `/sprint <n> close`: the checks on everything together, the phone steps, the sprint note and the hand-off.
5. **Done.** Caleb runs the "Done when" list on real phones and marks the sprint done.

A feature can ship in pieces instead of numbered sprints: Chat does, from Dec 12, 2026. A piece runs the same five steps under its name: `/sprint chat-1 B`, its plan `docs/sprints/chat-1-plan.md`, its branches `chat-1/<topic>`. It gets no `sprint-<n>` tag; it ships in the next release once Caleb has checked it on phones.

## Where things live

| Path | What it is |
| --- | --- |
| `docs/HANDOFF.md` | Where the work stands and what is next. Rewritten at the end of every sprint |
| `docs/handoff/` | The rest of the hand-off: open questions, decisions not yet in the plan, and what to carry back to the claude.ai docs |
| `docs/plan/sprint-plan.md` | What each sprint builds, its tables, motions, "Not yet" and "Done when" |
| `docs/plan/screen-build-notes.md` | How each screen behaves, set by set |
| `docs/plan/v2-screen-build-notes.md` | The same for the v2 screens, Sprint 16 on |
| `docs/spec/v1-feature-spec.md` | The data model and the stack |
| `docs/sprints/` | One note per sprint, and from Sprint 18 its approved plan (`sprint-<n>-plan.md`) and a note per part |
| `docs/sprints/PLAN-TEMPLATE.md` | The shape of a sprint's plan, and how to cut it into parts |
| `docs/RELEASES.md` | How sprints, releases, hotfixes, version numbers and tags work |
| `docs/releases/` | One notes file per release |
| `docs/app-store/` | The store listing, screenshots, privacy answers and the steps to App Review |
| `docs/board-shots.md` | How a built, shipped screen's board becomes a screenshot of the app, and its goldens |
| `docs/built-boards.json` | Every board the app has built, with its goldens, and whether it has shipped |
| `docs/names.json` | The one list of names: the app, tabs, tables, server functions, retired names |
| `docs/tour-pick.md` | The onboarding tour's pick: every candidate stop, its marks, in or out and why. Run again at every release prep |
| `docs/SOURCES.md` | Where the copies come from, and which doc wins |
| `design/` | Tokens, the design system, every screen and motion board. Read-only |
| `design/INDEX.md` | Every board, grouped by the sprint that builds it |
| `test/goldens/` | The goldens: each built board's screen as the tests draw it, light and dark |
| `scripts/` | The checks, and the rename tool |

Which doc wins when two disagree: the sprint plan for what is built when (and a sprint's approved plan over it, for that sprint), the build notes for behaviour, `design/` for look and motion, the spec for data and stack. A board that has shipped (`docs/built-boards.json`, `shipped` set) is the exception: for its look the app and its goldens win (`docs/board-shots.md`).

## Build rules

1. **One feature per sprint, with its screens built in the same sprint.** Build only what the sprint's plan lists, and in a part only what that part takes. Its "Not yet" line is out, even when a board shows it.
2. **No hardcoded values.** Every colour, text style, space, radius, size, curve and duration comes from the theme generated from `design/tokens.json`. Words come from the strings file; the app name from the app config.
3. **No fixed widths or heights.** Every screen holds on a small and a large phone and at the largest text size.
4. **Simple and SOLID.** One job per file, files well under the line limit, widgets never call Supabase, anything that will change sits behind an interface.
5. **The phone's own screens** for date, time, photo, camera, files, sharing, permission prompts and the keyboard. The chat's hold menu is Rounds' own, with its reaction row (Caleb, Dec 12, 2026).
6. **Motion from tokens only.** Text never changes size in a motion. Reduce Motion gets the fast crossfade.
7. **Modern, simple, iOS-like.** Follow the board. If a board looks wrong, stop and say so. A screen that has shipped follows its goldens instead, and a pull request that changes them lists each under "Look changes".
8. **Light first.** A screen is built against its light board. The dark sprint walks it against its dark board: Sprint 14 for version 1, Sprint 25 for v2. A feature built in pieces, such as Chat, ships each piece with its light and dark boards together (Caleb, Dec 12, 2026).
9. **Test people for building.** Sign-in is built. Debug builds keep the "Sign in as" list of seven test people, each seeded on the local stack as a different case, from empty to full. A release build can't reach it. Features reach sign-in only through the auth interface.
10. **Access rules from day one.** Every table has row-level security, policies and tests in the migration that creates it.
11. **Ask before removing or renaming.** Unused code goes through `/prune`. A name changes through `/change-name`.
12. **Every sprint ends with a hand-off note,** written by its close. Caleb marks a sprint done, after running its "Done when" list on real phones.
13. **The tour stays current.** The onboarding tour is one list, `lib/features/tour/tour_stops.dart`: at most nine stops, each a list entry, two strings and one `TourAnchor` round a real control. Every plan has a "Tour:" line; a part that moves, renames or removes a wrapped control moves its stop with it; release prep runs the pick again (`docs/tour-pick.md`). Raising the cap of nine is Caleb's call.

The rule files in `.claude/rules/` carry the detail for Dart, Supabase, design files and tests.

## Project layout

- `lib/core/theme/` is generated from `design/tokens.json`. The only place a value is written.
- `lib/core/config/` holds the app config, including the app name.
- `lib/core/auth/` holds the auth interface, the stand-in and, from Sprint 4, the real one.
- `lib/core/widgets/` holds the shared components.
- `lib/features/<feature>/` holds one folder per feature: screens, state, repository, models.
- `lib/l10n/` holds the strings.
- `supabase/migrations/` and `supabase/tests/` hold the database and its access tests.

## Commands

| Command | Use it to |
| --- | --- |
| `/pickup` | Find out where the work stands and what is next |
| `/sprint` | Build one part of an approved sprint plan (`/sprint 18 B`), or close the sprint once every part is merged (`/sprint 18 close`) |
| `/screen` | Build one screen from its board, with its states and motion |
| `/migration` | Add a database change with its access rules and tests |
| `/rls-audit` | Audit who can read and write what, as each test person |
| `/design-check` | Fresh-eyes check of a built screen against its board |
| `/ship-check` | Checklist before a build goes to friends |
| `/change-name` | Rename something everywhere it is referenced |
| `/prune` | Find unused code and remove what Caleb confirms |
| `/handoff` | Write the sprint note and rewrite the hand-off |
| `/board-shots` | Once screens ship, take their screenshots on the Mac and swap their boards on the feature canvases |

## Subagents

| Subagent | Job |
| --- | --- |
| `schema-architect` | Migrations, row-level security and server functions |
| `flutter-builder` | Screens, shared components and motion |
| `test-writer` | Tests from each sprint's "Done when" list |
| `rls-auditor` | Read-only audit of the access rules |
| `reviewer` | Read-only check of work against its board, notes and rules |

## Names

- `docs/names.json` is the one list of names. A new table or server function is added there in the same change that creates it.
- To rename anything, run `/change-name`. It finds every reference, waits for a yes, changes them together and retires the old name.
- A retired name anywhere in the repo fails `scripts/check_names.py`. A reference to a file, command, subagent or table that doesn't exist fails `scripts/check_refs.py`.
- The app name is written in one place in the code, the app config. Everything else reads it.

## Checks

- `python3 scripts/check_all.py` runs the name, reference and Dart checks, checks every built board has its goldens and shot, and runs the tour check (`scripts/check_tour.py`): every stop's anchor wrapped once in `lib/`, its tab real, its words in the strings file and inside 30 and 90 characters, and no more than nine stops. CI runs it on every pull request.
- `test/board_shots/board_shots_test.dart` compares every built screen with its goldens, on Linux. `flutter test --update-goldens test/board_shots/board_shots_test.dart` makes them again, on purpose only.
- A hook runs the Dart check on every Dart file as it is written, and the name and reference checks before a turn ends.
- A hook (`.claude/hooks/pre_bash.py`) blocks a push to `main` or `dev`, a commit on either, a pull request with no base named, a pull request into `main` from a sprint branch, merging a pull request, and making or pushing a tag, before the command runs. Another (`.claude/hooks/pre_edit.py`) blocks edits to `design/`, `docs/plan/`, `docs/spec/`, env files, committed migrations and a committed sprint plan.
- `python3 scripts/selftest.py` proves each check fails when its rule is broken.

## Never

- Edit anything under `design/`, `docs/plan/` or `docs/spec/`.
- Push to `main` or `dev`, commit on either, or merge a pull request. `main` is the release branch: every merge into it is a new build for users. Work goes on its own branch (`sprint-<n>/<topic>`, or `chat-1/<topic>` for a piece), cut from `dev`, is pushed there, and reaches `dev` through a pull request that Caleb merges. Open it with the base named: `--base dev`.
- Open a pull request into `main` unless Caleb asks for one. A release is a pull request from `dev` into `main`. A fix for the live app goes on `hotfix/<topic>`, cut from `main`, and is merged into `main` and then into `dev`. A hook blocks the rest.
- Edit a committed migration, or deploy to or reset the live Supabase project. A committed migration goes to staging (`staging-dev`) when it merges into `dev`, and to live only with a release merged into `main` (`docs/RELEASES.md`). Never `supabase db push` to either.
- Put a secret, or a key that bypasses row-level security, in the app or the repo.
- Weaken a test or a check to make it pass.
- Mark a sprint done.
- Create, move, delete or push a tag. `sprint-<n>` and `v<X.Y.Z>` tags are made only by the GitHub workflows in `docs/RELEASES.md`.
