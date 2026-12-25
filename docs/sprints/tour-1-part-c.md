# Tour piece 1 · Part C · The offer

Built Dec 17, 2026 on `tour-1/offer`, from `docs/sprints/tour-1-plan.md`, Part C, on the groundwork's head (`03bacd1`). No pull request of its own: the join (`tour-1/tour`) merges it with Parts A, B, D and E and opens the one pull request "Tour 1 · The tour" into `dev`.

The close folds this note into `docs/sprints/tour-1.md`.

## What was built

- **The Window's second button** (Builds 6, Appendix B): `WindowButtons` in `lib/core/widgets/window/window_buttons.dart`, exported from `widgets.dart`. One `button-lg` primary button, and optionally a plain second one `space-2` under it: a `button-md` in the `quiet` tone (`callout-strong`, `text-muted`, no ground), across the full width so all of it takes the tap. What's new's deck doesn't use it and is unchanged.
- **The offer window** (Builds 5, `V2TourOffer`): `TourOfferWindow` in `lib/features/tour/offer/tour_offer_window.dart`, the What's new `WindowFrame` with a deck of one (no peeks, no dots). On the blur: `tourOfferOverline(AppConfig.appName)` in upper case with `AppIcons.compass` in `coral-ink`, `tourOfferTitle`, and the X (heard as `tourOfferNotNow`). Inside (`tour_offer_view.dart`): the drawing, `tourOfferHeading` in `title-2` and `tourOfferLine(group)` in `body`, `text-muted`. Under it Show me, then Not now. At large text sizes it fills and scrolls exactly as What's new's one-card window does.
- **The drawing of a tip** (`tour_offer_picture.dart`): Home's top bar (the selector, the bell, New ringed in coral with its `coral-tint` halo, a face), a `raised` tip with `shadow-control` and its pointer up at New, two lines, three dots and a Next, and a card under it. Drawn from tokens and `TourOfferPictureAmounts` (`lib/core/theme/tour_offer_picture_amounts.dart`, a new file, each amount named once with the board), at least as wide as on the boards' phone and shrinking whole in a narrower window, as What's new's pictures do. One image to a screen reader, heard as `tourOfferPictureLabel`.
- **`TourOfferOpener.open`** (`lib/features/tour/tour_offer.dart`), filled: shows the window through `showAppWindow`, rising when the door is `afterSetup` and already there when it is `coldStart` (Motion 47). Show me closes the window and, once it has gone, calls `tourRunnerProvider`'s `start(context, from: TourStart.offer)`; `open` completes true once the tour has ended. Not now, the X, a tap on the blur, a swipe down and Android's back gesture complete it false, with no tour. A double tap closes only the offer and starts one tour.
- **The selected group's name** for the line: `tourOfferGroupProvider` (`lib/features/tour/offer/tour_offer_group.dart`), the name of `currentGroupIdProvider`'s group among `myGroupsProvider`'s, waiting for the groups to land.

## What was left out, and why

- **The board goldens** for `V2TourOffer` (light and dark): made at the join over a starter's Home, as Decided 15 says. Checked by eye here against the board in light, dark and at twice the text size (rendered in this thread, not committed): it matches the board but for the test font, and the window's shadow is the shipped Window's, as What's new's is.
- **From Show me on, Motion 47 is the tour's** (the dim, the ring's pop, the tip's rise): Part B's runner. The opener only starts it after the window has dropped.

## Schema changes

None.

## Decisions made along the way

