# Store screenshots

`take.sh` takes the raw App Store screenshots on a Mac, from 1.6.0 on. It runs `integration_test/store_shots_test.dart` in the iPhone 17 Pro Max simulator: nine of the board shots (`docs/board-shots.md`), light, on the app's own fakes, with the status bar at 9:41. The pictures land in `build/store_shots/`, 1320 x 2868. It needs no Supabase stack.

    scripts/store_screenshots/take.sh

## The demo data (1.5.0's shots)

`demo_plans.sql` fills the local stack with a believable week for the App Store screenshots, as Sam sees it: "The Usuals" with all seven test people, Friendsgiving (bring list and chat), Pizza + Mario Kart, a Holiday party with Secret Santa drawn, a "Cabin weekend" date poll, and two costs on a past Game night.

It is for the local stack only. It is not a migration and must never run on the live project; it refuses to run unless the seven seed accounts from `supabase/seed.sql` exist. Dates are relative to now(), and it can be run again: it deletes the demo group first.

Run it from the repo root, with the local stack up:

    docker exec -i supabase_db_Rounds psql -U postgres -v ON_ERROR_STOP=1 < scripts/store_screenshots/demo_plans.sql
