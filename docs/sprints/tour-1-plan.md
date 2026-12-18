# Tour piece 1 · A first look around · the plan

**Approved by Caleb on Dec 17, 2026** ("approved" in the thread "Plan the onboarding tour build", 12:09 AM Central), with the pick of nine stops and the Decided list as written.

Written on Dec 16, 2026 (about 6:40 PM Central), in the thread "Plan the onboarding tour build", from the Notion page "Onboarding tutorial deep dive" (Caleb's thirteen answers of Dec 14, all settled), the boards Caleb approved on Dec 16 at 6:06 PM Central on the canvas **Rounds · Onboarding tour** (https://claude.ai/artifact/73Mx9xjc4Z91Rv3YLevDau, Planned and Motion pages, version `1797466027-0465`), and the repo on `dev` at `1df9281` (What's new piece 1 closed, PR 115; Sprint 18 Part A merged, PR 90). Changes Caleb asked for since the deep dive:

- Dec 14: the tour is longer than four stops; the cap was eight.
- Dec 14, 10:52 PM: parts are built side by side rather than one after another.
- Dec 16, 5:50 PM: four more sample stops; 5:54 PM: on the Crew tab the crew chat card sits under the group card; 5:57 PM: add circles "to make it 9". **The cap is nine stops** (this replaces the deep dive's eight everywhere, the tour check included).
- Dec 16, boards: the offer is the What's new window, not a sheet, with a second, plain Not now button.
- Dec 16 (What's new, commit `5fc9f84`): a show at a cold start is already there as the launch lifts, with no rise. Motion 47 draws the tour's offer the same way at a cold start.

**Depends on no open pull request.** Open now: PR 116 (Sprint 18 Part C, `web/` only), and Sprint 18 Parts B and D being built on `sprint-18/site` (`web/` only) and `sprint-18/app-claim` (`lib/features/one_offs/claim/`, the profile's new row, and perhaps the claim's pick-up in `setup_redirect.dart` or `route_gate.dart`). This plan reads `route_gate.dart` and never edits it or the claim. The only shared file is the strings file, where the second pull request to merge keeps both sides. A guest who claims a one-off never gets the tour (Builds 1), so the claim and the tour don't meet.

**Aimed at 1.6.0** if it merges before 1.6.0's release prep starts; otherwise it goes out in the next release. Nothing in 1.6.0's prep waits for it.

## The piece

**Goal:** someone who has just started or joined their first group is offered a short tour, once. Each stop leaves one real control clear on the real screen, with a tip that says in one line what it is for. Claude Code picks the stops by the deep dive's rules, the list is one small file, and a check keeps it honest as features come and go.

**Needs first:**

1. This plan approved. Approving it says yes to the "Design:" commit in Part G, which copies the approved boards and Motions 47 and 48 into `design/`, adds the `Tip` design-system component (Appendix A) and the Window's second, plain button (Appendix B), and to the `docs/SOURCES.md` row.
2. Approving it also says yes to the stops in "The pick" below. Part D runs the pick again on `dev` on the day; if anything has moved, its pull request shows what changed and why.
3. Nothing else. The after-Home gate, the Window and What's new are in `dev`.

**Screens** (as `design/INDEX.md` will list them under "Tour piece 1", each with its dark twin `Dark…`):

| Screen | Board |
| --- | --- |
| The offer, over a starter's blurred Home | `V2TourOffer` |
| Stop 1, the group selector (top bar, tip below) | `V2TourStopGroups` |
| Stop 2, the bell (top bar, tip below) | `V2TourStopBell` |
| Stop 3, New event (top bar, tip below) | `V2TourStop` |
| Stop 4, Reply on Coming up (low on the screen, tip above) | `V2TourStopLow` |
| Stop 5, the Events tab (tab bar) | `V2TourStopEvents` |
| Stop 6, the Crew tab (tab bar) | `V2TourStopTab` |
| Stop 7, Crew chat, on the Crew tab | `V2TourStopCrewChat` |
| Stop 8, Circles, on the Crew tab (tip above) | `V2TourStopCircles` |
| Stop 9, the Money tab, the last stop with Done | `V2TourStopLast` |
| Largest text size on a small phone (375 × 667), stop 3 | `V2TourLarge` |
| Settings, the Take the tour row under What's new | `V2SettingsTour` |

The boards' nine sample stops turned out to be the pick as well (below), so every stop board is a real stop and gets goldens at the join.

**Builds**

1. **The memory.** For each person on a phone, the tour is nothing, due or done, kept in the phone's preferences under the person's id. It becomes due when a start or a join lands (`SetupGate.groupEntered`) and the person had no group before it on this phone, with nothing stored for them yet: starting a group, joining by code or by an invite link, and making a crew from a one-off (`make_round_controller.dart`) all count. It turns done the moment the offer appears, on Not now, and when the tour is played from Settings. It is forgotten when the person signs out or deletes their account, as the pay links ask is (`sign_out_flow.dart`). No server table.
2. **The rule.** One pure function says whether the offer is due now: the memory says due, the person is in a group (not inside a one-off), and at least one stop can show. Every row of the deep dive's "When it shows and when it doesn't" table is a test of it, or of the gate.
3. **The gate opens on the first arrival after setup too.** The shared after-Home gate (`lib/core/after_home/`) opens today only on a plain cold start that lands on a group's Home. It gains a second door: Home's first arrival after setup (Motion 23), once its "You're in" toast has gone and a beat (`duration-base`) has passed, if the tabs are open, Home is still on top and no push or link has brought the app to the front since. The gate still shows at most one thing per open, and is made fresh for each person who signs in, as `FirstArrival` is. Each show is told which door opened (`AfterHomeDoor.coldStart` or `afterSetup`), so it knows whether to rise.
4. **The offer joins the gate,** with one line in `afterHomeShowsProvider` and an `order` of 10, ahead of What's new's 20. If both are due on one open, the tour goes first and What's new waits for the next plain open.
5. **The offer** (`V2TourOffer`): the What's new window, alone (no peeks, no dots), over the blurred Home. On the blur: the coral overline "NEW TO ROUNDS", the title "Take the tour" and the X. Inside: a small drawing of a tip, "A quick look around", and one line that names the group and mentions Settings. Under it Show me, then a plain Not now. The X, a tap on the blur, a swipe down, Not now and Android's back gesture all end it for good.
6. **The window's second button.** The Window component gains an optional second, plain button under the primary one, which closes the window as the X does (Appendix B).
7. **The tip,** a new shared component (`lib/core/widgets/tip/`, Appendix A): the dim over the whole screen with one control left clear, the coral ring round it, and the bubble beside it with a pointer, the title, the line, the dots, Skip and Next. The last stop has Done and no Skip.
8. **The anchor.** A wrapper that draws nothing and tells the tour where one real control is (`TourAnchor`, by a `TourAnchorId`). Adding a stop is a list entry, two strings and one wrapper; removing one deletes the three.
9. **The list.** One file, `lib/features/tour/tour_stops.dart`, with every stop in order: its id, the feature, its tab, its anchor, its title and line strings, when it shows (`showsWhen`, read from what its screen reads), the version it arrived in, and the kind of phone if only one.
10. **Running it.** Show me (or the Settings row) dims the screen and walks the stops that show. The tour switches tabs itself, with the tab crossfade, scrolls a stop's control into view, and skips a stop whose control isn't on screen. The dots count only the stops that will show; if a control still isn't there when the tour reaches it, the stop is skipped and the dots drop by one. Taps on the dim and on the clear spot do nothing: the tour never makes you use the control. Skip, Done, Android's back gesture and closing the app all end it, and it ends where it is, on the last stop's tab. It never opens a pushed screen, a sheet or a system prompt, and never sits over one.
11. **The pick** (below): the nine stops, their words, their anchors, and `docs/tour-pick.md`, the record of every candidate.
12. **Largest text size** (`V2TourLarge`): the tip takes all the room on its side of the control, Skip and Next stack full width at its foot, and the words scroll inside it. Decided by fit, not by a text-scale number.
13. **Motion 47 · The tour's offer.** After setup: once the toast has gone and a beat has passed, Home blurs and frosts over and the window rises (`duration-base`, `ease-settle`). Cold start: the window is already there as the launch lifts, nothing rising. Show me: the window drops and the blur clears (`duration-fast`) as the dim comes in, then the first spot's ring pops in (`duration-base`, pop) and the tip rises into place (`duration-base`, `ease-settle`). Not now, the X, a tap on the blur or a swipe down: the window drops and the blur clears (`duration-fast`). Reduce Motion: everything fades in `duration-fast`.
14. **Motion 48 · Stop to stop.** On the same screen the spot glides to the next control, changing size on the way (`duration-base`, `ease-glide`); the tip fades out as it leaves (`duration-fast`) and rises back in beside the new control on whichever side has more room. To another tab: the spot and tip fade out, the tab switches with Motion 9's crossfade, the control scrolls into view if it has to, then the spot pops in and the tip rises in. Done or Skip: the dim, the spot and the tip fade out together (`duration-fast`). The active dot stretches into the pill (`duration-fast`), as What's new's does. Reduce Motion: each stop crossfades in place (`duration-fast`). From Settings: Settings closes back to Home with its usual back move, then the dim and the first stop fade in.
15. **Screen readers.** The offer is a dialog named "Take the tour". A stop reads "Tip 2 of 9", then its title and line; focus moves to the tip as each stop lands. The dim tells a screen reader nothing else is reachable while the tour runs. Android's back gesture ends the tour.
16. **Take the tour in Settings** (`V2SettingsTour`): a row right under What's new, with a compass icon, "Take the tour" and "A quick look around Rounds." It closes Settings back to Home and plays the tour from the first stop, with no offer, for the selected group, whatever the memory says. It hides inside a one-off.
17. **Staying current.** `docs/sprints/PLAN-TEMPLATE.md` gains a "Tour:" line beside Tables and Motions, which `/sprint` reads; `scripts/check_all.py` gains a tour check with its self test; the closing review asks whether the piece moved or removed anything a stop points at; release prep runs the pick again and replaces `docs/tour-pick.md`; `CLAUDE.md` gains a row for `docs/tour-pick.md` and the rule.
18. **Off in tests.** The offer is off until `main.dart` turns it on, as What's new is, so no existing test or golden sees it. The Settings row shows in tests, as What's new's does.

**Tables:** none. Nothing on the server: no migration, no server function, no push kind. `docs/names.json` doesn't change.

**Motions:** Motion 47 · The tour's offer (new). Motion 48 · Stop to stop (new). Motion 23 · First arrival on Home, Motion 9 · Tabs and Motion 25 · Starting up play as today.

**Tour:** this piece adds the nine stops in "The pick".

**Not yet:** tips at the point of use, such as "hold a message to react" the first time you open a chat (`tour-2`, from the same list); any stop inside a pushed screen, a sheet or a chat; a tour inside a one-off; memory kept with the account on the server; stops fetched from the server or changed without a release; showing the tour again when a stop is added; a stop that does the action for you or makes you do it; counting who finished it; a haptic; a What's new card about the tour (release prep's call, below).

**Done when**

1. Someone who starts their first group sees the offer once on their first Home, a beat after the "You're in" toast has gone, rising as Motion 47 draws. Not now, the X, a tap on the blur, a swipe down and Android's back gesture each end it for good.
2. Someone who joins their first group by code, by an invite link, or by making a crew from a one-off sees the same.
3. Nobody else is ever offered it by itself: someone who signs in on a new phone already in a group, someone who updates from a version without the tour, someone who joins a second group later, someone who signed out and back in, and a guest inside a one-off.
4. If the app was closed before the offer showed, the next plain cold start shows it already in place, nothing rising. An open by a push or a link shows nothing and the next plain open does. Coming back from the background never shows it.
5. It never shows over sign-in, setup, Allow notifications, Update required, No connection, a sheet or a system prompt.
6. When the tour and What's new are both due on one open, the tour's offer shows and What's new waits for the next plain open.
7. The offer matches `V2TourOffer`, light and dark, with the window's second, plain button.
8. Show me walks the stops as their nine boards draw them, light and dark: the dim, the clear spot 4 points round the control with the coral ring, the tip on the side with more room and its pointer at the control's middle, the title, line, dots, Skip and Next, and Done with no Skip on the last.
9. The tour moves between tabs by itself, scrolls a control into view, and skips a stop whose control isn't on screen, with the dots counting only what shows. A starter alone in a new group sees six stops (the group selector, the bell, New event, Events, Crew, Money); a joiner with an unanswered plan sees all nine.
10. Taps on the dim and the spot do nothing. Skip ends it, Done ends it on the Money tab, Android's back gesture ends it, and closing the app mid tour ends it. It never comes back by itself.
11. At the largest text size on a small phone a stop matches `V2TourLarge`, and nothing is cut off on any stop. On a large phone it holds as drawn.
12. Motions 47 and 48 play as their boards, and Reduce Motion gets the crossfades. Text never changes size in a motion.
13. A screen reader hears the offer as a dialog, each stop as "Tip 2 of 9" with its title and line, and focus moves to each tip.
14. Settings shows the row as `V2SettingsTour`, light and dark. It closes Settings to Home and plays the tour from the first stop with no offer, and hides inside a one-off. Every Settings golden that changes is listed under "Look changes".
15. No audience gets more than nine stops, every title is inside 30 characters and every line inside 90, and `docs/tour-pick.md` lists every candidate with its gates, marks, in or out and why, the next two that just missed, and a "would change if" line for each stop.
16. The tour check fails when a stop names an anchor that isn't wrapped exactly once in `lib/`, a tab that isn't in `app_tabs.dart`, or a string that isn't in the strings file, when there are more than nine stops, or when a title or line is too long; `scripts/selftest.py` proves each. The plan template has its "Tour:" line and `/sprint` reads it.
17. No existing golden changes except Settings', the tour's boards are in `docs/built-boards.json` with their goldens, and `flutter analyze`, `scripts/check_all.py` and GitHub CI pass.

## The pick

Run on `dev` at `1df9281` on Dec 16, 2026, by the deep dive's steps 1 to 5, for someone who started a group and someone who joined one. Part D runs it again on the day it builds and writes it whole into `docs/tour-pick.md` (step 7); this is the plan's copy so Caleb sees the stops before they are built.

**Gates** took out: the profile circle and what's behind it (Your profile, Settings, your groups, pay links, the calendar feed: "Not setup"); Get started and Invite (already taught by Get started); reactions, swipe to reply, date polls, event chat, the bring list, Secret Santa, Waiting on and Nudge (inside a chat, an event or a sheet: "Can be pointed at"); Group settings and the Nudges switch ("For everyone").

**Marks** (Core, Hidden, Soon, Theirs, Only Rounds; out of 10):

| Candidate | Where | C | H | S | T | O | Total | In? |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Reply on Coming up | Home | 2 | 2 | 2 | 2 | 2 | 10 | In (joiner) |
| New event | Top bar | 2 | 2 | 2 | 2 | 1 | 9 | In |
| Crew chat | Crew | 2 | 1 | 2 | 2 | 2 | 9 | In (joiner) |
| Circles | Crew | 1 | 2 | 1 | 2 | 2 | 8 | In (joiner) |
| Group selector | Top bar | 1 | 2 | 1 | 2 | 1 | 7 | In |
| Events tab (with past events) | Tab bar | 2 | 0 | 2 | 2 | 1 | 7 | In |
| Balances on Home | Home | 2 | 1 | 1 | 1 | 2 | 7 | Out: overruled (below) |
| Bell | Top bar | 1 | 1 | 2 | 2 | 0 | 6 | In |
| Crew tab | Tab bar | 1 | 0 | 2 | 2 | 1 | 6 | In |
| Money tab | Tab bar | 2 | 0 | 1 | 1 | 2 | 6 | In |
| Birthday row on Home | Home | 1 | 1 | 0 | 1 | 2 | 5 | Out: under 6 (only near a birthday) |
| Birthdays on Crew | Crew | 1 | 1 | 0 | 1 | 2 | 5 | Out: under 6 |

**The one overrule:** the Money tab takes the slot Balances on Home would have. They teach the same thing, and Balances only shows once a cost exists, while the Money tab is always there for both audiences.

**The stops, in the order the eye travels** (top bar, Home's content, then the tabs left to right). The words are the boards', already approved; Part D may tune them to `dev`'s names on the day and shows every word in the pull request.

| # | Stop | Anchor | Shows when | Title | Line |
| --- | --- | --- | --- | --- | --- |
| 1 | Group selector | `groupSelector` (the pill on the top bar) | always | Switch group | Move between your groups and one-offs, or start or join another group. |
| 2 | Bell | `bell` | always | Notifications | New invites, replies and reminders from all your groups land here. |
| 3 | New event | `newEvent` (the top bar's) | always | New event | Plan something for the whole group, or just a few of you, from here. |
| 4 | Reply | `homeReply` (the first Coming up row still showing Reply) | a plan you haven't answered | Reply | Say Going, Maybe or Can't right here, without opening the plan. |
| 5 | Events tab | `tabEvents` | always | Events | Every plan in the group, and the ones that already happened. |
| 6 | Crew tab | `tabCrew` | always | Crew | Everyone in the group, their birthdays, and the crew chat. |
| 7 | Crew chat | `crewChat` (the card under the group card) | the group has someone besides you | Crew chat | Talk with the whole group, not just about one plan. |
| 8 | Circles | `crewCircles` (the Circles section's tiles and New circle) | the group has someone besides you | Circles | Smaller groups inside the crew. Only the people in a circle see it and its plans. |
| 9 | Money tab | `tabMoney` | always | Money | See who owes who across every plan, and settle up. |

A starter alone sees stops 1, 2, 3, 5, 6 and 9 (`crew_list.dart` shows the crew chat card and Circles only when the group has someone besides you, and a new group has no plan to answer). A joiner with a plan to answer sees all nine. Next two that just missed: Balances on Home (7, overruled) and the birthday row on Home (5).

## Decided

Defaults I picked so the plan is complete. Caleb's yes to the plan says yes to these; any can be changed.

1. **Naming:** "Take the tour" in the app; the piece `tour-1`, its plan `docs/sprints/tour-1-plan.md`, its branches `tour-1/<topic>`, its pull requests "Tour 1 · …". No sprint tag.
2. **The canvas defaults are the build's** (approved Dec 16): the offer is the What's new window alone; the dim is the existing `scrim` with no blur, so the real screen still reads; the clear spot leaves 4 points (`space-1`) round the control and carries What's new's coral ring; the tip is `raised` (white in light, the lifted plum in dark), spans the screen less `space-4` each side, sits on the side with more room and aims its pointer at the control's middle; no new colour and no change to `design/tokens.json`. Amounts with no token (the ring, the pointer) go in a hand-written `lib/core/theme/tour_amounts.dart`, each named once with its board, as `WhatsNewAmounts` does.
3. **The tip is a new design-system component, `Tip`** (Appendix A), in a folder of its own, and the Window's README gains the second, plain button (Appendix B). That makes 20 components.
4. **Where the memory lives:** the phone's preferences, one key per person (`tour_offer.<personId>`, values `due` and `done`), behind a `TourMemory` interface. "Had no group before" is read from the setup status at the moment of the start or join, not from the server.
5. **Done the moment the offer appears,** as What's new is seen when it opens, so a crash or a quick close never brings it back, and closing the app mid tour needs no extra step. Playing it from Settings marks it done too, so an owed offer doesn't follow.
6. **The gate's after-setup door** waits for the toast to have gone plus `duration-base`, as Motion 47 draws. A cold start keeps today's door: the offer is already there under the launch, as What's new is. Both doors share "one show per open" and are made fresh per signed-in person.
7. **The offer names the group:** "A few short stops show where things are in {group}. Skip any time, or take it later from Settings." (the board's words).
8. **One list for both audiences.** Each stop's `showsWhen` decides on the phone, so a starter and a joiner get different tours from one list (the deep dive's "On the phone" point). No audience field.
9. **The dots are counted at the start** from each stop's `showsWhen`, read from the providers its screen already reads; a stop whose control still isn't there when the tour arrives is skipped and the count drops by one with the dot motion.
10. **Top-bar and tab-bar stops don't count toward a tab's three.** They are the app's frame; Home's content has one stop (Reply), Crew's two.
11. **The Settings row shows in tests and goldens,** as What's new's does; only the offer is off. It hides inside a one-off, where there is no tour.
12. **The circles stop shows `dev`'s circle tiles**, which are a fixed shape matching New circle (Caleb, Dec 16: "dev wins at build"). The board's tiles differ; the golden follows the app, and this is not a look change.
13. **The tour can only point** at a tab's first screen, the top bar or the tab bar. It never opens a pushed screen.
14. **No haptic** on the offer or a stop: the boards don't call for one.
15. **The board goldens are made once, at the join,** over the seeded full group (Sam's), since the boards show real stops; the offer board over a starter's Home, as drawn. Parts B and C test with sample stops of their own; Part A remakes the Settings goldens.
16. **What's new about the tour** is release prep's call: 1.6's Also new already has five lines. If the tour ships in 1.6.0 and Caleb wants existing users told, the line "Take the tour, in Settings" can replace one there. Nothing in this piece changes the 1.6 cards.
17. **One pull request for Caleb,** "Tour 1 · The tour", from the join: G to E together. Part E's check reads Part D's list, so it can't land in `dev` on its own.
18. **Testing,** as Caleb set on Dec 13: the full suites run on GitHub; each thread runs the tests for what it changed, `flutter analyze` and `scripts/check_all.py` locally, and goldens are made locally with CI's Flutter (project memory has the recipe). Groundwork and parts are pushed with no pull request, so they get no CI; run the touched suites locally.
19. **Simulator check before the join's pull request is ready:** sign in on a fresh simulator as a new person, start a group, watch the offer and the tour; then as a joiner with plans. If a Mac is reachable.

## Parts

| Part | What it builds | Branch | Can start | Done when lines |
| --- | --- | --- | --- | --- |
| G | Groundwork: commits the plan, the "Design:" commit, `docs/SOURCES.md`, the agreed names and stubs, the gate's door, the anchor, the amounts, the frame's strings and icon | `tour-1/groundwork` | this plan approved | 17 (shape only) |
| A | When it shows: the memory, the rule, the gate's after-setup door, the offer in the gate, the Settings row, sign-out | `tour-1/when-it-shows` | G pushed | 1 to 6, 14 |
| B | The tip and the tour: the dim and spot, running it, Motion 48, largest text, screen readers | `tour-1/stops` | G pushed | 8 to 13 (sample stops) |
| C | The offer: the window's second button, the offer window and its drawing, Motion 47 | `tour-1/offer` | G pushed | 7, 12 and 13 (offer) |
| D | The pick: the nine stops, their words, anchors and `docs/tour-pick.md` | `tour-1/pick` | G pushed | 9, 15 |
| E | Staying current: the tour check, the plan template, `/sprint`, review, release steps, `CLAUDE.md` | `tour-1/rules` | G pushed | 16 |
| Join | Merges G to E, makes the board goldens, runs the checks, opens the pull request | `tour-1/tour` | G to E pushed | 17, and 1 to 16 on the joined app |
| Close | Checks on everything together, review, phone steps, the note and the hand-off | `tour-1/close` | the pull request merged into `dev` | all, on `dev` |

A, B, C, D and E run at the same time. G is a few hours.

### Part G · Groundwork

- **Builds:** the shape the other parts build on. Nothing on screen.
- **Does, in order:**
  1. Commits this plan unchanged as `docs/sprints/tour-1-plan.md`.
  2. **"Design:" commit.** Copies the twelve approved boards and their dark twins from the canvas at version `1797466027-0465` (or the live version, if Caleb has only moved notes since) into `design/screens/light/` and `dark/`, and `MotionTourOffer` and `MotionTourStops` into `design/motion/`. Adds a "Tour piece 1 · A first look around" section to `design/INDEX.md` and `design/index.json` (Motions 47 and 48), the `Tip` component from Appendix A (`design/system/components/Tip/README.md` and a `preview.html` drawn from `V2TourStop`'s tip), and Appendix B's lines to `design/system/components/Window/README.md`. Commit message "Design: tour boards, Motions 47 and 48 and the Tip component (Caleb, Dec 16)", saying Caleb approved the boards on Dec 16 and approving this plan said yes to the commit. The pre-edit hook blocks `design/`; Caleb's local setting allows it, and this commit is his ask.
  3. Adds the row `| Rounds · Onboarding tour | https://claude.ai/artifact/73Mx9xjc4Z91Rv3YLevDau |` to the canvas table in `docs/SOURCES.md`, after What's new.
  4. **The gate's door:** `AfterHomeDoor { coldStart, afterSetup }` in `lib/core/after_home/after_home_show.dart`, and `AfterHomeShow.show(BuildContext, AfterHomeDoor)`. Updates `WhatsNewShow` to take the door (a cold start stays as today; after setup it would rise, though What's new is never due there in practice). The gate passes `coldStart` until Part A adds the second door.
  5. **The agreed names, as stubs with their comments,** in `lib/features/tour/`:
     - `tour_stop.dart`: `TourStop` (id, feature, tab, anchor, title and line string getters, `showsWhen`, `since`, `onlyOn`), the limits (nine stops, title 30, line 90) as asserts and `overLimits`.
     - `tour_anchor.dart`: `TourAnchorId` (an enum with the nine ids from "The pick") and `TourAnchor`, complete: it draws nothing and registers its child's place with `TourAnchors`, so D can wrap and B can find from the first day.
     - `tour_stops.dart`: `tourStops`, empty until D fills it.
     - `tour_memory.dart`: the `TourMemory` interface (`state(personId)`, `markDue`, `markDone`, `forget`), which A fills.
     - `tour_runner.dart`: `TourRunner.start(context, {required TourStart from})` (`offer` or `settings`), which B fills.
     - `tour_offer.dart`: `TourOfferOpener.open(context, door)`, completing with Show me or not, which C fills.
     - `tour_providers.dart`: `tourOfferOnProvider` (false until `main.dart` says), and providers for the three above.
  6. `lib/core/theme/tour_amounts.dart` with the amounts from Decided 2.
  7. The shared strings for the frame, so no two parts add the same key: the offer's overline, title, heading, line and both buttons; Skip, Next, Done; "Tip {n} of {count}"; the Settings row's title and line. The `compass` icon in `AppIcons`, as its last entry.
  8. Pushes the branch. No pull request: it joins with the others.
- **Owns:** `docs/sprints/tour-1-plan.md`, `design/`, `docs/SOURCES.md`, `after_home_show.dart` and `whats_new_show.dart`'s signature, and the files in steps 5 to 7 at their first commit. After G, each stub belongs to the part named below.
- **Gives the other parts:** the names above, in a part note `docs/sprints/tour-1-part-g.md`.

### Part A · When it shows

- **Builds:** lines 1 to 4, 16 and 18.
- **Screens and boards:** `V2SettingsTour` and its dark twin.
- **Owns:** `lib/core/after_home/` (the after-setup door, a gate per person); `lib/features/tour/memory/` (the preferences `TourMemory`, the rule as one pure function); `lib/features/tour/tour_offer_show.dart` (the gate's show, `order` 10); its line in `after_home_providers.dart`; the one line in `SetupGate.groupEntered` that marks a first group due; the forget lines in `sign_out_flow.dart` and `delete_account_flow.dart`; the lines in `lib/main.dart` that turn the offer on; the after-setup tell in `lib/features/home/home_screen.dart`; the row in `lib/features/settings/settings_more_rows.dart`; the Settings goldens.
- **Leaves alone:** the tip and the tour (B's), the offer window (C's), the stops (D's). It calls `TourOfferOpener.open` and `TourRunner.start` and tests with fakes.
- **Done when:** lines 1 to 6 and 14, proved with a fake offer. Each row of the deep dive's table is a test. The changed Settings goldens are made and listed under "Look changes".
- **Notes:** reuse what exists: `FirstArrival` and `ArrivalSchedule` (and `ArrivalWelcome`'s toast wait) for the after-setup moment, `PlainStartWatch`, `RouteGate.tabsOpen` and `BroughtBack` for plainness. Read the setup status before `withGroup` to know whether this was the first group. Part A of `whats-new-1` (`docs/sprints/whats-new-1-part-a.md`, "How `tour-1` joins the gate") says how a show joins.

### Part B · The tip and the tour

- **Builds:** lines 7, 10, 12, 14 and 15 (stops).
- **Screens and boards:** the nine stop boards and `V2TourLarge`, their dark twins, and Motion 48.
- **Owns:** `lib/core/widgets/tip/` (the component, exported from `widgets.dart`) and `lib/features/tour/run/`, and fills `tour_runner.dart`.
- **Leaves alone:** the list's entries and the anchors in feature screens (D's), the offer (C's), the memory and gate (A's). It tests with sample stops of its own on a test screen: one in a top bar, one low, one on a tab bar, one whose control is missing, one off screen that has to scroll, and a tall line at the largest text size.
- **Gives the other parts:** `TourRunner.start`, which C calls on Show me and A calls from Settings.
- **Done when:** lines 8 to 13 for stops, on sample stops (the board goldens come at the join).
- **Notes:** draw the dim and the tip in the root overlay so they cover the tab bar. Switch tabs through the shell as a tap on the tab bar does, so Motion 9 plays. `Scrollable.ensureVisible` brings a control into view. `ReduceMotion` for the crossfade, and What's new's dot pill (`WindowDots`) if it matches the board.

### Part C · The offer

- **Builds:** lines 5, 6 and 13 (offer).
- **Screens and boards:** `V2TourOffer` and its dark twin, and Motion 47.
- **Owns:** `lib/core/widgets/window/` (the second, plain button) and `lib/features/tour/offer/` (the offer window and its small drawing of a tip, built from tokens like What's new's pictures), and fills `tour_offer.dart`.
- **Leaves alone:** the deck and What's new's files; the tour (B's) and the gate (A's).
- **Done when:** line 7, and lines 12 and 13 for the offer. What's new's deck tests still pass unchanged.
- **Notes:** after setup the window rises (`showAppWindow(rise: true)`); at a cold start it is already there (`rise: false`), as What's new does. Show me closes the window and calls `TourRunner.start(from: offer)`; tests use a fake runner.

### Part D · The pick

- **Builds:** lines 9 and 11.
- **Owns:** the entries in `tour_stops.dart`, their strings, `docs/tour-pick.md`, and one `TourAnchor` wrapper round each picked control: the group selector pill, the bell, the top bar's New event, the Coming up row's Reply chip, the Events, Crew and Money items of the tab bar, the crew chat card and the Circles section.
- **Leaves alone:** everything about a feature screen other than the wrapper line; the engine.
- **Done when:** lines 9 and 15.
- **Notes:** run the pick again on `dev` as it stands that day, not on this page's list. If a stop's control has moved, been renamed or gone, or a better candidate has shipped, change the pick by the rules, write why in `docs/tour-pick.md`, and say so at the top of the part note so the join can put it at the top of the pull request. A layout test on each real stop (its anchor found, on screen, its words inside the limits) stands in for a golden until the join's. A wrapper changes no golden: check `test/board_shots/board_shots_test.dart` on the screens you touch.

### Part E · Staying current

- **Builds:** line 17.
- **Owns:** `scripts/check_tour.py`, its line in `scripts/check_all.py` and its cases in `scripts/selftest.py`; `docs/sprints/PLAN-TEMPLATE.md`; `.claude/skills/sprint/SKILL.md`; `.claude/agents/reviewer.md`; the release prep line in `docs/RELEASES.md`; `CLAUDE.md`.
- **Leaves alone:** `lib/`.
- **Done when:** line 16.
- **Notes:** the check reads the list's shape from G's stubs (`TourAnchorId.x`, the string getters) and works on an empty list, so E can build before D's entries exist; its self test uses a scratch copy with stops of its own. Its cap is nine. Until the join, `check_refs.py` may name `docs/tour-pick.md` as missing on E's branch alone; that is expected.

### Join · The tour

- One thread, once G to E are pushed: merges them onto `tour-1/tour` (cut from `dev`), keeping both sides of the strings file and `widgets.dart`.
- Adds `test/board_shots/tour_1_shots.dart` with the twelve boards and their dark twins, makes their goldens with CI's Flutter, and adds them to `docs/built-boards.json` (not shipped).
- Runs `/design-check` on the offer and three stops against their boards, `flutter analyze`, the changed tests, `scripts/check_all.py` with the real stops, and the simulator walk in Decided 19 if a Mac is reachable.
- Opens "Tour 1 · The tour" into `dev` with the five part notes, the pick's table and every stop's words, "Look changes" for Settings, and what to check on the phone.

### Close

Starts once the pull request is merged into `dev`. One thread, `/sprint tour-1 close`:

- the full checks on `dev`;
- a `reviewer` pass against this plan, with the new tour question (no migration, so no `/rls-audit`);
- the phone steps, `docs/sprints/tour-1-phone-steps.md`: start a first group and join one by code and by link, on a real iPhone and a real Android phone; a push-opened start; closing the app with the offer up; the largest text size on a small phone; Reduce Motion; VoiceOver and TalkBack; the Settings row;
- `/handoff`: the note `docs/sprints/tour-1.md` and `docs/HANDOFF.md`.

## Appendix A · The Tip component (goes into `design/system/components/Tip/README.md`)

> # Tip
>
> A bubble that points at one real control, with the rest of the screen dimmed, to say what the control is for. Used by the tour. It explains; it never asks you to use the control. A task is a Sheet, a read about no one screen is a Window, and a passing message is a Toast.
>
> ## Anatomy
>
> - **Dim:** the whole screen, the tab bar included, under `scrim`, with no blur, so the real screen still reads.
> - **Clear spot:** the control, untouched, with `space-1` of room round it, its corners following the control's (a round control gets a circle), and the coral ring What's new's pictures use.
> - **Bubble:** `raised` (white in light, the lifted plum in dark), as wide as the screen less `space-4` each side, on the side of the control with more room. A pointer on the edge facing the control aims at its middle and stays clear of the bubble's corners.
> - **Inside:** a title (the app's own name for the thing), one line of what you can do there, the dots, then Skip (plain) and Next (primary). The last tip has Done and no Skip.
>
> ## Rules
>
> - One control per tip, one tip at a time, never over a sheet, a pushed screen or a system prompt.
> - Taps on the dim and the clear spot do nothing. Skip, Done and Android's back gesture end the run of tips.
> - A title fits in about 30 characters and a line in about 90.
> - At the largest text size the bubble takes all the room on its side, Skip and Next stack full width at its foot, and its words scroll inside it.
> - Between tips on one screen the spot glides to the next control (`ease-glide`, `duration-base`) while the bubble fades out and rises back in beside it; to another tab they fade, the tab crossfades, and the spot pops in. They leave together in `duration-fast`. Reduce Motion crossfades each tip in place.
> - A screen reader hears "Tip 2 of 9", the title and the line, and focus moves to each bubble as it lands.

## Appendix B · The Window's second button (added to `design/system/components/Window/README.md`)

> - **Under it** (Anatomy): optional dots, then one `button-lg` primary button, and optionally a plain second button under it, such as Not now, which closes the window as the close button does.
>
> - **Opening** (Rules): opened by a tap, it rises on `ease-settle` in `duration-base` as the blur comes in. Shown at a cold start, it is already there as the launch lifts, nothing rising (What's new and the tour's offer, Caleb, Dec 16). It leaves in `duration-fast`.
