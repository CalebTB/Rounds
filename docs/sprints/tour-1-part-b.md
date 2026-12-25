# Tour piece 1 · Part B · The tip and the tour

Built Dec 17, 2026 on `tour-1/stops`, from `docs/sprints/tour-1-plan.md`, Part B, on the groundwork's head (`03bacd1`). No pull request of its own: the join (`tour-1/tour`) merges it with Parts A, C, D and E and opens "Tour 1 · The tour" into `dev`.

The close folds this note into `docs/sprints/tour-1.md`.

## What was built

Nothing in the app calls it yet: Part C's Show me and Part A's Settings row do. No existing golden changes.

- **The `Tip` component,** `lib/core/widgets/tip/`, exported from `widgets.dart` (`tip_layer.dart`, `tip_step.dart`, `tip_words.dart`):
  - `TipLayer`, driven by a `TipLayerController` (`enter`, `glide`, `leave`): the dim over the whole screen (`scrim`, no blur) with one clear spot, the `coral` ring on its `coral-tint` halo, and the bubble. Taps on the dim and the spot do nothing, and a screen reader hears nothing under it (`BlockSemantics`).
  - `TipStep`: the control, its own corner, the title, line, place and count. Its `spot` leaves `space-1` round the control, the corners the control's plus that room, at most half the shorter side, so a round control gets a circle.
  - `TipPlace`: the side with more room, 18 from the spot (`TourAmounts.tipGap`), the screen less `space-4` each side, the pointer aimed at the control's middle and kept `radius-lg` from the bubble's corners.
  - `TipBubble`: `raised`, `radius-lg`, the `outline` edge, `shadow-float`, padded `space-4`, with the pointer (`TourAmounts.pointer*`). Inside, `TipFit` picks the face by fit in the same frame: at rest the title, line, dots (What's new's `WindowDots`), Skip and Next in a row (Done and no Skip on the last); when the row is too wide or the words too tall, the dots centred, Next over Skip at full width (`button-lg` tall at least) and the words scrolling in up to all the room on that side (V2TourLarge).
  - Motion 48 in the layer: an entrance pops the ring (`duration-base`, `ease-pop`, from `TourAmounts.ringPopFrom`) and rises the bubble `space-2` (`duration-base`, `ease-settle`) as the dim fades in (`duration-fast`); `glide` moves the spot and its ring to the next control (`duration-base`, `ease-glide`), the bubble fading out (`duration-fast`) and rising back in beside it; `leave` fades all three out (`duration-fast`). With Reduce Motion each is the fast crossfade, and a glide is the ring and bubble fading out and back in place.
- **The tour,** `lib/features/tour/run/`, and `TourRunner.start` filled in (`tour_runner.dart`):
  - `start` counts the stops that show from its `context` at the call (each stop's `showsWhen` with the `ProviderScope`'s `read`, and `onlyOn` against `defaultTargetPlatform`), asserts `overLimits` is empty, and with none shows nothing. Otherwise it pushes `TourRoute` (a `PopupRoute` on the root navigator, so the dim covers the tab bar, coming and going at once) and completes once the tour has ended.
  - `TourPlayer` walks the stops: it switches to a stop's tab when another is showing (fading the tip out first), finds its control with `TourAnchors.find`, scrolls it into view with `Scrollable.ensureVisible` (`duration-base`, `ease-glide`) when it isn't wholly inside its list, then shows the tip. A stop whose control isn't there is dropped and the count drops by one. Next on the same tab glides; Skip, Done and Android's back gesture (`PopScope` on the route) fade everything out and end it where it is. Each stop is announced to a screen reader as "Tip 2 of 9. Title. Line."
  - `TourStage` is the tabs the tour walks; `ShellTourStage.of(context)` reads the router's location and the shell's `TabSwitch` at the call, and switches through `TabSwitch.open(path, toRoot: true)`, so the tab bar's own crossfade and bounce play (Motion 9).
  - `tourSpotCorner` gives each anchor's corner (below, B1).
