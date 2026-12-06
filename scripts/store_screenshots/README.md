# Store screenshot demo data

`demo_plans.sql` fills the local stack with a believable week for the App Store screenshots, as Sam sees it: "The Usuals" with all seven test people, Friendsgiving (bring list and chat), Pizza + Mario Kart, a Holiday party with Secret Santa drawn, a "Cabin weekend" date poll, and two costs on a past Game night.

It is for the local stack only. It is not a migration and must never run on the live project; it refuses to run unless the seven seed accounts from `supabase/seed.sql` exist. Dates are relative to now(), and it can be run again: it deletes the demo group first.

Run it from the repo root, with the local stack up:

    docker exec -i supabase_db_Rounds psql -U postgres -v ON_ERROR_STOP=1 < scripts/store_screenshots/demo_plans.sql
