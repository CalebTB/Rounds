# Chat piece 1 · Part A · The tools take a named piece

Built Dec 13, 2026 on `claude/project-thread-o400gk`, pull request NN into `dev`. From `docs/sprints/chat-1-plan.md`, Part A.

The close folds this note into `docs/sprints/chat-1.md`.

## What was built

Builds line 16: `/sprint chat-1 A` works like `/sprint 18 A`.

- **`/sprint`** (`.claude/skills/sprint/SKILL.md`) takes a sprint number or a piece's name. Every path and branch now starts with the plan's id: `sprint-<n>` for a sprint, the name for a piece. A piece's plan is `docs/sprints/chat-1-plan.md`, its part notes `chat-1-part-<x>.md`, its note `chat-1.md`, its phone steps `chat-1-phone-steps.md` and its branches `chat-1/<topic>`. Its titles read "Chat piece 1", and it gets no tag.
- **`/pickup`, `/handoff` and `/screen`** name a piece's plan and note beside a sprint's.
- **`.claude/hooks/pre_edit.py`** protects a committed piece plan (`docs/sprints/<feature>-<k>-plan.md`) the way it protects a sprint's. Its message now says "a plan Caleb approved".
- **`scripts/selftest.py`** proves it. The hook allows a piece's plan that git doesn't have yet, blocks it once committed, and still allows a committed part note.
- **`CLAUDE.md`** ("How a sprint runs", and the branch line under "Never"), **`docs/RELEASES.md`**, **`docs/sprints/PLAN-TEMPLATE.md`** and **`PART-TEMPLATE.md`** describe a piece.
- **The approved plan** is committed unchanged as `docs/sprints/chat-1-plan.md`, as this branch's first commit.

## What was left out, and why

- `.github/workflows/sprint-tag.yml` is unchanged. A piece gets no tag (plan, Decided).
- `.claude/hooks/pre_bash.py` is unchanged. It blocks by `main`, `dev` and tags, never by a branch's name, so `chat-1/<topic>` already works. Its hint still reads `sprint-<n>/<topic>`, which is only advice.
- Build rules 5 and 8 in `CLAUDE.md` are Part B's (Builds line 15).

## Schema changes

None.

## Decisions made along the way

- **A1.** Built on `claude/project-thread-o400gk`, the branch this session was told to use, not `chat-1/tools`. Default, waiting on Caleb.
- **A2.** The plan is committed by Part A, the first part to open a pull request, rather than by the schema part. The coordinator asked for this on Dec 13.
- **A3.** The self-test uses a made-up piece (`demo-9`), so it never deletes the real `chat-1-plan.md` from its copy of the repo. Default.

## Names added or changed

None in `docs/names.json`. The new kind of id, `<feature>-<k>`, is described in `/sprint`.

## For the other parts

- Run `/sprint chat-1 B` (and C, D, E, close). The plan is in `dev` once this merges.
- A part's branch is `chat-1/<topic>`, as the plan's table names it. Its part note is `docs/sprints/chat-1-part-<x>.md`, and its pull request is titled "Chat piece 1 · Part <X> · <name>".

## Known bugs and rough edges

None known.

## Done-when checks

- **Line 13: passed.** `/sprint` reads `docs/sprints/<id>-plan.md` for `chat-1`. The hook protects the committed plan, and `python3 scripts/selftest.py` covers it (128 of 128).

## Phone steps

None. Nothing in the app changed.

## Checks

- `python3 scripts/selftest.py`: 128 of 128 passed (125 before, plus 3 new).
- `python3 scripts/check_all.py`: clean.
- `flutter analyze` and `flutter test`: not run, since no Dart file changed.
