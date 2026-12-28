# plus-1 · Part B · The Buy screen and thank-you

Built Dec 28, 2026 on `plus-1/buy`, with no pull request of its own: the Join (`plus-1/pass`) brings it into `dev` with Part C. From `docs/sprints/plus-plan.md`, plus-1 Part B.

## What was built

- The Buy screen for one group, in every state its boards draw: `V2PlusBuy`, `V2PlusBuyMonthly`, `V2PlusBuying`, `V2PlusBuyFailed`, `V2PlusBuySlow`, `V2PlusBuyPending`, `V2PlusTaken`, `V2PlusRestoreNone`, `V2PlusBuyAgain`, `V2PlusDroidBuy`, `V2PlusBuyLarge` and `V2PlusBuyLargeEnd`, light and dark.
- Two states with no board: asking for the prices, and Apple out of reach (Decided 15).
- The thank-you it turns into (`V2PlusThanks`), with the faces, the confetti, the empty spot for the split offer, good first things and Done.
- Restore, which closes the screen with "Rounds+ is back on for The Usuals." on the page under it (`V2PlusRestored`).
- Motion 66 (opening, picking a plan, pulled down) and Motion 67 (buying, then the thank-you), with Reduce Motion.

## What was left out, and why

- "Pick a theme" in good first things: Decided 19 gives it to the Join, now that the theme picker is in `dev`.
- Goldens and `docs/built-boards.json`: the Join adds them.

## Schema changes

None.

## Decisions made along the way

All are defaults, waiting on Caleb.

- **B1.** The ten seconds before "You've paid, and it's on its way" start when Apple's sheet has gone.
- **B2.** While Apple is asked for the prices, the plans show with quiet blocks for prices and the button says "Getting the prices".
- **B3.** Our server out of reach reads the same as Apple out of reach: "Couldn't reach the App Store." with Try again.
- **B4.** A buyer with no product left (nine groups paid for) reads "That didn't go through. You weren't charged." with Close.
- **B5.** Restore dims while it asks. Ten seconds with nothing for this group says "No Rounds+ found on this Apple account." Someone who has just paid is never told that.
- **B6.** If a friend buys while the screen is open, it says who has it. If the friend's turns on just as this person paid, it stays at "You've paid" with the help email, never "nothing to pay".
- **B7.** Who has it reads "a minute ago" for two minutes, then "today", then "on Nov 15".
- **B8.** Groups of one or two get their own sentences, such as "One of you pays, both of The Usuals get it."
- **B9.** A phone too short for the whole screen scrolls with the button pinned. The photos go on phones shorter than 700 points and at text over 1.3 times the default, so the plans come sooner.
- **B10.** With no good first thing that leads somewhere, its heading goes too.
- **B11.** Pulled down 90 points, or flicked, the screen closes. Short of that it goes back up.
- **B12.** While it is being turned on, Restore keeps its full strength, as `V2PlusBuying` draws it, and takes no tap.

## Names added or changed

None in `docs/names.json`. In code: `BuyOutcome`, `buyControllerProvider`, `PlusBuyAmounts`, `PlusBuyTiming`, and strings that start with `plusBuy`.

## For the other parts

**For the Join**

- Open it with `context.push<BuyOutcome>(AppRoutes.plusBuy(groupId))`. It gives back `bought`, `restored` or `nothing`; the phone's own back gives null, which means nothing. Part C's row plays Motion 68 on the first two.
- Motion 66 draws the screen rising and leaving on Settle. `lib/core/navigation/rise_page.dart` moves on `easeGlide` for every page that uses it, and Part B leaves that file alone. Give `risePage` a curve for this route only.
- Add "Pick a theme" to `lib/features/plus/buy/thanks_first_things.dart`, for the group's owner.
- Merge Part S before a release. Until then an iPhone release build has no store, so the screen would say "Buy on an iPhone for now" there.
- `test/features/plus/buy/buy_test_kit.dart` opens the screen in any state, for the goldens.

**For plus-3 Part B:** the thank-you measures its content's own height, so `PassSplitOffer` can't have a `LayoutBuilder` in it.

**For Part S:** `buy` and `restore` complete once Apple's sheet has gone. Part S has said its store works that way.

## Known bugs and rough edges

- The rise curve above.
- The thank-you's list has the app's shared list corners (`radius-md`), where the board draws `radius-lg`.

## Done-when checks

- Line 6, buying and the thank-you: passed in widget tests with the fake store, and from the plan to the thank-you with the stand-in store. Not run on a phone.
- Line 8, everyone else and the ways it can go wrong: passed in widget tests for this part's screens.
- Line 9, light and dark, small phone and largest text, Reduce Motion: passed in widget tests, 11 states on three phones at three text sizes.

A real purchase, Restore, Ask to Buy and Apple's own prices wait on Apple's agreement and Part S.

## Phone steps

For the Join, on an iPhone simulator with a debug build and the test switch on:

1. Sign in as Sam and open the Buy screen for The Usuals by its address. The photos fan out as it comes up.
2. Tap Monthly, then Yearly. The ring, the button and the small print follow.
3. Pull the screen down a little and let go: it goes back up. Pull it further: it closes.
4. Open it again and tap "Get Rounds+ for $24.99 a year". The plum grows, the confetti falls, the faces pop in, and a real phone taps once.
5. Tap Done. You are back where you opened it.
6. Turn on Reduce Motion and do step 4 again in another group: one fade, with everything already in place.

## Checks

On the branch with `dev` as of Dec 28 merged in (pull requests 196 and 197, and the themes): `check_all` clean, `flutter analyze` clean, and 207 tests passed: all of Rounds+ (`test/features/plus`), the strings and the Rounds+ words list (`test/l10n`), and the Rounds+ routes. A fresh-eyes check against the boards found the rise curve and four small things, which are fixed. No database tests: nothing there changed. The full suite was not run here; it runs on GitHub with the Join's pull request.
