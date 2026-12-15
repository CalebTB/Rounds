# Money piece 1 · Money in the event

Dates: Dec 14 to Dec 15, 2026. Status: built and merged into `dev`; waiting on Caleb's phone steps. A piece has no sprint tag: it ships in the next release once Caleb has checked it on phones.

Plan: `docs/sprints/money-1-plan.md`, approved by Caleb on Dec 14, 2026. Parts A, B and C were built on one branch, `money-1/event-costs`, and merged in one pull request, [PR 96](https://github.com/CalebTB/Rounds/pull/96) (Dec 15). Part notes: [`money-1-part-a.md`](money-1-part-a.md) (schema and server), [`money-1-part-b.md`](money-1-part-b.md) (cost per person and paying from the event), [`money-1-part-c.md`](money-1-part-c.md) (the split offer and Split the cost). The close is on `money-1/close`. Phone steps: [`money-1-phone-steps.md`](money-1-phone-steps.md).

## What was built

**Part A · Schema and server.** - **The estimate:** `events.cost_per_head_cents`, in whole cents, at least 1 and at most `expense_amount_max_cents` (as a cost's amount). Everyone who can see the event reads it with the event's other columns. Only `create_event` and `update_event` write it, so only the host sets it.
- **The offer's close:** `events.split_offer_closed_at`, written only by the server: `close_split_offer` (Not this time, or after a split) and a trigger on `expenses` (a cost added to the event, or moved onto it by `update_expense`). Once set it stays, so the offer never comes back on any phone.
- **`my_split_offers()`:** the caller's open offers, latest ended first: `event_id`, `group_id`, `title`, `ends_at`, `cost_per_head_cents`, `total_cents` (always 0) and `came`, a json array of `{user_id, display_name, avatar_path, is_host}`, the host first. An offer is an event the caller hosts and still sees, scheduled, whose day ended (`ends_at`) no more than `split_offer_days` (3) days ago, with no cost and no closed offer, and with someone but the host Going.
- **`close_split_offer(event_id)`:** the host closes it for good. Closing again changes nothing.
- **`create_event` and `update_event`** take `event_cost_per_head_cents`. The old signatures are dropped; the new argument comes last with a default, so a phone on 1.5 still calls both by name.

**Part B · Cost per person and paying from the event.**

- **Build 1, cost per person on the form** (`V2CostCreate`, `DarkV2CostCreate`): the optional row "Cost per person" under Repeats on New event and Edit event, "About $15" or "None". Its sheet types the amount as the cost form does (Motion 10 for the sheet, Motion 16 for the amount), with Done and, once there is a cost, Remove. New: `lib/features/event_form/cost_per_person_sheet.dart`, `cost_amount_field.dart`; changed: the form's field list (`event_form.dart`, `event_when_group.dart`, `event_form_view.dart`, `event_form_page.dart`), `EventDraft` and `Event` (`lib/features/events/`), and the events repository, which reads `cost_per_head_cents` and sends `event_cost_per_head_cents` to `create_event` (the value or null) and `update_event` (the value, or 0 to clear). It is not in `eventFields()`, which `headcount_to_event` shares.
- **Build 2, the cost before you answer** (`V2CostEvent`, `DarkV2CostEvent`): the host line reads "Hosted by Jordan · about $15 each" (`event_details.dart`), and with no cost yet the Costs card shows "About $15 each · Jordan's estimate" to everyone who sees the event (`event_costs_card.dart`; `event_page.dart` passes it the estimate). Home's event card doesn't change.
- **Build 5, your share from the event** (`V2CostPay`, `DarkV2CostPay`): your cost's line reads "Turkey and groceries $120 · you owe Jordan $15", or "· Paid" once your share is paid, and opens the pay sheet: "You owe Jordan $15.00", Pay with Venmo, Pay with Cash App (each opens the app with the amount filled in), Copy Jordan's Zelle, and Mark as paid (Motion 6) with Undo, through Settle up's controller on this event alone (`MoneyScope.event`). A link the payer hasn't set is left out. New folder `lib/features/event_pay/`; its entry, `showEventPaySheet(context, eventId:)`, is what Chat piece 5's cost card reuses.
- **Build 6, the host's Costs row** (the row drawn on `V2NudgeEvent`): the payer reads "Groceries $96 · 2 haven't paid", and it opens the cost as today. Checked by a widget test, since no board draws it alone.
- **Past events** (Caleb, Dec 15, on the thread's card: "Yes, from past events too"): on a past event's page, a cost you still owe on opens the same pay sheet; the card looks as before. Your own cost, or one you've paid, opens the Expense screen as today (`past_event_costs.dart`).
- **Build 7:** the Money tab, Add expense, balances, Settle up, Owed to you and their nudge are unchanged.

**Part C · The split offer and Split the cost.**

- **Build 3, the split offer** (`V2CostOffer`, `DarkV2CostOffer`): the host's Home shows a card per open offer (`my_split_offers`), after Up next and above Coming up: "Taco night · last night", "Split the cost?", "8 people came. Add what you spent and it's split evenly among them.", Split it and Not this time. It pops in like a badge (Motion 13 tile 6: the card fades in while its coin square scales; text never changes size). Not this time calls `close_split_offer`. The card leaves as a join request does (Motion 12 · Approve a request, Caleb, Dec 14, 2026, in place of the plan's fast crossfade): Not this time slides it off toward the start edge and fades it (`easeGlide`, `durationFast`), then its room folds shut (`easeGlide`, `durationBase`) and Coming up glides up; after a split it folds away once Split the cost's Back has played (`durationBase`); gone for any other reason (a cost from another phone, its three days over) it folds at once. Reduce Motion: the fast crossfade, nothing slides or waits.
- **Build 4, Split the cost** (`V2CostSplit`, `DarkV2CostSplit`, Motion 31 `MotionSplit`): what it was for, the total, and "Who came · 8": the host first as "You" with "Paid · $15.00", then everyone who was Going, each with their share. Tapping someone leaves them out and the shares divide again; each amount fades to its new value and never counts up (Reduce Motion: the crossfade). The button reads "Split $120 among 8". It calls the same repository method Add expense does (`MoneyRepository.addExpense`): the host pays, the people are who came less anyone left out, and `expense_new` tells them.
- **One place for the share maths:** `lib/features/money/even_split.dart`, which the cost form's split now reads too (`expense_form.dart`, one import). A test checks that every total from 1 cent to $10,000 among 1 to 30 people adds up.
- New folder `lib/features/split/`: models, the repository (`my_split_offers`, `close_split_offer`) and its Supabase implementation, the offers controller, the card and its slot, and the screen. Home's list gains the slot (`home_plans.dart`). The route `/split/:eventId?amount=&note=` rises as Add expense does.

## What was left out, and why

The guest's half on the web (`money-2`, a draft that waits for Sprint 18), Split it from a chat message (Chat piece 4), the cost card in the chat (Chat piece 5), and everything on the plan's "Not yet" line.

## Schema changes

| Migration | Adds | Changes |
| --- | --- | --- |
| `20261215010000_money_in_the_event.sql` | columns `events.cost_per_head_cents`, `events.split_offer_closed_at`; constraint `events_cost_per_head_positive`; triggers `events_cost_per_head_max` (`enforce_max_value`), `events_estimate_by_functions`, `expenses_close_split_offer`; functions `my_split_offers`, `close_split_offer`, `events_estimate_by_functions` (trigger), `close_split_offer_on_cost` (trigger); config `split_offer_days` = 3 | `create_event` (16 arguments), `update_event` (13 arguments); column grants insert and update on `events.cost_per_head_cents` for `authenticated` |

**Errors:** none new. `close_split_offer` answers RD001 `not_signed_in` and RD007 `event_not_found` (no such event, can't see it, or not its host: one error, so nothing is revealed). A direct write of the estimate is 42501. The next free code is still **RD071**.

The spec's `events` row gains the two columns (Caleb's edit: approving the plan said yes to it).

## Decisions made along the way

All are defaults Caleb can change, except those marked as his.

**Part A**

- **A1. How `update_event` reads the estimate.** Null keeps the event's estimate, 0 clears it, any other number replaces it. A phone on 1.5 sends nothing, so its edit keeps an estimate set on a newer phone, the way a null zone already keeps the event's zone. For `create_event`, null or 0 is no estimate.
- **A2. Only the two functions write the estimate.** `create_event` and `update_event` run as the caller, so `authenticated` has insert and update grants on the column. A trigger (`events_estimate_by_functions`, signed-in callers only) refuses any other write with 42501. The two functions switch a transaction setting (`rounds.event_estimate`) on for their own write and off after it; the phone can't set it, since PostgREST exposes no function that does. The access test proves a host's direct update and insert are refused.
- **A3. `split_offer_closed_at` is readable with the event.** It sits on the `events` row, which everyone who sees the event reads in full. So a member could learn that the host split or said Not this time, and when, but no person and no amount. The offer itself, with who came, is the host's alone (`my_split_offers`). Moving it to a host-only table would need a new table, which the plan rules out. The audit rated it low.
- **A4. Who came is who is Going now,** read when the host opens the offer, not a copy kept at the end of the event's day. Answers after an event has ended are rare, and the plan's "Going when the event's day ended" reads the same in practice.
- **A5. A repeat's next event starts with no estimate.** `make_next_repeats` isn't changed (the plan doesn't list it); the host sets one on the next event if they want. Tested.
- **A6. An event made from a headcount starts with no estimate,** since `headcount_to_event` takes no estimate argument (the plan doesn't change it).
- **A7. `split_offer_days` is in `app_config`** (3), like the other limits, rather than written into the function.

**Part B**

- **B1.** Make it an event (from a headcount) has no Cost per person row, since `headcount_to_event` takes no estimate. The host adds one on Edit event.
- **B2.** Unset, the row reads "None". The sheet has Done, where $0.00 clears it, and Remove once there is a cost.
- **B3.** The estimate's Costs card has no chevron and does nothing when tapped: there is no cost to open yet. The board draws a chevron.
- **B4.** With guests, the host line reads "Hosted by Jordan · The Usuals + guests · about $15 each".
- **B5.** When everyone has paid, the payer's line reads "Groceries $96 · everyone's paid". A cost the payer is alone in reads as the cost alone.
- **B6.** With several costs, a first line "You owe $27 in all" opens the pay sheet; it shows only when you owe on two or more costs.
- **B7.** With several people to pay, the sheet's title is "You owe $27.00", and each person has a heading such as "Jordan · $15.00" with their own Mark as paid.
- **B8.** After Mark as paid, that person's part crossfades to Settle up's paid line (the circles meeting) and Undo. The title stays as it opened.
- **B9.** Inside a one-off, the Costs card still goes to its Money tab, and shows the estimate before any cost.
- **B10.** The Cost per person sheet has its own copy of the cost form's amount field (`cost_amount_field.dart`): the same look, typing rules (`ExpenseAmount`), caret and limit, with the heading "Each person" in place of "You paid". The plan keeps `lib/features/expense_form/` out of this part, so the shared field didn't gain a heading. If Caleb prefers one field, the cost form's field takes an optional heading and the copy goes.
- **B11.** The pay sheet's subtitle keeps what the cost was for as typed ("Turkey and groceries"); the board writes it lower-case.
- **B12.** A past event's cost card says what you still owe: "Sam paid $48 · you owe $12" in place of "· $12 each" until your share is paid, then back to "$12 each" (Caleb, Dec 14, 2026, after the simulator run; string `costsPastYouOwe`). No golden draws a past cost the viewer owes, so no golden changed. Every unpaid share also stays in the Money tab until it's paid, whatever the event's age (`money_balances` has no date limit); only the split offer card has a time limit (3 days).

**Part C**

- **C1.** The card's first line names the event and its day: "last night" for yesterday, the weekday ("Thursday") for two or more days ago, as Notifications words its days, and "today" for an event in a time zone ahead of the phone's. The day is the event's own, where it was (`splitOfferDay`): the phone's calendar when the event is in its zone, otherwise the end read in UTC to the nearest midnight, right for every zone from UTC−11 to UTC+12. (The simulator run on Dec 14 found a New York Sunday reading "Saturday" in Chicago; fixed and tested.)
- **C2.** A one-off's offer (no group) shows on every group's Home, since a one-off has no Home of its own.
- **C3.** The card sits after Up next and above Coming up; with every event over, above "No plans yet".
- **C4.** The host stays in the split: their tile can't be tapped, and their row carries the leftover cents, as the server does.
- **C5.** Split stays grey until there is a total, what it was for and someone besides the host, and while any share would be under a cent. With no total yet it reads "Split among 8".
- **C6.** As on Add expense, the pay links sheet asks before the first cost when the host has none saved (`payLinksBeforeFirstCost`, unchanged).
- **C7.** Not this time hides the card at once; if the call fails it comes back with a Retry toast.
- **C8.** After a split the screen closes, and the offers, the Money tab and the event's costs read again.
- **C10.** The card's leaving reuses Motion 12 · Approve a request without its mint: an approved request turns mint before it folds, but no board draws a mint offer card, so the split's card only folds. Caleb picked reusing Motion 12 over drawing a new board (Dec 14, 2026).
- **C9.** Opened without who came (Chat piece 4, later), the screen reads it from the host's offers, or shows its couldn't-load state.

**At the close**

- Part C changed one line of `lib/features/expense_form/expense_form.dart` (its even shares now come from `even_split.dart`, with one import), which the plan's Part C list doesn't name. It is the shared rounding, not a change to the cost form's look or behaviour; the review at the close found no conflict.
- The host's Costs row drawn on `V2NudgeEvent` has no golden of its own (that board is Nudges'); a widget test covers its words (Part B, Build 6).

## Names added or changed

In `docs/names.json`, under server functions: `my_split_offers`, `close_split_offer`, `events_estimate_by_functions`, `close_split_offer_on_cost`. No new table, screen, tab or push kind. New strings in `lib/l10n/app_en.arb` for each screen, and `costsPastYouOwe` for a past event's cost.

## Known bugs and rough edges

- On `V2CostEvent` the Costs card is below the 844-point frame, as on `MvpEvent`; widget tests check its words.
- The `V2CostPay` golden splits $105 among the seven test people to get $15 each; the board's $120 needs eight.
- The motion board's note gives the leftover cents to two people ($17.15 twice); the app gives them to the payer ($17.16 once), as the server and Decided 7 do.
- The board draws the card's buttons in `label`; the shared button's medium size uses `callout-strong`, and the shared button is kept.
- The golden's event is "Taco night", because the shared Home sample already has Friendsgiving as Up next.
- Found on the simulator (Dec 14), left for Caleb to decide: pull to refresh on Home doesn't read the offers again (they read again when the app comes back to the front or the day turns); a cost split $15.01 and $15.00 reads "$15 each" on the event's cost line; Home's Up next card doesn't show the estimate (the plan doesn't ask it to).
- Once on the simulator an offer closed about six seconds after Home showed it, with no tap seen; it didn't happen again in 15 seconds of watching or in the later walks. Probably a stray click on the simulator; worth watching on phones.

## Done-when checks

1. **Passed** in widget tests (`test/features/event_form/cost_per_person_test.dart`, `test/features/event/event_cost_lines_test.dart`) and on the simulator (Dec 14). Real phones: phone steps 1.
2. **Passed** in the database tests (`supabase/tests/money_in_the_event_test.sql`) and widget tests (`test/features/split/split_offer_test.dart`), and on the simulator. Real phones: phone steps 3.1.
3. **Passed:** `split_screen_test.dart`, `test/features/money/even_split_test.dart`, the database test's $120.01 among three, and $30.01 on the simulator. Real phones: phone steps 3.2.
4. **Passed** for Not this time, a split and a cost by someone else, in the database and widget tests (`split_offer_leave_test.dart` for the motions) and on the simulator, including after relaunching. **Not run:** a second phone (phone steps 3.4).
5. **Passed** in widget tests (`test/features/event_pay/`) and on the simulator, but for Venmo and Cash App opening, which needs a real phone (phone steps 2.3).
6. **Passed** in widget tests and on the simulator ("1 hasn't paid", then "everyone's paid").
7. **Passed:** `supabase/tests/money_in_the_event_test.sql`, and the access audit at the close.
8. **Server half passed** (the 1.5 calls with 15 and 12 arguments in the database test). **Not run:** a phone on 1.5 (phone steps 5).
9. **Passed** for the goldens: `V2CostCreate`, `V2CostEvent`, `V2CostPay`, `V2CostOffer`, `V2CostSplit`, light and dark, and the board shots all match on `dev`; largest text checked on the simulator. **Not run:** the smallest real phone (phone steps 6).

## Where the next piece picks up

1. Nudges (`nudges-1`) Parts B and C, and its tidy-up now that money-1 is in `dev`.
2. Chat piece 4: Split it from a chat message opens `AppRoutes.split(...)` with the event, the amount, the note and who came.
3. Chat piece 5: the cost line in the chat opens `showEventPaySheet(context, eventId:)`.
