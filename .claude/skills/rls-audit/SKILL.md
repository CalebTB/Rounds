---
description: Audit who can read and write what in the database, as each of the seven test people. Run after every migration and before a build goes to friends.
context: fork
agent: rls-auditor
background: false
---

Audit the access rules of the Rounds database as it stands in `supabase/migrations/`.

Scope, if one was given: $ARGUMENTS

Follow your checklist in full. Run the database tests against the local stack. Report the table of checks with pass, fail or not tested, the evidence for each, and every gap. A check you could not run is not a pass.
