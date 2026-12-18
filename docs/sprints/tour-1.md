# Tour piece 1 · A first look around

Dates: Dec 17 to 18, 2026. Status: built and merged into `dev`; waiting on Caleb's phone steps. A piece has no sprint tag: it ships in the next release once Caleb has checked it on phones (aimed at 1.6.0).

Plan: `docs/sprints/tour-1-plan.md`, approved by Caleb on Dec 17, 2026 ("approved", 12:09 AM Central), with the pick of nine stops and its Decided list. Parts G, A, B, C, D and E were built side by side on their own branches (`tour-1/groundwork`, `when-it-shows`, `stops`, `offer`, `pick`, `rules`) and joined on `tour-1/tour`, merged in [PR 120](https://github.com/CalebTB/Rounds/pull/120) (Dec 18, about 10:46 AM Central). Part notes: [G](tour-1-part-g.md), [A](tour-1-part-a.md), [B](tour-1-part-b.md), [C](tour-1-part-c.md), [D](tour-1-part-d.md), [E](tour-1-part-e.md). The close is on `tour-1/close`. Phone steps: [`tour-1-phone-steps.md`](tour-1-phone-steps.md). The pick: [`docs/tour-pick.md`](../tour-pick.md).

**One change from the plan (Part D, D1): the Reply stop points at the first plan on Home still waiting on you, Up next included,** not only a Coming up row, and rings the card's three choices as `V2TourStopLow` draws, not the Reply chip. Without Up next, a joiner whose one unanswered plan is Up next would count a Reply stop with nothing to point at, against Done when 9.

## What was built

From the boards `V2TourOffer`, `V2TourStopGroups`, `V2TourStopBell`, `V2TourStop`, `V2TourStopLow`, `V2TourStopEvents`, `V2TourStopTab`, `V2TourStopCrewChat`, `V2TourStopCircles`, `V2TourStopLast`, `V2TourLarge` and `V2SettingsTour` (light and dark) and Motions 47 (`MotionTourOffer`) and 48 (`MotionTourStops`), copied into `design/` in Part G's "Design:" commit from the canvas Rounds · Onboarding tour at `1797466027-0465`.

- **Part G · Groundwork** (no screen): the plan committed; the "Design:" commit with the twelve boards and their dark twins, Motions 47 and 48, the new `Tip` design-system component (`design/system/components/Tip/`) and the Window's second, plain button in its README; the canvas row in `docs/SOURCES.md`; the gate's door (`AfterHomeDoor { coldStart, afterSetup }`, `AfterHomeShow.show(context, door)`); the agreed names in `lib/features/tour/` (`TourStop`, `TourLimits`, `overLimits`, `TourAnchorId`, `TourAnchor` and its registry, `TourMemory`, `TourRunner`, `TourOfferOpener`, the providers); `TourAmounts`; the `compass` icon; the frame's strings.
- **Part A · When it shows:** the memory in the phone's preferences, one key a person (`tour_offer.<personId>`, `due` or `done`, `PrefsTourMemory`); owed when a start, a join by code or link, or a crew made from a one-off lands through `SetupGate.groupEntered` and the person had no group before (`owesTourOnFirstGroup`); the rule as one pure function (`tourOfferDue`) and the one filter for stops that show (`stopsThatShow`); the gate's after-setup door, opened by Home once the "You're in" toast's time and `duration-base` have passed, with nothing open over Home; the offer as the gate's show (`TourOfferShow`, `order` 10, ahead of What's new's 20), done the moment it appears; Take the tour in Settings under What's new, hidden inside a one-off; forgotten on sign-out (and so on delete account); turned on in `main.dart`.
- **Part B · The tip and the tour:** the `Tip` component in `lib/core/widgets/tip/` (`TipLayer` and its controller, `TipStep`, `TipPlace`, `TipBubble`, `TipFit`): the dim with one clear spot, the coral ring, the bubble on the side with more room with its pointer at the control's middle, dots, Skip, Next, Done; the large face by fit (`V2TourLarge`); Motion 48 with Reduce Motion's crossfade. The runner in `lib/features/tour/run/`: counts the stops that show, pushes `TourRoute` on the root navigator so the dim covers the tab bar, switches tabs through the shell (Motion 9), scrolls a control into view, skips one that isn't there, ends on Skip, Done or Android's back gesture, and announces each stop to a screen reader.
- **Part C · The offer:** the Window's second, plain button (`WindowButtons`); the offer window (`TourOfferWindow`, `TourOfferView`) and its drawing of a tip (`TourOfferPicture`, `TourOfferPictureAmounts`); `TourOfferOpener.open`, rising after setup and already there at a cold start (Motion 47), Show me starting the tour once the window has gone; the selected group's name for the line (`tourOfferGroupProvider`).
- **Part D · The pick:** the nine stops in `lib/features/tour/tour_stops.dart`, their eighteen strings, one `TourAnchor` round each control (Home's group selector, bell and New event; the first waiting plan's choices; the tab bar's Events, Crew and Money through a new optional `around` on `AppTab`; the crew chat card; the Circles section), and `docs/tour-pick.md`.
- **Part E · Staying current:** `scripts/check_tour.py` in `check_all.py`, with 17 self-test cases; the "Tour:" line in `docs/sprints/PLAN-TEMPLATE.md`; `/sprint` steps 4 and 9 and the close's tour question; the tour question in `reviewer`; release prep's pick in `docs/RELEASES.md`; `CLAUDE.md`'s row, build rule 13 and check line.
- **The join:** the runner reads `tourStopsProvider` and A's `stopsThatShow` (B's private copy gone); `test/board_shots/tour_1_shots.dart` with the twelve boards and their dark twins, in `docs/built-boards.json` (not shipped); the eight Settings goldens remade for the new row; `bell_button_test.dart` reads past Home's wrappers.
- **The close:** the review's one must-fix, the tab stops' clear spot. The tab bar's `around` wrapped the whole tab cell, so stops 5, 6 and 9 ringed a spot about 105 × 60 that began above the tab bar, and Money's ring and halo ran off the screen's right edge. Now `TabBarTab` wraps only the tab's icon and label in `around`, and the spot reaches `TourAmounts.tabSpotSide` (`space-3`) past them on each side (`lib/features/tour/run/tour_spot_control.dart`), about 70 × 50 as the boards' 72 × 44 draw it. The six tab stop goldens (`V2TourStopEvents`, `V2TourStopTab`, `V2TourStopLast` and their dark twins) are remade; nothing else moves.

## The stops

| # | Stop | Shows when | Title | Line |
| --- | --- | --- | --- | --- |
| 1 | Group selector | always | Switch group | Move between your groups and one-offs, or start or join another group. |
| 2 | Bell | always | Notifications | New invites, replies and reminders from all your groups land here. |
| 3 | New event | always | New event | Plan something for the whole group, or just a few of you, from here. |
| 4 | Reply | a plan on Home still waits on you | Reply | Say Going, Maybe or Can't right here, without opening the plan. |
| 5 | Events tab | always | Events | Every plan in the group, and the ones that already happened. |
| 6 | Crew tab | always | Crew | Everyone in the group, their birthdays, and the crew chat. |
| 7 | Crew chat | someone else is in the group | Crew chat | Talk with the whole group, not just about one plan. |
| 8 | Circles | someone else is in the group | Circles | Smaller groups inside the crew. Only the people in a circle see it and its plans. |
| 9 | Money tab | always | Money | See who owes who across every plan, and settle up. |

A starter alone sees 1, 2, 3, 5, 6 and 9; a joiner with a plan to answer sees all nine. The offer: "New to Rounds" over "Take the tour", "A quick look around", "A few short stops show where things are in {group}. Skip any time, or take it later from Settings.", Show me, Not now. The Settings row: "Take the tour", "A quick look around Rounds."

## What was left out, and why

Everything on the plan's "Not yet" line: tips at the point of use (`tour-2`, from the same list), any stop inside a pushed screen, a sheet or a chat, a tour inside a one-off, memory kept on the server, stops from the server, showing the tour again when a stop is added, a stop that does the action for you, counting who finished it, a haptic, and a What's new card about the tour (release prep's call). The close's review found none of them built.

## Schema changes

None. Nothing on the server: no migration, no server function, no push kind, so no `/rls-audit` (the plan says so) and `docs/names.json` doesn't change. The database tests still pass on `dev` (below).

## Decisions made along the way

Each part's decisions keep their numbers and are in its note; PR 120's "Decided" lists them all in short.

- **D1** (the one change from the plan), above.
- **G1 to G7:** `WhatsNewOpener.open` gains `rise` (G1); a stop's tab is its tab's path, the top bar's stops on Home (G2); `showsWhen` takes a provider reader (G3); limits 9, 30 and 90 (G4); one anchor registry, the anchor on show is the one in a live tab (G5); the memory is asynchronous (G6); the overline names the app from the app config, the X reads "Not now" (G7).
- **A1 to A6:** the after-setup wait is counted, not heard (A1; since PR 122 a fixed 1.5 s after Home shows); after setup nothing may be open over Home (A2); Settings closes to its own tab's root before the tour (A3) and the tour plays over the tab's navigator (A4); a guest who joins nothing is never owed it, a crew from a one-off is (A5); the gate's `plainStart` became `plain(door)` (A6).
- **B1 to B7:** each anchor's corner is a switch (B1); the large face keeps to its words when they fit (B2); the tip 18 from the spot for every stop, so the group selector's tip is at 120 where the board has 116 (B3); stops announced, since Flutter can't move focus (B4); a tab switch lands on its root (B5); a row a long list hasn't built counts as not on screen (B6); from the offer the dim comes first, from Settings all fade in together (B7).
- **C1 to C5:** no group name, no offer (C1); `open` completes once the tour ends (C2); one new string, the drawing's label (C3); the drawing's halo is 5 (C4); Not now spans the full width (C5).
- **D2 to D8:** the Reply anchor inside the choices' `Unfold`, so answering removes it (D2); the tab bar wrapped through `AppTab.around` (D3); the top bar's anchors are Home's alone (D4); the crew chat anchor rings the live card (D5); `tourStops` is `final` (D6); features named as the pick names them, every stop `since: '1.6.0'` (D7); the full list's test replaces G's empty one (D8).
- **E1 to E6:** "wrapped once" counts `TourAnchorId.x` mentions in files that build a `TourAnchor`, a map entry counting (E1); the cap written in the check and in `TourLimits`, failing if they differ (E2); a wrapper no stop names fails (E3); one entry shape (E4); the cap checked on the whole list (E5); no "Tour:" line reads as no change (E6).
- **The join:** the board goldens use Sam's group without the Bouldering plan, so the Holiday party waits on Sam on Coming up as `V2TourStopLow` draws; `V2TourLarge` on a 375 × 667 phone; `V2SettingsTour` scrolled to its end.
- **The close (default):** a tab stop's spot hugs the tab's icon and label plus `space-3` each side, rather than the whole cell (above). Its corner stays `radius-sm` plus the spot's room, the boards' `radius-md`.

## Names added or changed

No tables, server functions or push kinds, so `docs/names.json` doesn't change. New in code: `AfterHomeDoor`; `TourStop`, `TourLimits`, `TourAnchorId`, `TourAnchor`, `TourAnchors`, `TourMemory`, `PrefsTourMemory`, `TourRunner`, `TourStart`, `TourRoute`, `TourOfferOpener`, `TourOfferShow`, `TourOfferWindow`, `TourOfferPicture`; the `Tip` component (`TipLayer`, `TipStep`, `TipBubble`); `WindowButtons`; `TourAmounts`, `TourOfferPictureAmounts`; the `compass` icon; the preferences key `tour_offer.<personId>`; the `tour…`, `tourStop…` and `settingsTour…` strings. The design system has 20 components.

## Known bugs and rough edges

- **The simulator walk** (Decided 19) wasn't possible from the join or the close, which had no Mac. Caleb walked the tour on an iPhone simulator on Dec 18, after PR 120 merged, in the join's thread. The starter path (6 stops) and a real join worked. His one note: the offer came a little late after "You're in" (it waited for the toast's whole time and a beat, about 4.5 seconds). Fixed in PR 122 (`fix/tour-offer-sooner`, merged Dec 18, his pick): the offer now rises 1.5 seconds after Home shows (`TourOfferTiming.afterHomeShows`, the same with Reduce Motion), over "You're in", which slides away under the offer's blur. That departs from Motion 47's order; `design/` is read-only, so the board still shows the offer after the toast.
- **Crew tab, smallest phone, largest text** (from before the tour, found by Part D): when a friend owns the group, the Owner chip in a member row runs 22 points past its room (`lib/features/crew/crew_member_row.dart`). At the same size the crew chat card is about 496 points tall, more than the Crew tab has under its title, so stop 7's ring can't be whole on screen there; the tour still lands on it and scrolls it in.
- **The after-setup wait is counted** (A1, since PR 122 a fixed 1.5 s after Home shows): the toast isn't followed at all, so the offer rises over it on purpose. **With PR 118 (Sprint 18 Part D, merged Dec 18 during this close):** its web answers toast shows as soon as the tabs do, or whenever the claim lands, in the same toast host, and replaces whatever toast is up. A claim that lands before the tabs show is said before "You're in", so nothing overlaps. If the claim is slow and lands within seconds of a first group's setup, its toast can be up when the offer rises, and sits under the blur as "You're in" now does. Rare and not wrong in a lasting way. Waiting for toasts would undo Caleb's PR 122 pick, so the choice is his: hold the claim's toast until Home has told the after-Home gate, or accept the overlap (open questions).
- **Focus** is moved by announcement, not by hand (B4); each phone's screen reader may start somewhere else. Phone step 12.
- In widget tests the test font's square letters make the tip's row of buttons too wide for a 390 phone, so the tests see the stacked face there; the app's fonts fit (Part B's note).
- In the goldens only, the window's shadow draws flat (tests turn shadow blur off), as What's new's does.

## Done-when checks

From the plan. "Passed" means the tests or checks named ran green on `dev` at `f08e183` (GitHub CI on the merge, and this close's local checks); "phone" means only the phone steps can show it, and those are Caleb's.

1. Passed in tests: `tour_offer_start_test.dart` (owed on a first group; since PR 122, nothing before 1.5 s after Home shows, while "You're in" is still up; then the offer through the after-setup door, once, done). `tour_offer_motion_test.dart` (the rise). The ways to end it: `tour_offer_test.dart`. Phone steps 1 and 4.
2. Passed in tests: every way in lands through `SetupGate.groupEntered` (each path's own tests), `tour_offer_rule_test.dart`, and a link that brought the app up before the join still gets the offer. Phone steps 2 and 3.
3. Passed in tests: a second group, a sign-in on a new phone already in a group, an update from a version without the tour, signing out and in, a one-off guest (`tour_offer_rule_test.dart`, `tour_offer_start_test.dart`). Phone step 7.
4. Passed in tests (`tour_offer_start_test.dart`, `tour_offer_motion_test.dart`): already in place at the next plain cold start, nothing rising; a push or link shows nothing; back from the background shows nothing. Phone step 6.
5. Passed in tests (`after_home_gate_test.dart`): tabs open, Home on top, and after setup nothing open over Home. Phone step 8.1.
6. Passed in tests: with What's new due too, the offer shows and What's new stays due. Phone step 8.2.
7. Passed: `tour_offer_test.dart`, `window_buttons_test.dart`, and the `V2TourOffer` goldens, light and dark, which the close's design check compared with the board (matches, but for the test font and the shipped Window's shadow). Phone step 1.
8. Passed: `tour_runner_test.dart`, `tip_test.dart`, and the nine stop goldens, light and dark. The close's design check found the tab stops' spot wrong against `V2TourStopEvents`, `V2TourStopTab` and `V2TourStopLast` (the whole tab cell, Money's off the screen); fixed in the close and their goldens remade. The rest match, with B3's 18-point gap accepted.
9. Passed in tests: `tour_stops_test.dart` through the real app (a starter alone six stops, a joiner with a plan to answer nine, each anchor found, scrolled in and wholly on screen on the everyday, smallest and largest phones); `tour_runner_test.dart` (tabs switched, scroll into view, a missing control skipped and the dots dropping). Phone steps 1 and 2.
10. Passed in tests (`tour_runner_test.dart`): taps on the dim and spot do nothing; Skip, Done and Android's back gesture end it where it is. Closing the app mid tour: phone step 5.
11. Passed in tests on a 375 × 667 phone at the largest text, and the `V2TourLarge` goldens. The design check noted two things only a person can judge: the real top bar is taller at that size, so the spot and tip sit lower than the board draws; and the tab bar's labels under the tip shrink to fit and read close together (the tab bar's own look at that size, from before the tour). Known from before: the Crew tab's Owner chip and the crew chat card at that size (above). Phone step 10.
12. Passed in tests: `tip_test.dart`, `tour_runner_test.dart`, `tour_offer_motion_test.dart` (curves and durations from tokens; Reduce Motion's crossfades). The close's design check read Motions 47 and 48 against the code: right tokens, no text changing size. Watching them play: phone steps 1 and 11.
13. Passed in tests: the offer a dialog named "Take the tour", each stop announced "Tip 1 of 6" with its title and line, nothing under the dim reachable. Where focus sits on a real screen reader: phone step 12.
14. Passed: `tour_settings_row_test.dart` and the `V2SettingsTour` goldens; the eight changed Settings goldens are listed under "Look changes" in PR 120. Phone step 9.
15. Passed: `python3 scripts/check_tour.py` ("9 stop(s) clean"), `tour_stops_test.dart` (`overLimits` empty), and `docs/tour-pick.md` with every candidate, gates, marks, in or out and why, the next two, and a "would change if" line for each stop.
16. Passed: `python3 scripts/selftest.py`, 158 of 158, with the tour's 17 cases. The plan template has its "Tour:" line and `/sprint` reads it.
17. Passed: no existing golden changed but Settings' eight (the close's review checked the diff), the twelve tour boards are in `docs/built-boards.json` with their goldens, and on `dev` at `f08e183` GitHub CI is green on every job (the full test suite in eight parts, analyze, the Android build, migrations and access tests). On this branch: `flutter analyze` clean, `scripts/check_all.py` clean, the tour, core widgets and navigation tests (908) and the board shots (400) pass with Flutter 3.50.3.

Simulator walk (Decided 19): not run by the join or the close (no Mac). Caleb walked it himself on Dec 18 after the merge (starter and joiner paths); his one note, the offer's timing, was fixed in PR 122 (above).

## Where the next piece picks up

1. `tour-1-phone-steps.md` on a real iPhone and Android phone (PR 122, the offer's timing from Caleb's simulator walk, is in `dev`).
2. Release prep for 1.6.0 runs the pick again (`docs/tour-pick.md`) and decides whether "Take the tour, in Settings" takes an Also new line.
3. `tour-2` (tips at the point of use, from the same list) has no boards or plan yet.
