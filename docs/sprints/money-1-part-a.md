# Money piece 1 · Part A · Schema

Built Dec 15, 2026 on `money-1/event-costs`, from `docs/sprints/money-1-plan.md`, Part A. The whole piece goes on one branch and one pull request into `dev` (Decided 3), so this part has no pull request of its own.

The close folds this note into `docs/sprints/money-1.md`.

## What was built

The server half of Builds 1 to 4 and 6, and Done when 7 and 8's server half. No screens.

- **The estimate:** `events.cost_per_head_cents`, in whole cents, at least 1 and at most `expense_amount_max_cents` (as a cost's amount). Everyone who can see the event reads it with the event's other columns. Only `create_event` and `update_event` write it, so only the host sets it.
- **The offer's close:** `events.split_offer_closed_at`, written only by the server: `close_split_offer` (Not this time, or after a split) and a trigger on `expenses` (a cost added to the event, or moved onto it by `update_expense`). Once set it stays, so the offer never comes back on any phone.
- **`my_split_offers()`:** the caller's open offers, latest ended first: `event_id`, `group_id`, `title`, `ends_at`, `cost_per_head_cents`, `total_cents` (always 0) and `came`, a json array of `{user_id, display_name, avatar_path, is_host}`, the host first. An offer is an event the caller hosts and still sees, scheduled, whose day ended (`ends_at`) no more than `split_offer_days` (3) days ago, with no cost and no closed offer, and with someone but the host Going.
- **`close_split_offer(event_id)`:** the host closes it for good. Closing again changes nothing.
- **`create_event` and `update_event`** take `event_cost_per_head_cents`. The old signatures are dropped; the new argument comes last with a default, so a phone on 1.5 still calls both by name.

## What was left out, and why

Nothing from Part A. The guest's half (`money-2`) and everything on the plan's "Not yet" line are out.

## Schema changes

| Migration | Adds | Changes |
| --- | --- | --- |
| `20261215010000_money_in_the_event.sql` | columns `events.cost_per_head_cents`, `events.split_offer_closed_at`; constraint `events_cost_per_head_positive`; triggers `events_cost_per_head_max` (`enforce_max_value`), `events_estimate_by_functions`, `expenses_close_split_offer`; functions `my_split_offers`, `close_split_offer`, `events_estimate_by_functions` (trigger), `close_split_offer_on_cost` (trigger); config `split_offer_days` = 3 | `create_event` (16 arguments), `update_event` (13 arguments); column grants insert and update on `events.cost_per_head_cents` for `authenticated` |

**Errors:** none new. `close_split_offer` answers RD001 `not_signed_in` and RD007 `event_not_found` (no such event, can't see it, or not its host: one error, so nothing is revealed). A direct write of the estimate is 42501. The next free code is still **RD071**.

The spec's `events` row gains the two columns (Caleb's edit: approving the plan said yes to it).

## Decisions made along the way

All are defaults, waiting on Caleb.

- **A1. How `update_event` reads the estimate.** Null keeps the event's estimate, 0 clears it, any other number replaces it. A phone on 1.5 sends nothing, so its edit keeps an estimate set on a newer phone, the way a null zone already keeps the event's zone. For `create_event`, null or 0 is no estimate.
- **A2. Only the two functions write the estimate.** `create_event` and `update_event` run as the caller, so `authenticated` has insert and update grants on the column. A trigger (`events_estimate_by_functions`, signed-in callers only) refuses any other write with 42501. The two functions switch a transaction setting (`rounds.event_estimate`) on for their own write and off after it; the phone can't set it, since PostgREST exposes no function that does. The access test proves a host's direct update and insert are refused.
- **A3. `split_offer_closed_at` is readable with the event.** It sits on the `events` row, which everyone who sees the event reads in full. So a member could learn that the host split or said Not this time, and when, but no person and no amount. The offer itself, with who came, is the host's alone (`my_split_offers`). Moving it to a host-only table would need a new table, which the plan rules out. The audit rated it low.
- **A4. Who came is who is Going now,** read when the host opens the offer, not a copy kept at the end of the event's day. Answers after an event has ended are rare, and the plan's "Going when the event's day ended" reads the same in practice.
- **A5. A repeat's next event starts with no estimate.** `make_next_repeats` isn't changed (the plan doesn't list it); the host sets one on the next event if they want. Tested.
- **A6. An event made from a headcount starts with no estimate,** since `headcount_to_event` takes no estimate argument (the plan doesn't change it).
- **A7. `split_offer_days` is in `app_config`** (3), like the other limits, rather than written into the function.

## Names added or changed

In `docs/names.json`, under server functions: `my_split_offers`, `close_split_offer`, `events_estimate_by_functions`, `close_split_offer_on_cost`. No new table or push kind.

## For the other parts

- The app reads `cost_per_head_cents` with the event's columns, and sends `event_cost_per_head_cents` to `create_event` (null or the value) and `update_event` (0 to clear, the value to set). It must **not** go into the shared `eventFields()` map: `headcount_to_event` is sent the same map and doesn't take it.
- Split the cost is `add_expense`, unchanged. The trigger closes the offer, so the app needs no close call after a split.

## Known bugs and rough edges

None known.

## Done-when checks

- **7** passed: `supabase/tests/money_in_the_event_test.sql`. A member who hasn't answered, and a claimed guest, read the estimate; someone on nothing reads nothing; only the host sets, changes and clears it; a direct table write of either column is refused; only the host reads and closes their offers; signed out runs neither function.
- **8 (server)** passed: the same file makes an event with the fifteen arguments a 1.5 phone sends and edits it with the twelve, and the edit keeps the estimate.
- The server half of **2, 3 and 4** passed in the same file: the offer lists exactly the host and who was Going (members and a claimed guest; not Maybe, no answer, or a web guest); nothing for an event with nobody else Going, one ended more than three days ago or not yet over; Not this time, a cost added by anyone, and a cost moved onto the event each close it on the server; a split of $120.01 among three adds up to the cent, the host's row carrying the leftover.

## Phone steps

None for this part alone; they come with Parts B and C.

## Checks

- `supabase test db`: 90 files, all pass locally (`money_in_the_event_test.sql`, 58 tests). Four older tests name `create_event` and `update_event` by their signature; they now name the new ones (`bring_list_access_test`, `events_access_test`, `update_event_test`), and `crew_access_test`'s security definer list gains the two new functions.
- `/rls-audit` (rls-auditor): no must-fix. Its lows are A3 (the close is readable), the guard covering only signed-in callers (by design: only the owner and service_role are other roles), and a test for a repeat, which was added.
- `python3 scripts/check_all.py`: clean.
