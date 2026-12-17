# Tour piece 1 · Part D · The pick

Built Dec 17, 2026 on `tour-1/pick`, from `docs/sprints/tour-1-plan.md`, Part D, cut from the groundwork's head (`03bacd1`). No pull request of its own: the join (`tour-1/tour`) merges it with Parts A, B, C and E and opens the one pull request "Tour 1 · The tour" into `dev`.

The close folds this note into `docs/sprints/tour-1.md`.

## For the top of the pull request

**The pick holds: the same nine stops and words as the plan.** `dev` had moved only by the Android sign-in fix (PR 119) since the plan's run, which no candidate touches. One tuning, which the join should name at the top of the pull request (D1): **the Reply stop points at the first plan on Home still waiting on you, Up next included,** not only a Coming up row, and round the card's three choices (as `V2TourStopLow` draws the clear spot), not the Reply chip. Without Up next, a joiner whose one unanswered plan is Up next would be counted a Reply stop with nothing to point at, and Done when 9 says a joiner with a plan to answer sees all nine.

## What was built

Nothing changes on screen: each anchor draws nothing. No golden changes (`board_shots_test.dart` passed whole).

- **The list,** `lib/features/tour/tour_stops.dart`: the nine stops in order, each with its id, feature, tab, anchor, title and line, `showsWhen` and `since: '1.6.0'`. Three readers decide who sees what: always (the top bar and the tab bar), a plan waits on you (`homeReplyTargetProvider`, and no answer just picked in its card), and the group has someone besides you (`crewGroupProvider`, as `CrewList` decides). A starter alone sees six, a joiner with a plan to answer nine.
- **The words,** eighteen strings at the end of `lib/l10n/app_en.arb` (`tourStop<Stop>Title` and `tourStop<Stop>Line`), the boards' words, every title inside 30 characters and every line inside 90.
- **The record,** `docs/tour-pick.md`: every candidate with its gates, its marks, in or out and why, the stops for each audience, the next two that just missed, and a "would change if" line for each stop.
- **The anchors,** one `TourAnchor` round each picked control:
  - the group selector, the bell and New event on Home's top bar (`lib/features/home/home_screen.dart`);
  - the choices of the first plan on Home still waiting on you (`lib/features/home/home_rsvp_card.dart`, with the rule in the new `lib/features/home/home_reply_target.dart`);
  - the tab bar's Events, Crew and Money (`lib/core/navigation/app_tabs.dart`);
  - the crew chat's card (`lib/features/crew/crew_chat_card_frame.dart`) and the Circles section (`lib/features/crew/crew_list.dart`).

## What was left out, and why

Nothing from Part D's lines.

## Schema changes

None.

## Decisions made along the way

- **D1** (default, for Caleb to see): **Reply's anchor** is the first plan on Home still showing its choices: Up next while it waits on you, or else the first under Coming up that does (`homeReplyTargetOf`, reading Home's own `upNextOf` and `comingUpOf`). It holds the three choices, as the board's clear spot does. Reasons above.
- **D2** (default): **the Reply anchor sits inside the choices' `Unfold`,** so once you answer and they fold away the anchor goes with them (`Unfold` doesn't build a folded child) and the tour skips the stop. Which card holds it is read from the group's list alone, so it doesn't jump to the next card while the choices fold; the stop's `showsWhen` also reads the answer just picked (`homeAnswerProvider`), so the dots agree.
- **D3** (default): **the tab bar's items are wrapped through the list of tabs.** `AppTab` and `AppTabItem` each gain an optional `around` (as it is unless given), the shell passes it on and `AppTabBar` wraps each `TabBarTab` in it; the three `TourAnchor` lines sit in `app_tabs.dart` beside the tabs they wrap. The tab bar stays free of the tour; a one-off's tabs have none.
- **D4** (default): **the top bar's anchors are Home's alone,** wrapped where Home builds its top bar rather than inside the shared pill and buttons, so the Events, Crew and Money tabs' selectors and the event page's bell never register (G2: those stops sit on Home).
- **D5** (default): **the crew chat anchor sits inside `CrewChatCardFrame`, round the card itself,** under the frame's `space-3` gap from the group card, so the clear spot hugs the card as `V2TourStopCrewChat` draws it. Only the live card, the one with a tap, holds it; its skeleton doesn't.
- **D6** (default): **`tourStops` is `final`, not `const`,** since the entries' `(s) => s.key` functions can't be constant. Part E's check reads it as it is: `scripts/check_tour.py` from `tour-1/rules` (`e1deb93`), run here, says "9 stop(s) clean".
- **D7** (default): **features** are named as `docs/tour-pick.md` names them (Groups, Notifications, Events, RSVP, Crew, Chat, Circles, Money), and every stop is `since: '1.6.0'`.
- **D8:** G's seams test "the list starts empty until Part D fills it" is gone; `test/features/tour/tour_stops_test.dart` checks the full list instead.

