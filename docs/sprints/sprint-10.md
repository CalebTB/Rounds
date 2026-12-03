# Sprint 10 · Money

Dates: Dec 1 to Dec 2. Status: finished in code, waiting on Caleb. He still has the steps on real phones to run (`docs/sprints/sprint-10-phone-steps.md`).

- **Branch:** `sprint-10/money`, cut from `main` at 43732f5 (Sprint 9's phone fixes merged, PR 15). Its pull request is PR 16.
- **Live (Dec 2):** Caleb pushed the migration after a clean dry run, and a second dry run says live is up to date. The live security advisor shows nothing new. Caleb also redeployed `send-push`, which is now version 2 on live.

## What was built

The build ran in five stages:
1. **The schema,** first, with its access tests and `/rls-audit` (53b1f4d).
2. **A contract** set by the main agent (53b1f4d, bd27940): the models, the repository and its Supabase side, the providers, the amount words, the Money tab in `appTabs`, every money route, placeholder screens, the shared nudge state and the test fake.
3. **Four builders in parallel worktrees,** merged in turn:
   - **A:** the Money tab, the Expense screen, the shared balance row;
   - **B:** Add expense and its change mode, the pay links sheet, Pay links in setup;
   - **C:** Settle up, Owed to you, the pay links card, Motion 6;
   - **D:** the event page's Costs card, the past event's costs, the bell and pushes, Group settings' words.
4. **A fifth builder** on top of the merge: Home's Balances and a member's money parts. A test writer turned "Done when" into tests and phone steps alongside it.
5. **Design checks** on every screen, the fixes (b54d918), and a second check of the fixes.

- **The Money tab** (`lib/features/money_tab/`, the fourth tab, `/money`). Boards: `MvpMoney`, `MvpMoneyEmpty`, `MvpMoneySquare`, with Motions 6 and 16 on the tab's side.
  - One scrolling screen: the two totals (You owe, You're owed), You owe, Owed to you, then Activity.
  - **Balance rows** (`BalanceRow`, shared): the face, the name, the events, the amount, and Pay or Nudge. Pay opens Settle up and Nudge opens Owed to you; the row itself isn't a target (ListRow README).
  - **Activity:** every cost the signed-in person is in, newest first: the note on one line, "Event · $96", and a chip: Paid, "Sam owes $12", "4 owe $64" or "You owe $18". A row opens the Expense screen.
  - **States:** "No costs yet" with Add an expense, "All square" with Activity under it, a skeleton, couldn't load, pull down, the offline banner with Pay and Nudge off, live through Realtime.
  - **Motion:** totals and amounts roll (Motion 11). A new balance or cost unfolds (Motion 16). A paid row folds away, then the totals fold and All square unfolds with its tick and words (Motion 6). Reduce Motion crossfades, with no stagger.
- **The Expense screen** (`lib/features/expense/`, `/<tab>/expense/<id>`). Boards: `MvpExpense`, `MvpExpenseMine`.
  - The note, "Friendsgiving · Jordan paid", the amount, "Split evenly between 6 · $16.00 each", then Who's in: "Paid for it", Paid, or "Owes $16".
  - When you paid: Nudge on the rows still owing, opening Owed to you. While nobody else has paid, a pencil opens the change form; after, the board's "can't be changed or deleted any more".
  - Back reads where it goes: the event's title, Money, Owed to you, or the tab.
  - A deleted cost, or one you can no longer see, reads "Couldn't find this expense".
- **Add expense** (`lib/features/expense_form/`, `/new-expense`, rising with no tab bar). Boards: `MvpExpenseNew`, `MvpExpenseNewEmpty`, `MvpExpenseEvent`, with Motion 16.
  - The amount on the phone's own number keyboard, kept as whole cents. "What was it for?". The Event row and its "Which event?" sheet: the group's events with a day, upcoming and past, never cancelled or an open poll, with "This Saturday · 6 going" and "2 weeks ago · 4 went".
  - "Split evenly between": a tile for every active member, two to a row. Those going start picked, and so does the payer, who can be tapped out. The each-and-count line updates as people are tapped in and out.
  - Opened from an event, the event is filled in.
  - **Change mode** (`/edit-expense/<id>`): the same form filled in, "Change expense" and "Save changes", and a "Delete expense" row that asks first.
- **The pay links sheet** (`MvpExpensePayLinks`): on the first Add expense with no pay links saved, "How do friends pay you back?" with Venmo, Cash App and Zelle. "Save and add expense" or "Not now". Asked once per person on a phone.
- **Pay links in setup** (`lib/features/pay_links/`, `MvpPay`): step 2 of 3, between Your profile and Join or start, with Skip. The step dots now read 1, 2 and 3 of 3.
- **Settle up** (`lib/features/settle/`, `/<tab>/settle/<id>`). Boards: `MvpSettle`, `MvpSettleZelle`, `MvpSettlePaid`, with Motion 6.
  - "You owe Jordan $18", each unpaid share ("Cabin + groceries · Cabin weekend · $108 split 6 ways · $18"), then "Pay Jordan with" (the shared `PayLinksCard`): Venmo and Cash App Open with the amount filled in, Zelle Copy with the board's toast.
  - Mark as paid ("Marking as paid" with the loader if it's slow), then the Paid state: the two circles meet, the tick pops, "You and Jordan are all square", "$18 for Cabin weekend, marked paid just now. Jordan has been told.", Done and Undo.
  - With no pay links: "No pay links yet · Jordan can add them in their profile." Mark as paid still works.
- **Owed to you** (`/<tab>/owed/<id>`). Boards: `MvpOwed`, `MvpOwedNudged`. "Sam owes you $12", the shares, "Nudge Sam" (then "Nudged today" and the toast "Nudge sent to Sam"), Mark as paid with the same Paid state and Undo.
- **Home's Balances** (`MvpHome`, `MvpHomeOffline`): after Coming up, "Balances" with "Settle up" (to the Money tab), then up to three rows, "You owe Jordan · Cabin weekend · $18 · Pay" and "Sam owes you · Pizza night · $12 · Nudge". It folds away when the last one is paid.
- **A member's profile** (`MvpMember`, `MvpMemberNoPay`, `MvpMemberBlocked`): "Pay Jordan" with their links (no amount), and "Between you two" with the balance rows, or "All square · Nothing owed either way." Offline, the one-line banner says why the buttons are off.
- **The event page's Costs card** (`MvpEvent`, `MvpEventCancelled`): "Costs · Groceries $96 · your share $16", a line per cost, each opening its Expense screen. With no costs the card isn't there. **Add expense** is in the event's More menu.
- **The past event page** (`MvpEventPast`): "$64 spent", "Settled · all paid back" (or "$X still owed"), and a card per cost: "S'mores + firewood · Sam paid $64 · $8 each · Settled".
- **The bell:** rows for a new cost, a balance marked paid, and a nudge, with Pay on a nudge or new-cost row while you still owe that person. A balance marked paid gives the bell its dot only. The empty state is back to the board's "paybacks".
- **Words put back:** Remove and Leave (`MvpManageRemove`, `MvpManageLeave`): "Anything Tess owes or is owed stays on the books until it's settled."

## What was left out, and why

- **The entry's "Not yet":** changing your pay links from your own profile (Sprint 11).
- **The nudge row's "for Cabin weekend"** (`MvpInbox`): a nudge covers every event between two people, and its bell row keeps no event. It reads "Jordan nudged you about $18." Open question below.
- **The Events tab's Past list money line** (`MvpEventsPast`: "You owe $18", "all settled"): the entry doesn't list it.
- **`MvpHomeOffline`'s "Saved at 4:12 PM" banner:** Home keeps nothing on the phone yet (Sprint 1, decision 12).

## Schema changes

`supabase/migrations/20261202053619_create_money.sql`:
- **`expenses`** (`id`, `event_id` deleted with its event, `payer_id`, `amount_cents` above 0, `note`, `created_at`) and **`expense_shares`** (`expense_id`, `user_id`, `amount_cents`, `paid_at`, `marked_by`; key `expense_id, user_id`). Read by active members of the event's group; never written directly; both in Realtime.
- **`profiles`** gains `venmo`, `cashapp`, `zelle`, read by group-mates, written only by `set_pay_links`.
- **Functions the phone calls:** `add_expense` (the phone's id; a retry returns the first row), `update_expense`, `delete_expense`, `mark_paid(person_id, direction)`, `undo_mark_paid(person_id, direction, paid_at)`, `send_balance_nudge`, `set_pay_links`, and the reads `money_balances`, `balance_items`, `money_activity`, `expense_people` (owner-run, so someone who left is still named).
- **Inside:** `share_expense` (the split: floor each, the leftover cents on the payer's row when the payer is in; the payer's row born paid) and `refuse_delete_while_owed` (a trigger: an event with unpaid shares can't be deleted).
- **Notification kinds:** `expense_new` (to everyone in but the payer), `balance_paid` (to the other side; no event), `balance_nudge` (no event). `send-push` blocks only the nudge when `balance_reminders` is off.
- **`app_config`:** `expense_amount_max_cents` 1000000, `expense_note_max_length` 60, `pay_link_max_length` 100.
- **New errors:** RD031 `expense_not_found`, RD032 `expense_id_taken`, RD033 `not_payer`, RD034 `share_paid`, RD035 `nobody_to_split_with`, RD036 `nothing_to_mark`, RD037 `nothing_to_undo`, RD038 `unpaid_shares`. The next free code is RD039.
- **Tests:** `money_access_test.sql` (68), `money_expenses_test.sql` (80), `money_settle_test.sql` (64), `pay_links_test.sql` (27), `money_search_path_test.sql` (10).
- **`send-push`** (changed twice, never run: Deno isn't installed): the three kinds' words and switches, and the claim now reads `actor_id`, so a push carries `expense_id` for a new cost and `actor_id` for a nudge.

## Decisions made along the way

**Approved by Caleb before the build (Dec 1):**
1. Pay links in setup as step 2 of 3; people who join from an invite skip it and get the Add expense sheet.
2. `profiles.venmo`, `cashapp`, `zelle`, read only by group-mates.
3. A cost goes on any event of the group with a day, past ones included; never a cancelled event or an open poll. Costs on an event stay after a cancel until settled.
4. Three pushes: a new cost to everyone in, marked paid to the other side, and the nudge. Undo takes back the bell row and sends nothing more.
5. The nudge is `nudges` kind `balance` with no event: once a day per pair.
6. Split tiles: every active member, those going start picked, the payer starts picked and can be tapped out.
7. Venmo and Cash App open as web links through `LinkOpener`; Zelle copies.
8. Limits in `app_config`: $10,000 a cost, and a cap on "What was it for?".
9. Activity is the costs the person is in, newest first.
10. The delete guard is a trigger, since events have no delete today.

**Made while building, each Caleb's to keep or change:**

*Server*
11. Venmo and Cash App names take letters, digits, `-` and `_` only, so they are safe in a link. One length cap for all three.
12. A cost on a cancelled event can still be changed or deleted, but nothing can be added to or moved to one.
13. When the payer is out of the split, the leftover cents are charged to nobody. A share under 1 cent is refused.
14. Changing a cost deletes the unread new-cost bell rows of anyone taken out; those still in keep their old amount. Nobody is told of a change.
15. Undo finds the shares by person, direction and the exact moment they were marked, with no time limit.
16. The push words: "{name} paid you back", "You owe {name} {amount}. Pay them back when you can." and the new-cost line. **Caleb's eye needed.**

*Money tab and Expense*
17. Several people owing on one cost: "4 owe $64" (Motion 16's script).
18. All square arrives by folding the totals and unfolding the card in their place; opened already square, it is simply there.
19. Activity's second line wraps in full, so the amount is never cut at the largest text; the note keeps to one line.
20. Who's in order: payer, you, those who paid, those who owe. A payer who left themselves out isn't listed, but "· Jordan paid" names them.
21. The payer before anyone pays: a pencil in the top bar, and "Only you can change this expense, and only until someone pays their share."
22. "Two friends have paid" is spelled out for one and two; three or more read "3 friends have paid".
23. The totals cards are drawn with tokens, not `AppCard`: the board's padding matches no card kind.

*Add expense and pay links*
24. Change mode: "Change expense", "Save changes", a "Delete expense" row that asks first (Delete / Keep it), then an "Expense deleted" toast. Changing the event resets who is in.
25. Cancel closes the form without asking.
26. Add also needs someone besides the payer in; the line says "Pick at least one friend to split it with." (the server refuses it too, RD035).
27. The pay links sheet is asked once per person per phone, only when their links are known to be empty; closing it with its close button adds nothing.
28. Both sheets have a close button, by house rule, where the boards draw none.
29. The event sheet's words: "This/Next {weekday}" by the phone's first day of the week; past events "Yesterday", "n days ago", "Last week", "n weeks ago", "Last month", then the date.
30. Continue on Pay links with nothing filled in saves nothing, the same as Skip.

*Settle up and Owed to you*
31. "All square" only when nothing is owed either way; otherwise "You don't owe Jordan anything now".
32. Several events in the Paid line: "A and B", then "3 events". Owed to you's: "$12 from Sam for Pizza night, marked paid just now. Sam has been told."
33. Nothing left to pay (marked elsewhere): the tick with Done and no Undo, "Nothing left to pay Jordan. It was marked paid already."
34. The caption follows the links given: the board's sentence for Venmo and Cash App, one for only one of them, one for only Zelle, and "Pay Jordan your own way…" for none.
35. The Venmo note for several shares joins each note once with ", ".
36. Mark as paid shows its loader only after 300 ms; repeat taps are ignored.
37. A refused second nudge just reads "Nudged today", with no toast.
38. Off offline: Mark as paid, Nudge, Open, Copy and Undo.
39. Cost and pay-link rows wrap rather than end in "…" (a Zelle email must read in full). Against the ListRow README: **Caleb's call.**
40. The offline banner is capped at a third of the screen and scrolls inside, as chat's is (reusing `chatNoticesMaxShare`).

*Home, the member profile, the event page and the bell*
41. Home shows at most three balance rows, You owe first; "Settle up" leads to the rest. The money read isn't part of Home's first load: Balances unfolds once it lands, and a failed read leaves it out.
42. With every event over but money owed, Home shows "No plans yet" with Balances under it.
43. On a member's profile the money reads are part of its first load. A blocked member's money parts show as `MvpMemberBlocked` draws them.
44. Add expense lives in the event's More menu for the host and members (Edit event, Add to calendar, Add expense, Cancel for the host). A poll's More stays Cancel only. A cost on a past event is added from the Money tab.
45. The Costs card: one line per cost, newest first, each its own target; no card while loading, on failure, or with no costs.
46. The past event's third figure: "Settled · all paid back", or "$X still owed" until then. A payer who left reads "Someone paid…".
47. Pay on a bell row: on a nudge row and a new-cost row while you still owe that person.
48. Where rows and push taps open: a new cost, its Expense screen on Home; a balance marked paid, the Money tab; a nudge, Settle up on Home. Before `send-push` was redeployed (Dec 2), a new-cost push opened its event and a nudge the Money tab.
49. `PushKind.needsYou` decides whether the bell rings: a balance marked paid gets the dot only.

*From the design check (b54d918)*
50. Nudge in any list (Money tab, Home, a member's profile, the Expense screen) opens Owed to you, as the boards link it; only Owed to you's "Nudge Sam" sends. A Nudged button still opens it, since Mark as paid lives there.
51. Owed to you is also registered in the Events tab, as the Expense screen opens there.
52. The 24-hour nudge window is one value, `NudgeTiming.onceIn`.
53. The offline banner strip is shared (`OfflineStrip`).

## Names added or changed

All in `docs/names.json`:
- **Tab:** Money (it was listed and is now in `appTabs`).
- **Tables:** `expenses`, `expense_shares`.
- **Server functions:** `share_expense`, `set_pay_links`, `add_expense`, `update_expense`, `delete_expense`, `mark_paid`, `undo_mark_paid`, `send_balance_nudge`, `money_balances`, `balance_items`, `money_activity`, `expense_people`.
- **Notification kinds:** `expense_new`, `balance_paid`, `balance_nudge`.
- **App:** `MoneyRepository`, `BalanceRow`, `PayLinksCard`, `MoneyNudgeLink`, `MoneyWords`, `MoneyLimits`, `OfflineStrip`, `UnfoldingList`, `HeldUnfold`, `TileNameRoom`, `NudgeTiming`, `DateTileState.raised`, `AppTextField`'s `leading`, `AppTopBar.steps`' Skip, `NudgeButton`'s `opens`.
- **Routes:** `/money`, `/new-expense`, `/edit-expense/<id>`, `/<tab>/expense/<id>`, `/<tab>/settle/<id>`, `/<tab>/owed/<id>`, `/profile/pay-links` (Join or start now sits under it).

## Known bugs and rough edges

- **`send-push` has never run** with Sprint 10's changes: Deno isn't installed here and CI doesn't run it (Sprint 6's open question). It is redeployed on live (version 2, Dec 2) but hasn't been called yet. The first money push in the phone steps is its first run.
- **Fixed during the sprint:** the Money tab's and the Expense screen's two side-by-side reads threw a wrapped error, so a failed read would have shown a raw error (e8ecb26). The local-stack test found it.
- **Fixed on the simulator (Dec 2):** at the normal text size, a balance row with Nudge put its amount and Nudge under the name, on Home, the Money tab and a member's profile. The list Nudge held room for "Nudged", so the two took over half the row. It is now only as wide as its word, as the boards draw it, and `home_balances_sizes_test.dart` checks that both sit beside the words on an everyday phone.
- **Two unused parameters** on `ExpenseAmountField` (`focusNode`, `enabled`) and the string `moneyTabNudgeSettled`: for `/prune`.
- **Not tested:** two phones marking or changing the same cost at once (the server takes row and pair locks); Realtime actually delivering money changes; Venmo reading `+` in its note as a space.
- **The fade in Motion 16** uses `easeSettle`, where the board draws a plain ease that has no token.
- **The host's More menu** scrolls at the largest text on the smallest phone, now it has four tiles; its size test checks every tile scrolls fully into view and can be tapped.

## Done-when checks

| Done when | How it was checked | Result |
| --- | --- | --- |
| $10 split three ways adds up to exactly $10, with the extra cent on the payer | `money_expenses_test.sql`; `expense_form_logic_test.dart`; `money_local_stack_test.dart` line 1 (334 / 333 / 333, Sam's share born paid) | Passed |
| Pay opens Venmo and Cash App with the person and the amount, on real phones. Zelle copies | `settle_screen_test.dart` checks the links and the copied handle. The apps opening: phone step 1 | Screen passed. **Phones not run** |
| Either side marks it paid, the other gets the push, and Undo puts it back | `money_settle_test.sql`; `test/features/settle/`; local-stack line 2 (the `balance_paid` row, Undo removing it, both ways) | Passed. **The push on a phone not run** (step 2) |
| A second nudge on the same day is refused by the server | `money_settle_test.sql`; local-stack line 3 (`nudgeTooSoon`, no extra row) | Passed |
| Paying the last thing you owe ends on All square | `settle_screen_test.dart`, `money_screen_test.dart`; local-stack line 4 | Passed. **Phones not run** (step 4) |
| Nobody outside the group can read a cost or a share | `money_access_test.sql` (all seven, a left and a removed member, signed out); local-stack line 5; `/rls-audit` | Passed |
| Offline, Pay and Nudge can't be tapped | Widget tests on the Money tab, Home, the member profile, Settle up, Owed to you and the Expense screen | Passed. **Phones not run** (step 5) |

## Checks, Dec 2

- **Database:** `supabase test db` after a reset: 61 files, 2,597 tests (249 new), pass. `db lint` and the local security advisors clean. `/rls-audit`: all six checks pass.
- **Local stack:** `money_local_stack_test.dart`: 6 passed, after a reset.
- **Flutter:** the whole suite but `system_tz`, after the design-check fixes: 4,426 passed, 20 skipped (the local-stack files and the earlier skips). Each builder also ran its own tests.
- **Checks:** `flutter analyze` and `scripts/check_all.py` (names, references, Dart rules, release guards, push words) clean.
- **Design checks:** four reviewers over every screen. Three must-fixes, all on the Money tab's side: Nudge in a list sending instead of opening Owed to you, whole balance rows tappable, Activity's note on two lines. Fixed with ten should-fixes (b54d918) and checked again: no must-fix.
- **Live (Dec 2):** the dry run would push only this sprint's migration. After Caleb's push, a second dry run says live is up to date. The live security advisor shows nothing new. `send-push` is version 2.
- **Not run:** real phones, a real push, `send-push` under Deno.

## Where the next sprint picks up

Sprint 11 · You:

1. **Your profile and its Edit form,** with pay links (`set_pay_links` is there; Add expense's sheet and Pay links in setup share `PayLinksFields`).
2. **Settings:** the four switches. Balance reminders is `profiles.birthday_reminders`' twin for money: check `notification_prefs` and `send-push`'s `balance_reminders`.
3. **Sign out and delete account:** clear the chat outbox and copies, and the pay links ask (`PayLinksAskStore`); a deleted person's shares stay on the books.
