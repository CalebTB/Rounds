# Nudges piece 1 · Part A · Schema and server

Built Dec 15, 2026 on `nudges-1/who-hasnt`, from `docs/sprints/nudges-1-plan.md`, Part A. The whole piece goes on one branch and one pull request into `dev` (Decided 3), so this part has no pull request of its own.

The close folds this note into `docs/sprints/nudges-1.md`.

## What was built

The server side of Builds lines 2 to 8.

- **Migration** `supabase/migrations/20261215014500_nudges.sql`:
  - `nudges` gains the kind `bring` and `via` (`one`, `all` or `auto`; A1).
  - `events` gains `auto_nudge_answers`, `auto_nudge_payments`, `auto_nudge_bring` (all off) and `auto_nudge_every_days` (1, 2 or 7; default 2).
  - `memberships` gains `nudges_off`. Like `muted`, nobody can select it from the table: the person reads their own through `my_groups()`.
  - `app_config` gains `auto_nudge_max_count` (3) and `auto_nudge_hour` (9).
  - Notification kind `event_nudge`: one bell row per person per nudge, from the host (or from nobody when automatic). `data` carries `asks` (any of `answer`, `pay`, `bring`), `automatic`, and what the words need: `note` (the cost, when only one is unpaid), `labels` (the first two unclaimed items), `open_count`, and for an automatic nudge `days_to_go`. Never an amount.
  - `event_waiting(event_id)`: the host's Who hasn't. Three lists (`answer`, `pay` with `amount_cents`, `bring`), each person with `display_name`, `avatar_path`, `asked_at` and `nudged_at`, plus `people_count`, `nudge_all_back_at` and the event's `auto` settings. Only the host; anyone else gets RD007.
  - `nudge_all(event_id, asks)`: one `event_nudge` per waiting person covering every list they are on, or only the lists in `asks` (any of `answer`, `pay`, `bring`; left out, all three). Added in `20261215050000_nudge_all_asks.sql` (A15). Returns `nudged` and `back_at`. Refuses with RD016 (`nudge_too_soon`, detail = when it comes back) inside 24 hours of the host's last Nudge all on the event, and RD017 when nobody is waiting.
  - `set_auto_nudges(event_id, answers, payments, bring, every_days)`: host only; refused for a cancelled event (RD015) or one still polling (RD018).
  - `set_group_nudges_off(group_id, off)`: the caller's own switch; RD006 if not an active member.
  - `send_auto_nudges(at)`: pg_cron, hourly (`0 * * * *`). Sends at `auto_nudge_hour` in the event's zone, at most at the host's pace per person, at most `auto_nudge_max_count` times per kind per person, answers and bring only before the event starts, and only while the host still reaches the event.
  - `send_nudge` is redefined to write no bell row for someone with nudges off (A5). `my_groups()` gains `nudges_off`, last.
  - Internal helpers, owner only: `event_waiting_people`, `nudges_off_for`, `event_nudge_data`.
- **send-push**: `nudge_words.ts` (the `event_nudge` words, as `V2NudgePush`), the version gate and the 1.5 fallback (`versions.ts`, `send_pending.ts`), prefs (`prefs.ts`), and nudges off for every nudge kind (`membership.ts`, `store.ts`, `postgrest_store.ts`).
- **Push words** in `lib/l10n/app_en.arb`: the 16 `pushNudge*` keys, exported to `push_words.json`, with `lib/l10n/generated/` remade by `flutter gen-l10n`.
- **Tests**: `supabase/tests/nudges_flow_test.sql` (70) and `supabase/tests/nudges_access_test.sql` (42), with the definer list in `crew_access_test.sql` updated. send-push has `nudge_words_test.ts` and new cases in `send_pending_test.ts` and `postgrest_store_test.ts`.

## What was left out, and why

