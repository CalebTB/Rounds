---
paths:
  - "supabase/**"
---

# Supabase rules

- Table and column names are the ones in the Data model section of `docs/spec/v1-feature-spec.md`, and every table and server function is listed in `docs/names.json`.
- A committed migration is never edited. Write a new one. A hook blocks the edit.
- Row-level security is on for every table from the migration that creates it, with its policies and tests in the same change.
- Policies call one membership helper. Don't repeat the membership subquery.
- More than one person involved means a server function, with the caller checked inside it.
- Nothing is deployed or reset on the live project from here. Settings ask Caleb before a linked reset, a function deploy or a secrets change, and deny `supabase db push`. A committed migration reaches staging (`staging-dev`) when it merges into `dev`, and live only with a release merged into `main`. Never `supabase db push` to either.
- No key that bypasses row-level security goes in the app or the repo.
