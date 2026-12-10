# Rounds

A private app for one friend group: events and RSVPs, birthdays, reminders, splitting costs, event chat, a bring list and Secret Santa. One Flutter codebase for iPhone and Android, on Supabase.

`CLAUDE.md` holds the rules, the layout and how a sprint runs. `docs/HANDOFF.md` says where the work stands.

## Getting started

1. Check that `python3 --version` works. The hooks and checks need Python 3 and nothing else.
2. Run `python3 scripts/selftest.py`, then `python3 scripts/check_all.py`. Both should pass.
3. Open Claude Code in the repo and run `/pickup`.

## What is here

| Path | What it is |
| --- | --- |
| `CLAUDE.md` | What Claude Code reads at the start of every chat: the rules, the layout, the commands |
| `.claude/settings.json` | What Claude Code may run, what it may never touch, and the four hooks |
| `.claude/agents/` | Five subagents: schema, Flutter, tests, access audit, review |
| `.claude/skills/` | Ten commands, from `/pickup` to `/handoff` |
| `.claude/rules/` | Rules that load only when Claude works on matching files |
| `.claude/hooks/` | The scripts the hooks run |
| `lib/`, `test/`, `supabase/` | The app, its tests, and the database with its access tests |
| `docs/` | The hand-off, the plans, the spec, the sprint plans and notes, the releases and the list of names |
| `design/` | Tokens, the design system, every screen board with its dark twin, and the motion boards |
| `scripts/` | The checks, the release check and the rename tool |
| `.github/workflows/` | CI on every pull request, and the workflows that make the sprint and release tags |

## The four hooks

| When | What it does |
| --- | --- |
| Before an edit | Blocks edits to `design/`, the plan and spec copies, env files, committed migrations and a committed sprint plan |
| Before a command | Blocks a push to `main` or `dev`, a commit on either, a pull request with no base named, a sprint branch's pull request into `main`, merging a pull request, and making or pushing a tag. `main` is the release branch, so work goes through a branch and a pull request into `dev` |
| After an edit | Runs the Dart check on the file just written and sends any problem straight back to be fixed |
| Before a turn ends | Runs the name and reference checks, so a rename can't be left half done |

## Renaming something

Run `/change-name Old New` in Claude Code. It lists every place the old name is used, waits for a yes, changes them together, and adds the old name to the retired list in `docs/names.json`. From then on the old name anywhere in the repo fails the check.

By hand, the same tool is `python3 scripts/rename.py find Old` and `python3 scripts/rename.py apply Old New`.

## Keeping the copies current

`docs/plan/`, `docs/spec/` and `design/` are copies of the docs and the canvas on claude.ai. They are replaced whole when the source changes, never edited here. `docs/SOURCES.md` lists the revision each one came from.