- No phone code; that is Parts B and C. Nothing was deployed.
- No pull request yet: one pull request covers Parts A to C, and Parts B and C start after `money-1` merges (both touch the host's event page).

## Schema changes

| Migration | Adds | Changes |
| --- | --- | --- |
| `20261215050000_nudge_all_asks.sql` | `nudge_all(event_id uuid, asks text[] default null)` | drops the one-argument `nudge_all(uuid)`; a call with only the event still works through the default |
| `20261215014500_nudges.sql` | Functions `event_waiting`, `nudge_all`, `set_auto_nudges`, `set_group_nudges_off`, `send_auto_nudges`, `event_waiting_people`, `nudges_off_for`, `event_nudge_data`. Columns `nudges.via`, `events.auto_nudge_*`, `memberships.nudges_off`. Kind `event_nudge`. Cron job `send_auto_nudges`. Config `auto_nudge_max_count`, `auto_nudge_hour`. Index `nudges_from_user_via_idx`, `events_auto_nudge_idx` | `nudges_kind_check` (`bring`), `notifications_kind_known`, `send_nudge`, `my_groups()` (dropped and remade with `nudges_off`) |

### Errors

No new codes (A12). Reused: RD001 not_signed_in, RD006 not_a_member, RD007 event_not_found, RD015 event_cancelled, RD016 nudge_too_soon, RD017 nothing_to_nudge, RD018 event_polling. 23502 is a missing argument, 23514 a pace other than 1, 2 or 7, or a bad `asks` (`bad_asks`: empty, a null, or anything but `answer`, `pay` and `bring`). The next free code is still **RD071**.

## Decisions made along the way

All are defaults, waiting on Caleb.

- **A1.** The plan's "automatic mark" on `nudges` is `via` (`one`, `all`, `auto`) instead of a true/false, so Nudge all's once a day can be counted from the table as well as the automatic ones.
- **A2.** The automatic per-kind check allows 23 hours since the last nudge of that kind, not 24, so a nudge sent by hand at 9:10 yesterday doesn't push today's 9 AM run to tomorrow.
- **A3.** A pay nudge is kind `balance` with `event_id` set. So after Nudge all, Owed to you shows Nudged for that person as it does after a single Nudge.
- **A4.** The `auto_nudge_*` columns can be read by anyone who can see the event (the table's select grant covers every column). They say only how often the host asks.
- **A5.** Someone with nudges off still gets the `nudges` row, so the host's screen and limits look the same (Done when 5), but no bell row and no push. `send_nudge` does the same now. A balance nudge, which has no event, writes its bell row and its push is held back when every group the two people share has nudges off (Decided 10).
- **A6.** A 1.5 phone gets an answer-only `event_nudge` with the new words and `data.kind = rsvp_nudge`, so it opens as today's nudge. Pay or bring nudges reach it not at all.
- **A7.** Prefs: an `event_nudge` that asks only for a payment follows Balance reminders; any other follows RSVP nudges.
- **A8.** The pay note names the cost as written: "sent a reminder about Groceries".
- **A9.** The bring words name one item, two, or the first two "and more".
- **A10.** An automatic title counts down: "is in 3 days", "is tomorrow", "is today"; a payment-only automatic one, or one after the day, is the title alone.
- **A11.** Three internal helpers (`event_waiting_people`, `nudges_off_for`, `event_nudge_data`) keep the five functions from repeating the same queries. Nobody but the database's owner can run them.
- **A12.** No new error codes: the existing ones say each refusal (RD016 for Nudge all inside 24 hours, RD017 for nobody waiting).
- **A13.** The push words live in `lib/l10n/app_en.arb` (`check_push_words.py` requires it), a file outside what Part A owns. Only the 16 `pushNudge*` keys were added.
- **A14.** The hourly job reaches a half-hour zone such as India at 9:30, not 9:00.
- **A15.** Caleb, Dec 14 (11:00 PM Central, "Approve all, with Nudges changes", `chat-4-6-together.md`, "Changes to nudges-1", 1): `nudge_all` takes an optional `asks`, so Chat piece 6's event card can nudge for answers only. Defaults, waiting on Caleb: Nudge all's once a day still counts per host and event whatever was asked, so after the card's Nudge, Who hasn't reads "Nudged today" too (as `chat-6-plan.md` assumes); people on none of the lists asked for are neither nudged nor counted; nobody waiting on those lists is RD017. It is a second migration, because the first was already committed on this branch and a committed migration is never edited.
- **A16.** Caleb, same card, change 2: Parts B and C run at the same time. C's Automatic nudges row goes in a file of its own and B leaves one empty slot for it on Who hasn't, so they share no files. Nothing in Part A changes for it.

## Names added or changed

`event_waiting`, `nudge_all`, `set_auto_nudges`, `set_group_nudges_off`, `send_auto_nudges`, `event_waiting_people`, `nudges_off_for`, `event_nudge_data` (server functions), `event_nudge` (notification kind). The spec rows for `events`, `memberships`, `nudges` and `app_config` are updated, as the plan allows.

## For the other parts

- **B** calls `event_waiting(event_id)` and `nudge_all(event_id)` (no `asks`). It leaves one empty slot on Who hasn't for C's Automatic nudges row (A16). The button shows when `people_count > 0`. After Nudge all, `nudge_all_back_at` says when it comes back; RD016's detail carries the same moment. `bring` needs adding to `nudge_kind.dart`. The push tap opens the event from `data.event_id`.
- **Chat piece 6 (6B)** calls `nudge_all(event_id, array['answer'])` and reads `event_waiting(event_id)` for the answer list and `nudge_all_back_at`.
- **C** runs beside B, with its row in a file of its own, and calls `set_auto_nudges(...)` with all five arguments, reading the current values from `event_waiting(...).auto`, and `set_group_nudges_off(group_id, off)` with `nudges_off` from `my_groups()`.
- **`money-1` merged into `dev` (PR 96) on Dec 15, and `dev` was merged into this branch the same day:**
  - no new timestamps needed: `money-1`'s migration (`20261215010000`) already comes before both of this piece's;
  - `money-1` didn't rewrite the `app_config` table comment, so this piece's comment stays as written; it doesn't name `money-1`'s `split_offer_days` (a committed migration isn't edited for a comment);
  - `docs/names.json`, the `events` spec row and the definer list in `crew_access_test.sql` were merged by hand, keeping both pieces' lines;
  - error codes don't clash: neither piece adds one. The next free code is still RD071.
- **PR 90** (held): its migrations take timestamps after this piece's (Decided 12). This piece adds no rate kind.

## Known bugs and rough edges

- A balance nudge to someone with nudges off still writes their bell row (A5).
- `service_role` keeps execute on the four functions a person calls; they refuse with RD001 without a signed-in person.

## Done-when checks

- **4.** Passed: `nudges_flow_test.sql` runs `send_auto_nudges` at set moments (8 AM, 9 AM, the days after at each pace, the 3-per-thing cap, after the event starts, a half-hour zone, after the host left).
- **6.** Passed: `nudge_words_test.ts` checks no nudge's words carry an amount, and `nudges_flow_test.sql` checks no `event_nudge` bell row's data has one, by hand or automatic.
- **7.** Passed: `nudges_access_test.sql` as host, member, non-member and signed out; no table writes; nobody selects `nudges_off`.
- **8.** Passed: `send_pending_test.ts`, a 1.5 phone gets the answer-only nudge as `rsvp_nudge` and nothing for pay.

## Phone steps

None for Part A on its own. The close writes them for the whole piece.

## Checks

- `supabase test db` on the local stack, after merging `dev` with `money-1`: 92 files, 4,073 tests, all passed.
- `supabase db lint --fail-on error`: no errors. Security advisors: none.
- `/rls-audit` (the `rls-auditor` subagent): nothing to fix; the two rough edges above are its notes.
- send-push `deno test`: 134 passed. `deno check`: clean.
- `flutter analyze`: no issues. `python3 scripts/check_all.py`: clean.
