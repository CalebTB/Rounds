# What's new piece 1 · Part B · The deck

Built Dec 16, 2026 on `whats-new-1/deck`, from `docs/sprints/whats-new-1-plan.md`, Part B, on Part G's `eaf7c99`. No pull request of its own: it joins with Parts A and C on `whats-new-1/preview`.

The close folds this note into `docs/sprints/whats-new-1.md`.

## What was built

- **The Window component,** `lib/core/widgets/window/`, exported from `widgets.dart` (Appendix A, `design/system/components/Window/`):
  - `AppWindow`: the panel, `surface`, `radius-xl`, `shadow-float` and the 1px `outline` edge, padded `space-4`.
  - `WindowBackdrop`: the app blurred (20) under a veil of `bg` at 70%, the same in light and dark. A tap on it closes.
  - `WindowHeading`: the overline with its icon in `coral-ink`, the `title-1` (a header for screen readers), and the close button.
  - `WindowDots`: the current window a `plum` pill `space-6` wide, the rest `text-subtle` dots; the pill stretches in `duration-fast` on `ease-settle`.
  - `WindowDeck`: the windows in a row. The neighbours peek in at 94% and 70%, a `space-3` gap away; every window is the tallest one's height (a hidden window holding every card sizes the deck, as the board's hidden grid does), with the words at the top and the space at the bottom. Changing the index slides one window over in `duration-base` on `ease-glide` as the next grows to full size; a sideways swipe follows the finger and finishes with the same glide.
  - `WindowFrame` and `WindowFit`: the heading, the body and the footer, centred; the rise and the drop; the swipe down; and the layout at large text sizes (below).
  - `showAppWindow` and `AppWindowRoute`: the route on the root navigator, a dialog named by its label, rising in `duration-base` and leaving in `duration-fast`, with Android's back gesture.
