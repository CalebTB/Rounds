# Rounds repo starter

The Claude Code setup, the plans and the design hand-off for Rounds. Drop the contents of this folder into the root of a new, private repo and make it the first commit. There is no app code yet: `/bootstrap` creates it.

## First commit

1. Create the repo as private.
2. Copy everything here into its root, including the hidden `.claude`, `.github` and `.gitignore`.
3. Check that `python3 --version` works. The hooks and checks need Python 3 and nothing else.
4. Run `python3 scripts/selftest.py`, then `python3 scripts/check_all.py`. Both should pass.
5. Commit and push.
6. Open Claude Code in the repo and run `/pickup`, then `/bootstrap`.

## What is here

| Path | What it is |
| --- | --- |
| `CLAUDE.md` | What Claude Code reads at the start of every chat: the rules, the layout, the commands |
| `.claude/settings.json` | What Claude Code may run, what it may never touch, and the four hooks |
| `.claude/agents/` | Five subagents: schema, Flutter, tests, access audit, review |
| `.claude/skills/` | Eleven commands, from `/pickup` to `/handoff` |
| `.claude/rules/` | Rules that load only when Claude works on matching files |
| `.claude/hooks/` | The scripts the hooks run |
| `docs/` | The hand-off, the plans, the spec, the sprint notes and the list of names |
| `design/` | Tokens, the design system, 119 light screens, their dark twins and 21 motion boards |
| `scripts/` | The checks and the rename tool |
| `.github/workflows/ci.yml` | Runs the checks on every pull request |

## The four hooks

| When | What it does |
| --- | --- |
| Before an edit | Blocks edits to `design/`, the plan and spec copies, env files and committed migrations |
| Before a command | Blocks a push to `main` or `dev`, a commit on either, a pull request with no base named, a sprint branch's pull request into `main`, and merging a pull request. `main` is the release branch, so work goes through a branch and a pull request into `dev` |
| After an edit | Runs the Dart check on the file just written and sends any problem straight back to be fixed |
| Before a turn ends | Runs the name and reference checks, so a rename can't be left half done |

## Renaming something

Run `/change-name Old New` in Claude Code. It lists every place the old name is used, waits for a yes, changes them together, and adds the old name to the retired list in `docs/names.json`. From then on the old name anywhere in the repo fails the check.

By hand, the same tool is `python3 scripts/rename.py find Old` and `python3 scripts/rename.py apply Old New`.

## Keeping the copies current

`docs/plan/`, `docs/spec/` and `design/` are copies of the docs and the canvas on claude.ai. They are replaced whole when the source changes, never edited here. `docs/SOURCES.md` lists the revision each one came from.
