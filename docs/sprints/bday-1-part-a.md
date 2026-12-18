# Birthday piece 1 · Part A · The server

Built Dec 18, 2026 on `bday-1/server`, from the approved `docs/sprints/bday-1-plan.md` (approved by Caleb on Dec 17, 2026), Part A. The branch starts from the groundwork's head (`bday-1/groundwork`, `ff2853c`), so its pull request, "Birthday 1 · The server", carries Part G into `dev` too. Parts B to E were built beside it from the same commit and reach `dev` through the join's pull request, "Birthday 1 · The card".

The close folds this note into `docs/sprints/bday-1.md`.

## What was built

The server half of Builds 1 to 4, 10 to 12, 14 and 18 to 21, and Done when lines 1, 2, 13 and 14, with the server side of 5 to 7.

- **Migration** `supabase/migrations/20261218180000_birthday_card.sql` (its header lists everything):
  - Tables `birthday_plans` and `birthday_card_notes`, row-level security on both. Friends read a plan and its notes through one rule, `sees_birthday_plan` (signed in, an active member of its group, not its birthday person, from `opens_at` until `closes_at`). Nobody writes either from the phone.
  - `seen_birthday_plans(target_group_id, target_plan_id)`: the plans a friend sees in one group, or one plan, soonest first. Each row has the plan, `stage` (`open`, `last_call` the day before, `today`, `after`), `signed_count` (notes by people still in the group), `group_size` (the group's active members but the birthday person), `you_signed`, `your_note` and `notes`, each note's `author_id`, `author_name`, `words` and `written_at`, oldest first.
  - `sign_birthday_card(target_plan_id, words)`: trims the words and adds or changes the caller's note until the card goes out. On the day, someone who hasn't signed can still add one; a first late note sends the card, and its push if it is past 9 AM.
  - `open_birthday_card(target_plan_id)`: keeps the first opening.
  - `birthday_cards()`: the caller's sent cards, newest first, with `group_photo_path`, `today` (the card's day is today in its zone), and `notes` less anyone the birthday person blocked.
  - `queue_birthday_plans()`, on pg_cron every 15 minutes: opens plans 14 days ahead, sends cards at midnight when anyone signed, and from 9 AM writes the card push, the crew chat line and the friends' pushes, each once (see "For the other parts").
  - Two triggers: leaving a group drops that person's unsent plans there; a changed birthday moves unsent plans (or drops one whose new day has passed); a deleted account removes their plans and their notes.
  - `queue_birthday_pushes` (the week-ahead push) now skips anyone whose latest phone is at or above `birthday_plan_min_app_version`.
- **send-push**: the four kinds' words (`push*` keys at the end of `lib/l10n/app_en.arb`, exported to `push_words.json`), `birthday_card` on the always list, and the birthday plan's own version gate. A phone below it gets the card's push as "… Update Rounds to open it." and none of the friends' pushes; it still gets the week-ahead push. Each birthday push's data carries `plan_id` and `group_id`. Tests in `send_pending_birthday_test.ts` and beside each file.
- **The app**: `lib/features/birthday/data/supabase_birthday_repository.dart` in `birthdayRepositoryProvider`, and `RD086` (notFound) and `RD087` (sent) in `birthdayProblemForCode`. Home's cards come from the server's `stage`, not the phone's clock.
- **Seeds**: in `supabase/seeds/cases.sql`, Priya's birthday is six days after the day the seed runs and her plan in The Usuals is open, signed by Sam, Marcus and Dana. Jordan's birthday is that day, and his card from The Usuals went out at midnight Central with four notes, not opened. `cases_test.sql` checks both (29 checks).
- **Names and spec**: the two tables and eight helper functions in `docs/names.json`; the spec's rows for the two tables, the four kinds and the four `app_config` keys, in their own commit labelled "Caleb's edit".

## What was left out, and why

- **`NoBirthdayRepository` is still there**, unused by the app. Only its own test in `birthday_seams_test.dart` uses it. Removing code needs Caleb's yes (`/prune`), so it is left for the close's `/prune` run.
- **No screen changes.** The pushes' taps, the bell rows and every screen are Parts B to E.

## Schema changes

Two new tables, `birthday_plans` and `birthday_card_notes`. `notifications.kind` gains four kinds, and its read policy hides `birthday_card`. `group_messages` accepts one more system line, `birthday_today`. `app_config` gains `birthday_plan_days` (14), `birthday_plan_after_days` (7), `birthday_note_max_length` (200) and `birthday_plan_min_app_version` ("1.7.0"). New errors: RD086 `birthday_plan_not_found`, RD087 `birthday_card_sent`; the next free code is RD088.

## Decisions made along the way

Defaults Caleb can change:

