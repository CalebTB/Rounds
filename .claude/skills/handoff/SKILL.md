---
description: End a sprint or a working session. Writes the sprint note and rewrites docs/HANDOFF.md so a new chat can pick up cold.
disable-model-invocation: true
---

Write the hand-off. Notes, if any: $ARGUMENTS

1. Copy `docs/sprints/TEMPLATE.md` to `docs/sprints/sprint-<n>.md` for this sprint (a piece's is `docs/sprints/<name>.md`, such as `chat-1.md`), or update the file if it exists.
2. Fill every section from what was actually done. A sprint built in parts (`/sprint`) has a note per part, `docs/sprints/sprint-<n>-part-<x>.md` (`chat-1-part-<x>.md` for a piece): fold them in, part by part, keep their decision numbers (A1, B2), and link each part note and pull request. Cover what was built and from which boards, what was left out and why, schema changes by migration name, decisions made along the way, names added or changed, known bugs, and each "Done when" line of the sprint's plan with how it was checked.
3. Mark a "Done when" line passed only if it was run. "Not run" is an answer.
4. Rewrite `docs/HANDOFF.md`: where things stand, the current sprint and the next three tasks. Keep it short; what is done and dated belongs in the sprint notes.
5. Bring the rest of the hand-off up to date, in `docs/handoff/`: the sprint's open questions go at the top of `open-questions.md` and answered ones come out; decisions a later sprint must know go in `decisions.md`; what the claude.ai docs should carry back goes in `for-source-docs.md`, and a line comes out once the copy in `docs/plan/` or `docs/spec/` has it.
6. Tell Caleb which open questions are new, which decisions should go back into the source docs, and anything the coordinator should know before it plans the next sprint.
7. Run `python3 scripts/check_all.py`.

The sprint's status is Caleb's to change, after he has run the "Done when" list on real phones.
