---
description: Add a database change to Rounds as a new migration, with its access rules and tests.
argument-hint: [what the change is]
---

Add this database change: $ARGUMENTS

1. Read the Data model section of `docs/spec/v1-feature-spec.md` and `docs/names.json`. Use those names.
2. Use the `schema-architect` subagent. It writes one new migration, the policies in the same file, and the access tests.
3. A new table or server function is added to `docs/names.json` in the same change. A name that isn't in the data model is Caleb's to approve first.
4. Apply it to the local stack with `supabase db reset` and run the database tests.
5. Run `/rls-audit`.
6. Note the migration file and what it adds for the sprint note.

Never edit a committed migration, and never touch the live project.