- **`TourAmounts.ringPopFrom`** (1.15, MotionTourStops' `tPopA`), the one amount added to G's file.

## What was left out, and why

- **The board goldens.** The plan makes the twelve boards' goldens once, at the join, over Sam's full group (Decided 15). Part B tests on sample stops of its own.
- **Opening the tour.** Show me (Part C) and the Settings row (Part A) call `TourRunner.start`.

## Schema changes

None.

## Decisions made along the way

- **B1** (default): **each anchor's corner is a switch in `lib/features/tour/run/tour_spot_corner.dart`,** since `TourAnchor` says where a control is but not its shape. Pills for the group selector, the bell and New event; `radius-md` for Coming up's answers (the board's spot is 20); `radius-lg` for the crew chat card and Circles (24); `radius-sm` for a tab bar item, which has no shape, so its spot is the boards' `radius-md`. A new `TourAnchorId` won't build until it has a corner, which makes adding a stop one more line. If Part D wraps a control other than the one the boards ring (Reply: the answers' group, 334 × 44), its corner may need changing at the join.
- **B2** (default): **the large face keeps to its words when they fit.** At a text size where the row of buttons is too wide but the words fit, the buttons stack and the bubble is as tall as its words; only when the words are taller than the room does it take all of it and scroll, as V2TourLarge draws. The plan's "decided by fit" either way.
- **B3** (default): **the tip is 18 from the spot's edge** (`TourAmounts.tipGap`), for every stop. The boards put every top bar tip at 116; the group selector's spot is 4 taller than New event's, so its tip is at 120. One rule rather than a special case for one control.
- **B4** (default): **focus moves to each tip by announcement.** Flutter can't move a screen reader's focus to a node, so each stop is announced ("Tip 2 of 9. Title. Line.") as it lands, and the bubble reads the same when touched. The phone steps check it with VoiceOver and TalkBack.
- **B5** (default): **a tab switch lands on the tab's root** (`toRoot: true`), as See all does, since the tour only points at a tab's first screen (Decided 13).
- **B6** (default): **a control that isn't built isn't on screen.** A stop far down a long list whose row the list hasn't built yet is skipped like a missing one; a built row below the screen is scrolled in.
- **B7** (default): **the offer's first stop waits for the dim** (`enter(dimFirst: true)`), as Motion 47 says ("as the dim comes in, then the first spot's ring pops in"); from Settings the dim and the first stop fade in together (Motion 48's notes); after a tab switch they come in together, as MotionTourStops plays.

## Names added or changed

No tables or server functions, so `docs/names.json` doesn't change.

## For the join

- **One filter.** Part A added `tourStopsProvider` and `stopsThatShow` (`lib/features/tour/memory/tour_offer_rule.dart`). `TourRunner` has its own private copy of the same rule and takes its stops in its constructor (`const TourRunner({stops = tourStops, stageOf = ShellTourStage.of})`), since A's file isn't on this branch. At the join, point `tourRunnerProvider` at `TourRunner(stops: ref.read(tourStopsProvider))` and have `start` call A's `stopsThatShow`, then delete `_stopsThatShow`.
- **Calling it.** `start(context, from:)` reads everything at the call, so `context` must be mounted then and inside the tabs (under `TabSwitch`): Home's context (C), or the branch navigator's (A, agreed with A's thread). It switches to each stop's tab itself.
- **`widgets.dart`:** three lines added after `terms_line.dart`. Keep both sides if C adds Window lines.
- **Board goldens:** the stop boards and V2TourLarge come from a real run over Sam's group: start the runner, `pumpAndSettle`, press Next to the stop. The hidden face inside `TipFit` is built but not painted, so finders want `.hitTestable()`.

## Known bugs and rough edges

- In widget tests the test font's square letters make the row at rest about 328 wide, more than a 390 phone's 326, so on that phone the tests see the stacked face. With the app's fonts (and the goldens' Roboto) the row fits. The tip tests use a large phone where they check the face at rest.
- `ShellTourStage` against the real shell is tested at the join, with the real stops; here the runner's tests use a stage of their own.

## Done-when checks

On sample stops (`test/features/tour/tour_sample.dart`: two in a top bar, one never on screen, one low on Home, one on the tab bar, one below the end of the Crew list, one that doesn't show and one for another phone):

- **8 (stops):** the dim, the spot 4 round the control with the ring, the tip on the side with more room 18 from the spot with its pointer at the control's middle, the title, line, dots, Skip and Next, and Done with no Skip on the last; light and dark. `tour_runner_test.dart`, `tip_test.dart`.
- **9:** tabs switched by the tour, a control scrolled into view, a missing control skipped with the dots dropping by one, the count only what shows.
- **10:** taps on the dim and the spot do nothing; Skip, Done and Android's back gesture end it where it is.
- **11:** at the largest text on a 375 × 667 phone the bubble fills the room below the control, Next over Skip at full width, the words scrolling, nothing overflowing (V2TourLarge's place: 86 to 651).
- **12 (stops):** from the offer the dim comes first, then the ring pops and the tip rises; from Settings it all fades in; Next glides; Reduce Motion crossfades with no glide, pop or rise.
- **13 (stops):** a screen reader hears "Tip 1 of 6", the title and the line, then Skip and Next; nothing under the dim.

## Phone steps

None for this part alone; the close's phone steps cover the tour.

## Checks

On this branch, with Flutter 3.50.3:

- `python3 scripts/check_all.py`: clean.
- `flutter analyze`: no issues.
- `flutter test test/features/tour test/core/widgets/tip_test.dart test/core/widgets/window_test.dart test/core/after_home test/features/whats_new`: all passed (139).
- No pull request, so no CI here; the join's pull request runs the full suite on GitHub.