- **C1** (default): **with no group to name, the offer shows nothing** and `open` completes false. The rule (Part A) only lets it be due while the person is in a group, so this is a guard, not a path; but Part A marks the memory done before calling `open`, so if it ever happened the offer would be spent. Part A: say so at the join if you'd rather `open` fell back to something.
- **C2** (default): **`open` completes once the tour has ended,** not as it starts, so the gate's "one show per open" covers the whole tour. Part A's `TourOfferShow.show` just awaits it.
- **C3** (default): **one new string, `tourOfferPictureLabel`** ("Home's top bar with New ringed in coral and a tip under it", the board's `aria-label`), added at the end of `app_en.arb`. The frame's strings were G's; the drawing's label wasn't among them.
- **C4** (default): **the drawing's halo is 5 points,** as the board draws it (`0 0 0 5px`), a point less than the real spot's 6 (`TourAmounts.ringHalo`), since the drawing is smaller. Its own amount, in `TourOfferPictureAmounts`.
- **C5** (default): **the second button stretches across the full width** (the board's link is a block in a column), so the whole row takes the tap; it looks the same as one sized to its words.

## Names added or changed

No tables or server functions, so `docs/names.json` doesn't change. New in code: `WindowButtons`, `TourOfferWindow`, `TourOfferView`, `TourOfferPicture`, `TourOfferPictureAmounts`, `tourOfferGroupProvider`, the string `tourOfferPictureLabel`.

## For the join

- **Shared files touched:** `lib/core/widgets/widgets.dart` (one export line, after `window_backdrop.dart`), `lib/l10n/app_en.arb` (one key at the end) and the two generated strings files. Keep both sides; after `flutter gen-l10n`, check the generated header keeps the `flutter_localizations` import and the three delegates.
- **The offer golden:** `TourOfferOpener().open(context, AfterHomeDoor.coldStart)` over a starter's Home, with `tourOfferGroupProvider` (or the world's groups) naming "The Usuals", then `pumpAndSettle`. The test kit's `FakeTourRunner` (`test/features/tour/offer/offer_support.dart`) records starts if the shot needs one.
- **Part A** calls `ref.read(tourOfferOpenerProvider).open(context, door)` and awaits it; nothing else is needed from C.

## Known bugs and rough edges

None known.

## Done-when checks

- **Done when 7** (the offer matches `V2TourOffer`, with the window's second, plain button): `test/features/tour/offer/tour_offer_test.dart` checks the heading, the overline's colour and compass, one window at the deck's inset with no peeks and no dots, the drawing, the heading and line, Show me and Not now, and the same in dark; `test/core/widgets/window_buttons_test.dart` the second button's size, tone, colour, `space-2` gap and width. The pixel match is the join's golden.
- **Done when 12, for the offer** (Motion 47, Reduce Motion): `tour_offer_motion_test.dart` checks the rise after setup in `duration-base` as the blur comes in, the window already in place at a cold start, the drop and the blur clearing in `duration-fast` on Not now and on Show me (with the tour starting only after), and the fade with no rise or drop under Reduce Motion. The drawing keeps its size at the largest text.
- **Done when 13, for the offer** (screen readers): the route is a dialog named "Take the tour", the title a header, the drawing one image with its label, and both buttons reachable.
- **What it does:** Show me starts the tour from the offer after the window has gone; Not now, the X, a tap on the blur, a swipe down and Android's back gesture end it with no tour; a tap on the window doesn't; no group, no offer.
- **Largest text:** on an everyday phone the window takes the full width and its words scroll; on the smallest phone at 3.1× everything scrolls together and Show me can still be reached and tapped; a large phone holds as drawn.
- **What's new's deck tests** pass unchanged.

## Phone steps

For the close: on a real iPhone and Android phone, start a first group and watch the offer rise after the toast; tap Show me, Not now, the X, the blur, swipe down, and Android's back gesture; close the app before the offer shows and open it again (already there, nothing rising); Reduce Motion; VoiceOver and TalkBack hear "Take the tour" as a dialog.

## Checks

On this branch, with Flutter 3.50.3 (CI's):

- `python3 scripts/check_all.py`: clean.
- `flutter analyze`: no issues.
- `flutter test test/features/tour test/features/whats_new test/core/widgets/window_test.dart test/core/widgets/window_buttons_test.dart test/core/after_home`: all passed.
- No pull request, so no CI here; the join's pull request runs the full suite on GitHub.
