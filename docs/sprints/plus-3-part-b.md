# Plus 3 · Part B · The offer, the split screen and the renewal card

Built Dec 28, 2026 on `plus-3/split`, own pull request into `dev`. From `docs/sprints/plus-plan.md`, `plus-3` Part B.

The close folds this note into `docs/sprints/plus-3.md`.

## What was built

It fills the four empty spots Part G left in `lib/features/pass_split/`.

- **The split screen** (`V2PlusSplit`, `V2PlusSplitLeftOut`, `V2PlusSplitUneven`, `V2PlusSplitOne`, `V2PlusSplitFailed`, `V2PlusSplitLarge`; Motion 70): what Apple charged, everyone as a tile, a tap leaves someone out, "Change the shares" types one amount and evens out the rest, "Make it even" goes back. `openPassSplit` raises it.
- **`PassSplitOffer`** for the thank-you (`V2PlusThanksSplit`, `V2PlusThanksDone`).
- **`PassSplitRow`** for the pass page (`V2PlusPassSplit`, `V2PlusPassShares`). Split, it opens the cost in the Money tab.
- **`PassSplitAsksSlot`** on Home (`V2PlusRenewAsk`; Motion 71's second half). It is on Home already, so this is the piece that shows now. The server lists only charges in groups that have Rounds+ now, so Home doesn't read the group's limits for it. It is read again when Rounds comes back to the front and when the day turns, as the split offers are.
- **`PassCostMenu`** for the opened cost: "Change the split" and "Undo the split" (Decided 32).
- The page under the split screen changes only once the screen is all the way down (Caleb's pick on Motion 70).

## What was left out, and why

- The board shots of `V2PlusThanksSplit`, `V2PlusThanksDone`, `V2PlusPassSplit` and `V2PlusPassShares`: they need `plus-1`'s pages, so the close makes them, as the plan says. Their spots are tested on a page of their own.
- The first cost's payment links sheet, which an event's first cost opens. The plan doesn't list it.

## Schema changes

None.

## Decisions made along the way

All default, waiting on Caleb.

- **B1 · The odd cents.** They go to the buyer. Once the buyer's own amount is typed, the first others take a cent each.
- **B2 · Typing more than one amount.** The newest stays. When what is left can't give everyone else a cent, the amount typed longest ago evens out again. The most one person can have leaves a cent for each of the others. Clearing an amount makes it even again.
- **B3 · The buyer is always in,** since they paid. Leaving people out happens on the tiles, and the list with amounts has only those who are in.
- **B4 · Nothing closes mid-send.** Cancel and back wait until the server answers or 10 seconds pass.
- **B5 · Change the split** takes the old split back and makes a new one, since the server has no call that edits one. If the second half fails, Retry sends only that. Cancelling then leaves the cost unsplit, and the pass page has its row again.
- **B6 · After Change or Undo the opened cost closes,** because that cost is gone: a new split is a new cost.
- **B7 · The pencil** opens a sheet with Change and Undo. No board draws it. Undo doesn't ask again.
- **B8 · Not this time on the thank-you only folds the card.** Home's tells the server, and if that fails the card comes back with "Couldn't close it." and Retry.
- **B9 · With nobody else in the group** the offer, the row and Home's card don't show.
- **B10 · With nobody of last time still in the group,** a renewal starts with everyone in.
- **B11 · The small line on the card** reads "renewed today", "renewed yesterday" or "renewed Nov 26", by the phone's own days.
- **B12 · An uneven split's receipt** reads "Split among 7 · It's in everyone's Money tab.", without "each". Once everyone has paid back, the row drops what is left.
- **B13 · Words no board has:** "This can't be split anymore." (refunded, or its year is over), "Someone left the group. Check who's in.", "Someone paid already, so the split stays.", "Couldn't undo the split."
- **B14 · A failed split's toast has Retry,** as every problem toast in the app does. The board shows the words alone.

## Names added or changed

None in `docs/names.json`.

## For the other parts

- **`plus-1` Join:** the offer and the row take only the group's id and no room until there is something to show. The offer has no space of its own around it.
- **M:** put `PassCostMenu(expenseId: …)` in the opened cost's top bar `actions`. It closes the page it is on after Change and Undo, takes no room for anyone else or for an event's cost, and asks the server once which group a cost is for. The pass page's row opens `AppRoutes.expenseOn(AppRoutes.money, id)`.
- **Close:** `passSplitUpProvider` holds what the page underneath shows while the screen is up. `FakePassSplitRepository` and `world.passSplits` (`test/board_shots/board_world.dart`) are ready for the four shots.
- Outside what it owns: one line in `lib/core/theme/theme.dart`, five sentences in `test/l10n/rounds_plus_words_test.dart`, and `passSplits` in `test/support/app_harness.dart` and `board_world.dart`. `test/features/pass_split/empty_spots_test.dart`, which held the spots empty until this part, now checks they are empty for a member.

## Known bugs and rough edges

- Until M is merged, the row on the pass page opens a cost Money can't draw yet. The row isn't on a page before `plus-1`'s Join.
- **Don't split a Rounds+ cost on staging until PR 203 (Photos 2) is merged.** Its first migration would stop on the split's notification.
- Amounts show with a dollar sign whatever the store's currency is, as Money does.

## Done-when checks

- **A buyer splits a yearly test charge among four, and the server holds four shares that add up:** passed, on the local stack through the app's own repository (`test/local_stack/pass_split_local_stack_test.dart`).
- **Leaving people out and uneven shares add up to the cent:** passed, there and in `pass_shares_test.dart`.
- **A second test charge shows one card on Home and "Not this time" ends it:** passed, the server half on the local stack and the card in `pass_split_home_test.dart`.
- **A member never sees any of it:** passed, on the local stack and in `empty_spots_test.dart`.
- **Largest text on a small phone:** passed, at 320, 375 and 430 wide.

## Phone steps

On a build with the local stack, not staging until PR 203 is merged.

1. Turn on the switch: `update app_config set value = 'true' where key = 'plus_test_switch'`. Then, signed in as Sam, turn The Usuals' test pass on twice: `select public.set_test_plus('<group id>', 'active')`. The second is the renewal.
2. Open Home as Sam. A card reads "Rounds+ · renewed today" and "Split it again?".
3. Tap Split it. The screen rises from the bottom with $24.99 and everyone in.
4. Tap two people. They fade to "Not in" and every other share changes in place.
5. Tap "Change the shares", type 10 for one person, and watch the rest even out. Tap "Make it even".
6. Turn on airplane mode and tap Split. "Couldn't split it. Try again." shows and nothing else changes. Turn it off and tap Retry.
7. The screen goes down, and only then does the card fold away.
8. Turn the test pass on once more and tap "Not this time". The card slides off and stays gone after reopening the app.
9. Sign in as Jordan. Home has no card.

## Checks

- `check_all`: clean. `flutter analyze`: no issues.
- The split's own tests, Home, the event split, Rounds+ and the words: passed. Every board shot: passed, with 14 new goldens and none changed.
- `test/local_stack/pass_split_local_stack_test.dart`: 4 of 4 passed on Dec 28, 2026. A plain `flutter test` skips it.
- No migration, so the database tests weren't run again. The whole app suite runs on the pull request.
