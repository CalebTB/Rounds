# Money piece 1 · Part B · Cost per person and paying from the event

Built Dec 15, 2026 on `money-1/event-costs`, from `docs/sprints/money-1-plan.md`, Part B. The whole piece goes on one branch and one pull request into `dev` (Decided 3), so this part has no pull request of its own.

The close folds this note into `docs/sprints/money-1.md`.

## What was built

- **Build 1, cost per person on the form** (`V2CostCreate`, `DarkV2CostCreate`): the optional row "Cost per person" under Repeats on New event and Edit event, "About $15" or "None". Its sheet types the amount as the cost form does (Motion 10 for the sheet, Motion 16 for the amount), with Done and, once there is a cost, Remove. New: `lib/features/event_form/cost_per_person_sheet.dart`, `cost_amount_field.dart`; changed: the form's field list (`event_form.dart`, `event_when_group.dart`, `event_form_view.dart`, `event_form_page.dart`), `EventDraft` and `Event` (`lib/features/events/`), and the events repository, which reads `cost_per_head_cents` and sends `event_cost_per_head_cents` to `create_event` (the value or null) and `update_event` (the value, or 0 to clear). It is not in `eventFields()`, which `headcount_to_event` shares.
- **Build 2, the cost before you answer** (`V2CostEvent`, `DarkV2CostEvent`): the host line reads "Hosted by Jordan · about $15 each" (`event_details.dart`), and with no cost yet the Costs card shows "About $15 each · Jordan's estimate" to everyone who sees the event (`event_costs_card.dart`; `event_page.dart` passes it the estimate). Home's event card doesn't change.
- **Build 5, your share from the event** (`V2CostPay`, `DarkV2CostPay`): your cost's line reads "Turkey and groceries $120 · you owe Jordan $15", or "· Paid" once your share is paid, and opens the pay sheet: "You owe Jordan $15.00", Pay with Venmo, Pay with Cash App (each opens the app with the amount filled in), Copy Jordan's Zelle, and Mark as paid (Motion 6) with Undo, through Settle up's controller on this event alone (`MoneyScope.event`). A link the payer hasn't set is left out. New folder `lib/features/event_pay/`; its entry, `showEventPaySheet(context, eventId:)`, is what Chat piece 5's cost card reuses.
- **Build 6, the host's Costs row** (the row drawn on `V2NudgeEvent`): the payer reads "Groceries $96 · 2 haven't paid", and it opens the cost as today. Checked by a widget test, since no board draws it alone.
- **Past events** (Caleb, Dec 15, on the thread's card: "Yes, from past events too"): on a past event's page, a cost you still owe on opens the same pay sheet; the card looks as before. Your own cost, or one you've paid, opens the Expense screen as today (`past_event_costs.dart`).
- **Build 7:** the Money tab, Add expense, balances, Settle up, Owed to you and their nudge are unchanged.

## What was left out, and why

The guest's half (`money-2`), the cost card in the chat (Chat piece 5) and everything on the plan's "Not yet" line.

## Schema changes

None (Part A).

## Decisions made along the way

Defaults, waiting on Caleb, unless named.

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

## Names added or changed

None in `docs/names.json`.

## For the other parts

- `showEventPaySheet(context, eventId:)` opens the pay sheet for any event.
- `Event.costPerHeadCents` and `EventDraft.costPerHeadCents` carry the estimate.

## Known bugs and rough edges

- On `V2CostEvent` the Costs card is below the 844-point frame, as on `MvpEvent`; widget tests check its words.
- The `V2CostPay` golden splits $105 among the seven test people to get $15 each; the board's $120 needs eight.

## Done-when checks

- **1** passed in widget tests (`test/features/event_form/cost_per_person_test.dart`, `test/features/event/event_cost_lines_test.dart`): set, change and clear on the form; the host line and the Costs card for someone who hasn't answered. Real phones: phone steps.
- **5** passed in widget tests (`test/features/event_pay/event_dues_test.dart` and the event tests): the links only when set, and Mark as paid through the controller on this event. Venmo and Cash App opening: phone steps.
- **6** passed in widget tests: "2 haven't paid", dropping as shares are paid, then "everyone's paid".
- **8 (app)** passed: the repository sends the estimate only to `create_event` and `update_event` (`supabase_events_repository_test.dart`); the 1.5 calls are Part A's test.

## Phone steps

Gathered at the close into `docs/sprints/money-1-phone-steps.md`.

1. As Sam, New event: tap Cost per person, type 15, Done. Send. The event page reads "Hosted by Sam · about $15 each", and the Costs card "About $15 each · Sam's estimate".
2. As Jordan, before answering, open it: the same two lines.
3. As Sam, Edit event: change it to $20, save; Jordan's page reads $20. Edit again and Remove: both lines go.
4. As Sam, add a cost of $30 split with Jordan. Sam's Costs row reads "… · 1 hasn't paid". As Jordan the row reads "… · you owe Sam $15"; tap it: Venmo and Cash App open with $15.00 filled in, Zelle copies Sam's handle. Mark as paid, then Undo: the Money tab's balance with Sam goes and comes back. Mark as paid again: Sam's row reads "everyone's paid".
5. After the event's day, as Jordan with a share still unpaid, open the past event: tapping the cost opens the pay sheet.

## Checks

- `flutter analyze`: no issues. `python3 scripts/check_all.py`: clean.
- The event, event form, events, event pay, settle and headcount tests pass; the board shots pass after making only the shots listed below.
- **Goldens added:** `V2CostCreate`, `V2CostEvent`, `V2CostPay`, light and dark.
- **Look changes:** light `MvpCreate`, `MvpCreateEmpty`, `MvpCreateRepeats`, `MvpCreateRepeatsCustom`, `MvpCreateWhere`, `MvpEdit`, `MvpEditCancel`, `V2CircleCreate` (the form gains Cost per person), `MvpEventCancelled` (its cost line now reads "you owe Jordan $16"); and their dark twins `DarkCreate`, `DarkCreateEmpty`, `DarkCreateRepeats`, `DarkCreateRepeatsCustom`, `DarkCreateWhere`, `DarkEdit`, `DarkEditCancel`, `DarkV2CircleCreate`, `DarkEventCancelled`.
