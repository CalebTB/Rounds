# Money piece 1 · Part C · The split

Built Dec 15, 2026 on `money-1/event-costs`, from `docs/sprints/money-1-plan.md`, Part C. The whole piece goes on one branch and one pull request into `dev` (Decided 3), so this part has no pull request of its own.

The close folds this note into `docs/sprints/money-1.md`.

## What was built

- **Build 3, the split offer** (`V2CostOffer`, `DarkV2CostOffer`): the host's Home shows a card per open offer (`my_split_offers`), after Up next and above Coming up: "Taco night · last night", "Split the cost?", "8 people came. Add what you spent and it's split evenly among them.", Split it and Not this time. It pops in like a badge (Motion 13 tile 6: the card fades in while its coin square scales; text never changes size). Not this time calls `close_split_offer`. The card leaves as a join request does (Motion 12 · Approve a request, Caleb, Dec 14, 2026, in place of the plan's fast crossfade): Not this time slides it off toward the start edge and fades it (`easeGlide`, `durationFast`), then its room folds shut (`easeGlide`, `durationBase`) and Coming up glides up; after a split it folds away once Split the cost's Back has played (`durationBase`); gone for any other reason (a cost from another phone, its three days over) it folds at once. Reduce Motion: the fast crossfade, nothing slides or waits.
- **Build 4, Split the cost** (`V2CostSplit`, `DarkV2CostSplit`, Motion 31 `MotionSplit`): what it was for, the total, and "Who came · 8": the host first as "You" with "Paid · $15.00", then everyone who was Going, each with their share. Tapping someone leaves them out and the shares divide again; each amount fades to its new value and never counts up (Reduce Motion: the crossfade). The button reads "Split $120 among 8". It calls the same repository method Add expense does (`MoneyRepository.addExpense`): the host pays, the people are who came less anyone left out, and `expense_new` tells them.
- **One place for the share maths:** `lib/features/money/even_split.dart`, which the cost form's split now reads too (`expense_form.dart`, one import). A test checks that every total from 1 cent to $10,000 among 1 to 30 people adds up.
- New folder `lib/features/split/`: models, the repository (`my_split_offers`, `close_split_offer`) and its Supabase implementation, the offers controller, the card and its slot, and the screen. Home's list gains the slot (`home_plans.dart`). The route `/split/:eventId?amount=&note=` rises as Add expense does.

## What was left out, and why

Split it from a chat message (Chat piece 4) and everything on the plan's "Not yet" line. The screen is ready for Chat piece 4: it opens with an event, an optional amount and note, and the people passed along.

## Schema changes

None (Part A).

## Decisions made along the way

Defaults, waiting on Caleb.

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

## Names added or changed

None in `docs/names.json` (the two server functions are Part A's).

## For the other parts

- Chat piece 4 opens Split the cost with `AppRoutes.split(...)`: an event id, an optional amount and note, and who came.

## Known bugs and rough edges

- The motion board's note gives the leftover cents to two people ($17.15 twice); the app gives them to the payer ($17.16 once), as the server and Decided 7 do.
- The board draws the card's buttons in `label`; the shared button's medium size uses `callout-strong`, and the shared button is kept.
- The golden's event is "Taco night", because the shared Home sample already has Friendsgiving as Up next.

## Done-when checks

- **2** passed: the server half in Part A's test; the card shows per offer, only from the host's offers (`test/features/split/split_offer_test.dart`). Real phones: phone steps.
- **3** passed: leaving someone out divides among the rest, and the shares add up to the total, the host carrying the leftover (`split_screen_test.dart`, `test/features/money/even_split_test.dart`).
- **4** passed: Not this time calls `close_split_offer` and the card goes; a split or any cost closes it on the server (Part A's test). Every phone: phone steps.

## Phone steps

Gathered at the close into `docs/sprints/money-1-phone-steps.md`.

1. As Sam, host an event for today with Jordan and Alex Going and Morgan Maybe. The morning after (or on staging, once its day has ended), Sam's Home shows "Split the cost?" with "3 people came". Jordan's and Alex's Homes show nothing.
2. Tap Split it: "Who came · 3" lists You, Jordan and Alex, not Morgan. Type "Pizza" and $30.01: $10.01 for you, $10.00 each for the others. Tap Alex: the amounts fade to $15.01 and $15.00. Tap Split $30.01 among 2: back on Home the card folds away, Jordan gets the push, and the cost is on the event and in the Money tab.
3. On another event, tap Not this time: the card slides off to the left, then its space closes and Coming up glides up. It doesn't come back after closing the app, or on Sam's second phone.
4. On a third, have Jordan add a cost to the event first: Sam's card goes on its own.
5. An event where nobody else was Going offers nothing.

## Checks

- `flutter analyze`: no issues. `python3 scripts/check_all.py`: clean.
- The split, home, expense form, money, l10n, navigation, theme and docs tests pass; the screens hold at the smallest and largest phones at the largest text.
- **Goldens added:** `V2CostOffer`, `V2CostSplit`, light and dark. No existing golden changed.
- The card's leaving (`split_offer_leave_test.dart`) and the event's day in another zone (`split_offer_day_test.dart`) have their own tests.
