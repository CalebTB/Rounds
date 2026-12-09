---
description: End a sprint or a working session. Writes the sprint note and rewrites docs/HANDOFF.md so a new chat can pick up cold.
disable-model-invocation: true
---

Write the hand-off. Notes, if any: $ARGUMENTS

1. Copy `docs/sprints/TEMPLATE.md` to `docs/sprints/sprint-<n>.md` for this sprint, or update the file if it exists.
2. Fill every section from what was actually done. A sprint built in parts (`/sprint`) has a note per part, `docs/sprints/sprint-<n>-part-<x>.md`: fold them in, part by part, keep their decision numbers (A1, B2), and link each part note and pull request. Cover what was built and from which boards, what was left out and why, schema changes by migration name, decisions made along the way, names added or changed, known bugs, and each "Done when" line of the sprint's plan with how it was checked.
3. Mark a "Done when" line passed only if it was run. "Not run" is an answer.
4. Rewrite `docs/HANDOFF.md`: where things stand, the current sprint, the next three tasks, open questions, and decisions not yet in the plan.
5. List for Caleb any decision that should go back into the source docs on claude.ai, and anything the coordinator should know before it plans the next sprint.
6. Run `python3 scripts/check_all.py`.

The sprint's status is Caleb's to change, after he has run the "Done when" list on real phones.