- **The deck,** `lib/features/whats_new/deck/`: `WhatsNewDeck` (the overline "WHAT'S NEW IN 1.6", "What's new", the X; one window per card that shows on this phone, then Also new when the release has lines; the dots; Next, then Done), `WhatsNewCardView` (picture, title, line, where) and `WhatsNewAlsoView` (Also new's list).
- **`WhatsNewOpener.open`** fills G's stub.
- No new amounts: the rise (`space-8` × 3) and the drop (`space-8` × 2) are the motion board's, from spacing tokens. No new strings: G's frame strings cover everything.

## Decisions made along the way

- **B1** (agreed with Part A): **the beat lives in the opener.** `open(context, release)` waits `duration-base` before Home blurs (Decided 8); `fromSettings: true` opens at once. The gate calls it as soon as Home's arrival ends. Recording seen stays Part A's.
- **B2:** **new dots, not the setup's `StepDots`.** They are the same size, but the board's are `text-subtle`, not `lavender`, and the pill stretches as the card changes (Motion 46).
- **B3:** **three layouts, chosen by fit, not by a text size** (Decided 12). As drawn when everything fits. When it doesn't, the window fills between the heading and the button and its card scrolls (`V2WhatsNewLarge`). On the smallest phone at the largest text the heading and the button alone are taller than the screen, so when they leave the window less than its padding and half its picture, the heading, the window and the button scroll together instead. No board draws that third case; it is how "nothing is cut off" holds there. Without peeks, the neighbours sit just past the screen's edge and show only as they slide in.
- **B4:** **a swipe down follows the finger** and closes once flung faster than the sheet's fling (`GestureAmounts.sheetFlingSpeed`) or pulled past the drop's length (`space-8` × 2); otherwise it settles back in `duration-fast`.
- **B5:** **no zoom on the app behind.** The board scales Home to 108% under the blur to hide the blurred edges in a browser; Flutter's backdrop blur has no such edge.
- **B6:** **a one-card release reads as "What's new",** as the board labels its window, with no count. The dots are heard as "Card 2 of 5" too, as the board's are.
- **B7:** **a card's picture never scales its text:** the card view draws `picture` under `MediaQuery.withNoTextScaling`, so Part C's pictures keep their drawn size without doing it themselves (Decided 13).
- **B8:** **the where line stays at the largest text.** `V2WhatsNewLarge`'s one card happens to have none; nothing says to drop it.
- **B9:** **focus back to the Settings row** is a focus event sent to the row once the deck has gone and the row can be heard again (`showAppWindow` completes after the window is gone). TalkBack moves there; VoiceOver puts focus back by itself. Check both on the phones.
- **B10:** **the peeks scale from their edge nearest the current window,** as the boards draw them, so the `space-3` gap stays even. The motion board scales from the centre; the difference is a few points mid-slide.
- **B11:** **Next turns to Done with a `duration-fast` crossfade** (the motion board's build note).
- **B12:** windows more than one away aren't built; they are off the screen.

## Names added or changed

No tables or server functions, so `docs/names.json` doesn't change. New shared names: `AppWindow`, `WindowBackdrop`, `WindowHeading`, `WindowDots`, `WindowDeck`, `WindowFrame`, `WindowFit`, `WindowLayout`, `WindowFillsLayout`, `WindowPart`, `showAppWindow`, `AppWindowRoute`, `WindowShown`.

## For the other parts and the join

- **A:** nothing to change. `open()` completes once the deck has gone.
- **C:** the card view frames the picture (16:9, `bg`, `radius-lg`, the `outline` edge, clipped) and turns text scaling off inside it, so a picture only draws what is inside the frame, including its coral ring. The words come from the card's `WhatsNewWords`, as G set.
- **Join:** the board goldens (`V2WhatsNew`, `V2WhatsNewCard`, `V2WhatsNewAlso`, `V2WhatsNewOne`, `V2WhatsNewLarge` and their dark twins) can open the deck with `WhatsNewOpener().open(context, currentRelease()!, fromSettings: true)` over a Home with a group, then tap Next for the later cards. `V2WhatsNewOne` needs a one-card release of its own (its overline reads 1.7 on the board). `V2WhatsNewLarge` is drawn on 390 × 844; at the harness's 3.1 text the deck fills there, as drawn.

## Known bugs and rough edges

- Right-to-left languages aren't handled: a swipe left always goes on. The app is English only.

## Done-when checks

On Part B's sample cards (`test/features/whats_new/deck/deck_support.dart`: a tall card, one with no where line, an Also new with five lines, a one-card release, an iPhone-only card). The board goldens are the join's.

- **7, the look:** `whats_new_deck_test.dart`: the heading, the blur and veil, the peeks at 94% and 70% a gap away, one height for every window, words at the top, the card's parts, Also new last with Done, the one-card window with no peeks or dots, an iPhone card hidden on Android with the dots counting only what shows.
- **8, the controls:** Next, both swipes, a short drag settling back, the X, a tap on the blur (and not on a window), a swipe down, Android's back gesture, and Done twice closing only the deck.
- **9, largest text:** `whats_new_deck_motion_test.dart`: on an everyday phone at 3.1× the window fills between the heading and the button and its card scrolls; on the smallest phone at 3.1× everything scrolls and every card can be reached and closed; a large phone holds as drawn; the picture's text never scales.
- **10, Motion 46:** the beat from the gate, the rise with the blur, the slide with the next window growing, a swipe following the finger, the drop with the blur clearing in `duration-fast`, the dot stretching; Reduce Motion: no rise, the card crossfading in place, a swipe changing it in place.
- **11, screen readers:** the dialog named "What's new", "Card 1 of 5" then the picture, title, line and where, the heading as a header and first, the peeks not heard, the one-card window with no count, and focus sent back to the Settings row.
- `test/core/widgets/window_test.dart`: the panel, the heading, the dots and the fit's numbers.

## Phone steps

For the close's phone steps: open the deck from Settings with VoiceOver and with TalkBack, and check focus lands on the heading and returns to the row (B9); swipe through the deck and down to close on both phones; the largest text on a small phone (B3).

## Checks

On this branch, with Flutter 3.50.3 (CI's):

- `python3 scripts/check_all.py`: clean.
- `flutter analyze`: one info, in Part G's `whats_new_seams_test.dart` (an unneeded `foundation.dart` import). Part A removed it on its branch, so the join gets the fix; this part leaves G's file alone.
- `flutter test test/features/whats_new test/core/widgets`: all 723 passed.
- The full suite runs on GitHub CI at the join.