- **A1** (default): **a friend reads plans through `seen_birthday_plans`, a security definer function that uses the same rule as the policies.** It has to name the authors of notes from people who have since left the group, which the profiles rule would hide. The tables can also be read directly through row-level security.
- **A2** (default): **the Birthdays switch is the birthday person's own** (`profiles.birthday_reminders`, "whether my group is told about my birthday", as Sprint 11 decided). With it off, the plan still opens and friends can still sign. There are no heads-up, last call or day's pushes and no crew chat line. The birthday person's own card push still goes.
- **A3** (default): **the heads-up goes only for a plan opened on its first day, and only to friends in the group when it opened.** A plan opened late (a birthday set 5 days ahead, or someone who joined) gets no heads-up, and a friend who joins later gets none. Both still see it on Home.
- **A4** (default): **friends see every note**, even from someone they blocked. Only the birthday person's card leaves out notes from people they blocked (Builds 14).
- **A5** (default): **deleting a group takes its plans and cards with it**, as it takes its chat.
- **A6** (default): **the plan's zone is fixed when it opens**: the birthday person's latest phone's zone, else UTC (Decided 4). A plan does not follow a later move.
- **A7** (default): **a late first note's card push goes at once if it is past 9 AM in the birthday person's zone**, otherwise at 9 AM.
- **A8** (default): **the crew chat line's data is `{line: "birthday_today", plan_id, person_id, person_name}`** (agreed with Part E), so Say happy birthday can open the plan.
- **A9** (default): **`birthday_plans` has two columns the plan doesn't list**: `group_name`, the group's name as the card went out (Builds 19), and `created_at`, which the heads-up rule (A3) reads.
- **A10** (default): **the stage is the server's**, worked out in the plan's zone, so a phone in another zone still shows the right Home card on the right day.
- **A11** (default): **no rate limit on signing.** A note per person per plan is the most it can write, and editing is a single row.
- **A12** (default): **the version gate is "1.7.0"** in `app_config`, since bday-1 isn't aimed at 1.6.0. Release prep confirms it or changes the value; nothing in the code names the version.
- **A13:** the plan names `supabase/seed.sql` and `scripts/seed_cases.sh` as the seeds. The test people's cases live in `supabase/seeds/cases.sql`, which `seed_cases.sh` loads, so the seeds went there and `seed.sql` is unchanged.
- **A14** (default): **the seeded birthdays move with the day the seed runs** (Priya's six days ahead, Jordan's today, in Central time). This is the only way a fresh seed always has an open plan and a card waiting. Their fixed birthdays (Apr 17, Jul 2) are gone from the seed.

## Names added or changed

Tables `birthday_plans`, `birthday_card_notes`. Server functions `seen_birthday_plans`, `sees_birthday_plan`, `birthday_on`, `person_time_zone`, `app_version_at_least`, `push_birthday_card`, `drop_birthday_plans_on_leave`, `birthday_plans_follow_profile` (the four from Part G were already listed). All in `docs/names.json`.

## For the other parts

- **Bell rows and push data (B, D):** every row has `group_id`. `birthday_heads_up`, `birthday_last_call` and `birthday_today` have `actor_id` (the birthday person), `data.actor_name` and `data.plan_id`. The heads-up adds `data.birthday` (`YYYY-MM-DD`). The last call adds `data.signed_count` and `data.group_size`. The day's adds `data.sent` (bool), and `data.note_count` when sent. `birthday_card` is push only: `data.plan_id`, `data.group_name`, `data.person_name`. Every push's data carries `kind`, `plan_id` and `group_id`.
- **Home (B, E):** `homeBirthdays(groupId)` returns your card today (`YourCard`) first, then each plan by its stage: `HeadsUp` while open (and the day before once you've signed), `LastCall` the day before if you haven't (its signers are the note authors, oldest first), `FriendToday` on the day, nothing after.
- **The envelope (E):** `cardsToday()` is `birthday_cards()` filtered to `today`.
- **The crew chat line (E):** a `group_messages` system row with an empty body and `data` exactly `{line: "birthday_today", plan_id, person_id, person_name}`, from 9 AM in the plan's zone, once, when the birthday person's switch is on.
- **Signing (C):** a note is trimmed and checked by the server; `23514` is refused, `RD087` is sent, `RD086` is not found.

## Known bugs and rough edges

None known.

## Done-when checks

- **1, 2, 13, 14, and the server side of 5 to 7:** passed here, in `supabase/tests/birthday_plans_access_test.sql` (60 checks: each of the seven people, signed out, no caller, every function and direct write, signing rules, leaves, deletes, birthday moves) and `birthday_plans_job_test.sql` (58 checks: opening in several zones, Feb 29 on Feb 28, heads-up timing per zone, joiners, the last call, sending at midnight, the card push and the line at 9 AM, the day's pushes, the version gate, group of one, the switch off, leaves, deletes, the cron job). The push side is in `supabase/functions/send-push/send_pending_birthday_test.ts`.
- **`/rls-audit` on this branch:** every check passes; Secret Santa wasn't touched and its tests pass in the full suite.

## Phone steps

None for this part on its own: no screen reads the server until the card's pull request merges. Once both are in, the close's phone steps (`docs/sprints/bday-1-phone-steps.md`) start from the seed: sign in as Jordan to find his card waiting, and as Sam or Alex to see Priya's plan.

## Checks

On this branch, with Flutter 3.50.3 (CI's) and Deno 2.9.9:

- All 100 database test files pass on a scratch Postgres with pgTAP (`/mnt/project-files/tools/scratch-db/`), and `supabase/seeds/cases_test.sql` passes (29 checks). The definer function list in `crew_access_test.sql` names the new functions.
- `deno test` in `supabase/functions/send-push`: 164 passed.
- `flutter test test/features/birthday`: passed. `flutter analyze`: no issues.
- `python3 scripts/check_all.py`: clean.
- The full Flutter suite runs on the pull request's CI.