## Names added or changed

No tables or server functions, so `docs/names.json` doesn't change.

## For the other parts and the join

- **B:** every stop's `showsWhen` reads providers Home or Crew already watch (`currentGroupIdProvider`, `upcomingEventsProvider`, `homeAnswerProvider`, `crewGroupProvider`), so `container.read` gives their live values while the tabs are open. Crew's providers are read through Home, which watches the same group.
- **E:** the check passes on this list (see D6). `docs/tour-pick.md` now exists, so `check_refs.py` finds it once the branches join.
- **Join:** the strings go at the end of `app_en.arb` after G's frame strings; keep every side's. `app_tabs.dart`, `app_shell.dart`, `app_tab_bar.dart` and `app_tab_item.dart` each change by a few lines here (D3); `home_screen.dart`, `home_rsvp_card.dart`, `crew_list.dart` and `crew_chat_card_frame.dart` by the wrapper.
- **Overlap ahead:** the approved bday-1 plan edits `lib/features/home/coming_up_section.dart`; this part leaves it alone, so no conflict there.

## Known bugs and rough edges

- **The Crew tab overflows at the largest text on the smallest phone** when a friend owns the group: the member row's Owner chip runs 22 points past its room (`crew_member_row.dart`, `AppChip`). It is on `dev` already, not from this part; found while trying the stops at that size, and left alone as outside Part D. The same size makes the crew chat's card about 496 points tall, more than the Crew tab's room under its title, so its clear spot can't be whole on screen there: worth a look when the join walks `V2TourLarge`'s rules on every stop.

## Done-when checks

- **Done when 9, the counts:** passed. `tour_stops_test.dart` signs in through the real app on fakes: a starter alone sees six stops and a joiner with a plan to answer all nine, and on the everyday, smallest and largest phones each showing stop's anchor is found on its tab, scrolled into view and wholly on screen; the left-out ones have no anchor. Reply points at Coming up's waiting plan when Up next is answered, at Up next when it waits, and is gone once the last waiting plan is answered.
- **Done when 15:** passed. Nine stops, every title inside 30 characters and every line inside 90 (`overLimits` is empty), and `docs/tour-pick.md` has every candidate, its gates, marks, in or out and why, the next two that just missed and a "would change if" line for each stop.

## Phone steps

None of its own: the tips are drawn by Part B. At the join, walk the tour as a starter alone and as a joiner with a plan to answer, and check each clear spot sits round the control the table names.

## Checks

On this branch, with Flutter 3.50.3 (CI's):

- `python3 scripts/check_all.py`: clean.
- `flutter analyze`: no issues.
- `flutter test test/features/tour test/features/home test/features/crew test/features/circles test/core/widgets test/core/navigation test/l10n test/app_test.dart test/board_shots/board_shots_test.dart`: all passed.
- No pull request, so no CI here; the join's pull request runs the full suite on GitHub.
