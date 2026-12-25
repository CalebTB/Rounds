# Sprint N · Name · the plan

Approved by Caleb on DATE.

<!--
How a sprint runs from Sprint 18 on (Caleb, Dec 9, 2026):

1. The coordinator, the Claude in the project chat, writes this plan from the sprint's entry in
   docs/plan/sprint-plan.md (or an entry draft), the last hand-off and the repo as it stands.
2. Caleb reads it and says yes. The coordinator writes the "Approved by" line above with the date.
   No line, no build.
3. Each part goes to a build thread, which runs `/sprint N <part>`. Parts with nothing in
   "Starts after" run at the same time.
4. When every part is merged into dev, one thread runs `/sprint N close`.
5. Caleb runs the phone steps and marks the sprint done.

The plan is committed as docs/sprints/sprint-N-plan.md, unchanged, by the first part to open a pull
request. After that nobody edits it: a change goes in a part note as a decision, and a change to what
the sprint builds goes back to Caleb.

A feature built in pieces (Chat, from Dec 12, 2026) uses the same shape with the piece's name in
place of sprint-N: docs/sprints/chat-1-plan.md, branches chat-1/<topic>, `/sprint chat-1 <part>`.

Delete this comment in the real plan.
-->

Written by the coordinator on DATE, from the entry in `docs/plan/sprint-plan.md` (or the draft it came from), with these changes Caleb asked for: none.

## The sprint

The entry, whole, so a build thread needs nothing else to start. Copy it and keep its headings.

**Goal:** one line.

**Needs first:** what has to be true before any part starts, or "nothing".

**Screens:** with each board's name as `design/INDEX.md` lists it.

**Builds**

Numbered, so a part can name the lines it takes.

1. ...
2. ...

**Tables:** new or changed, with their names as they will go into `docs/names.json`.

**Motions:** by number and name.

**Tour:** the stops of the onboarding tour this sprint adds, moves or removes, by the pick's rules in `docs/tour-pick.md`, each with its anchor and the part that changes it; or "no change". A sprint that moves, renames or removes a control a stop points at says so here, and the part that changes the control moves its `TourAnchor` with it.

**Not yet:** what stays out, even when a board shows it.

**Done when**

Numbered, so a part can name the lines it proves.

1. ...
2. ...

## Decided

Every question the entry left open, with Caleb's answer or the default he took, and the date. A build thread treats these as settled and doesn't ask again.

- ...

## Parts

| Part | What it builds | Branch | Starts after | Done when lines |
| --- | --- | --- | --- | --- |
| A | Schema: the migration, its access rules and tests | `sprint-N/schema` | nothing | 4, 9 |
| B | ... | `sprint-N/<topic>` | A merged into `dev` | 1, 2 |
| Close | Checks on everything together, phone steps, the sprint note and the hand-off | `sprint-N/close` | every part merged into `dev` | all, on `dev` |

### Part A · Name

- **Builds:** Builds lines 1 and 3.
- **Screens and boards:** none, or each screen with its board and state boards.
- **Owns:** the files and folders only this part changes, such as `supabase/migrations/`, `lib/features/<feature>/`, a shared component.
- **Leaves alone:** anything near it that another part owns.
- **Gives the other parts:** the names and contracts they build on: tables, server functions, a repository's methods, a component's parameters.
- **Done when:** lines 4 and 9.
- **Notes:** anything the thread should know that the entry doesn't say.

### Part B · Name

Same shape.

### Close

Starts once every part is merged into `dev`. One thread, `/sprint N close`:

- the full checks on `dev` with every part in it;
- `/rls-audit` if the sprint has a migration, and a `reviewer` pass over the whole sprint against this plan;
- the phone steps, `docs/sprints/sprint-N-phone-steps.md`, from the parts' notes;
- `/handoff`: the sprint note from the parts' notes, and `docs/HANDOFF.md` rewritten.

<!--
How to cut a sprint into parts:

- One part per piece a thread can build, check and open a pull request for on its own. A small sprint
  is one part, and its thread closes the sprint too.
- Schema goes first, in one part, with every migration the sprint makes. Other parts start after it
  is merged into dev, so their branches have the tables. Only the schema part writes a migration.
- Two parts that run at the same time never change the same file. Shared components belong to one
  part. The exceptions are the strings file and docs/names.json, which every part adds to; the second
  pull request to merge keeps both sides.
- Every "Done when" line belongs to one part, or to Close when it needs several parts together.
- Name each part's branch sprint-N/<topic>. A thread told to use another branch uses that one and
  says so in its pull request.
-->
