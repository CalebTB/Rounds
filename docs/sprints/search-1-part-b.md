# Search piece 1 · Part B · The search page

Built Dec 27, 2026 on `search-1/screen`, from the approved raised limits and search plan with amendment 1 (Caleb, Dec 27, 2026), Part B. The plan is `docs/sprints/limits-search-plan.md`. Started from Part G's head on `limits-1/groundwork` (pull request 178), which merged into `dev` while this was being built. `dev` was merged in once more after the photos pull request (171), and again after the shared menu list (180), so the branch holds `dev` at `618f280` and waits on no open pull request. No pull request of its own: the plan gives Part C one for both, "Search 1 · Search".

The close folds this note into the piece's own note.

## What was built

- **Builds 1, on the Events tab.** A group with Rounds+ has a magnifying glass before the "+" (`V2SearchFromEvents`). A group without it has no glass, no gap and no mention (`V2SearchHiddenEvents`). The glass follows Rounds+ starting and ending without closing the app, and pops in only when Rounds+ really starts (Decided 14 and 18).
- **Builds 2 and 3, but for opening a message.** The search page: what it finds before typing (`V2SearchEmpty`), one letter (`V2SearchTyping`), loading (`V2SearchLoading`), results in three groups with what matched marked (`V2SearchResults`), one kind in full (`V2SearchAll`), the "newest 20" line (`V2SearchMore`), nothing found (`V2SearchNothing`), offline (`V2SearchOffline`), a search that didn't load (`V2SearchFailed`), the largest text (`V2SearchLarge`) and a place's sheet with Directions and the latest event there (`V2SearchPlace`). An event result opens its event page over the search, and Back returns to the results as they were left.
- **Motion 76 from the Events tab.** The glass grows into the field, icon and all, and shrinks back on Cancel. With Reduce Motion on the page crossfades instead.
- **Decided 17.** When the server refuses with RD105, search closes the way Cancel does with no message, and the group's limits are read again, so the glass goes too.

Every board above has its dark twin, its goldens in `test/goldens/` and its entry in `docs/built-boards.json`.

Every file this part touched:

| File | Why |
| --- | --- |
| `lib/features/search/` (28 files) | New: the glass, the route and its motion, the page and its parts, the place sheet, the state and the repository |
| `lib/core/theme/search_amounts.dart`, `theme.dart` | New: the page's own amounts, and their export |
| `lib/core/widgets/icons/app_icons.dart`, `assets/icons/` (five files) | The glass, its lighter cut, the Messages and Places icons, and Clear's x, copied from the boards |
| `lib/core/navigation/app_routes.dart`, `app_router.dart` | The search route |
| `lib/features/events/events_screen.dart` | The glass, and listening for Rounds+ (see B13) |
| `lib/features/event/event_tab.dart`, `lib/core/navigation/app_tabs.dart` | Outside the files this part owns (see B12) |
| `lib/l10n/app_en.arb` and the generated strings | One block of `search…` words |
| `test/support/fake_search_repository.dart` | New: the fake |
| `test/features/search/` (nine files) | New: the test kit and the tests |
| `test/board_shots/search_1_shots.dart`, `board_shots.dart`, `test/goldens/` (26 pictures) | The shots and their goldens |
| `docs/built-boards.json` | 13 boards |
| `docs/sprints/search-1-part-b.md` | This note |

## What was left out, and why

- **Opening a message.** Part C's. A message result is drawn and can be tapped, and nothing happens yet (`openFoundMessage`).
- **The glass in the crew chat.** Part C's. The route already takes `from=chat` and puts messages first.
- **Everything on the plan's "Not yet" line:** recent searches, search across groups, one-offs, event notes, poll questions, accents and typos, more than 20 of a kind.
- **`test/support/app_harness.dart`.** The search fake goes in through the harness's own `overrides`, so the shared file is untouched.

## Schema changes

None.

## Decisions made along the way

All defaults, waiting on Caleb.

- **B1: typing rests for 300 ms before a search goes.** Each new letter starts the wait again, and an answer to an older search is dropped.
- **B2: back to one letter keeps what was found on screen.** An empty field starts over. `V2SearchTyping` shows the one-letter look for a field nothing was found in yet.
- **B3: an event's year shows only for an earlier year.** The boards write next January without one.
- **B4: an event still picking its day** shows a calendar in a coral circle and "Picking a day". No board draws one.
- **B5: a message from someone who has left reads "Someone".** Your own reads "You".
- **B6: a message's time** is the time today, the weekday within a week, then the day, then the day with its year.
- **B7: a place with no address has no Directions.** The sheet's title is the place's name, or its address when it has no name.
- **B8: the sheet reads the latest event's name from the event itself.** If it can't be read, the "Latest here" card is left out and Directions stays.
- **B9: a cancelled event's tile, and the sheet's tile, use the app's past tile.** Its day number is muted where the boards draw it in `text`.
- **B10: at large text the layout stacks from twice the usual size:** Cancel over the field, no date tiles, the Cancelled chip under the words. On the smallest phone at the largest size the chip shrinks to fit rather than be cut.
- **B11: a search that fails with no connection shows "didn't load".** The offline look is for a search still waiting to go, and it goes by itself when the connection is back.
- **B12: two files outside the part's list.** `event_tab.dart` gained `EventTab.overSearch`, so an event opened from a result says "Search" on its back button. `app_tabs.dart` gained `eventPagesOverSearch`, which gives the search route the same pages a crew chat's event card opens, and one more case where a page is pushed. Both only add. No open branch changes either file.
- **B13: `events_screen.dart` got more than one line.** The glass in the top bar, and a second `WhileShown` so the tab hears Rounds+ start and end.
- **B14: the field says "Search" until the group's name is known,** then "Search The Usuals".
- **B15: the page closes itself when Rounds+ ends while it is open,** as well as when the server refuses.
- **B16: the generated strings files are committed** with the strings file, as the repo already does.
- **B17: the large-text shot draws the board's two events only.** The other shots use one set of finds for "lake".
- **B18: a marked word stays in one piece.** The rest of a word goes in with its mark, so a line never breaks "Lak" from "e". A word wider than the whole line still breaks rather than be cut.
- **B19: the field's words ride in the growing pill.** The hint, or what is typed, moves with the pill's leading edge and is cut to its shape, as Motion 76 draws it, and fades with the page.

## Names added or changed

None in `docs/names.json`: no table or server function. `search_group` was already there.

## For the other parts

For Part C:

| Use | For |
| --- | --- |
| `SearchGlass(groupId:, from: SearchFrom.crewChat)` in `search_glass.dart` | The glass as a widget, for the crew chat's top bar. It opens search with messages first and plays Motion 76 from wherever it sits |
| `hasSearch(ref, groupId)` | Whether to put the glass there at all. False means no glass and nothing in its place |
| `openFoundMessage(context, groupId:, message:)` in `open_found.dart` | The one call a tapped message makes. Empty today: fill it. `FoundMessage` carries the message's id, its chat (`FoundChat.crew` or `.event`), and the event's id for an event chat |
| `eventPagesOverSearch(root)` in `app_tabs.dart`, `EventTab.overSearch(path)` | How a page opens over the search and comes back to it. A chat opened from a result can go the same way |
| `SearchWorld`, `typeSearch`, `lakeResults` in `test/features/search/search_test_kit.dart` | The app with search behind fakes |

- **The crew chat needs its own listening** only if it doesn't already have it: `chat_body.dart` wraps `liveGroupLimitsProvider`, so the glass there follows Rounds+ as it stands.
- **The search route** is `/search/<group id>?from=events` or `?from=chat`, on the root navigator, with no tab bar.
- **For the close:** the boards' words for a message's place ("Crew chat", or the event's name) are `searchMessageCrewChat` and the event's own title.

## Known bugs and rough edges

- **Marks are worked out on the phone** from what was typed: the start of each word, without regard to capitals. The server matches whole word stems, so now and then a row is found with nothing marked in it.
- **No caret in the goldens.** The shots put the keyboard away so the pictures hold still.
- **Never run against a real server.** The repository is written from Part A's contract and Part A2's refusal; the phone steps cover it.

## Done-when checks

| Line | Result | How it was checked |
| --- | --- | --- |
| 3. A free group has no search: no glass on the Events tab. The same once Rounds+ ends | Passed for the Events tab. The crew chat is Part C's, the server's refusal Part A2's | `test/features/search/search_glass_test.dart`, `search_screen_test.dart` (the refusal closes search) |
| 4. In two groups, one with Rounds+, only that one has the glass | Passed | `search_glass_test.dart` |
| 5. When Rounds+ starts, the glass appears without closing the app | Passed, with the pop, and the fade with Reduce Motion | `search_glass_test.dart` |
| 7. Screens match their boards, light and dark, small and large phone, largest text | Passed in tests. A fresh-eyes check found three differences, all fixed: the field's words while the pill grows, the loading rows' circles, and the gap under the offline banner. Real phones are below | 26 goldens compared with their boards by eye; `search_screen_test.dart` runs the page at 320 and 430 wide at 1, 2 and 3.1 times the text |

## Phone steps

On staging, with the test switch for Rounds+. Sign in as someone in two groups.

1. With neither group on Rounds+, open the Events tab in each. There is no magnifying glass and no gap before the "+".
2. Leave the Events tab open and turn Rounds+ on for one group. The glass pops in before the "+" without closing Rounds. Switch to the other group: no glass.
3. Tap the glass. It grows into the search field and the keyboard opens. Tap Cancel: it shrinks back.
4. Type one letter: nothing is searched. Type a word you know is in an event's name, a message and a place. Results come in three groups, events first, three of each, with the word marked.
5. Tap "Show all" on Messages, then "Show fewer".
6. Tap an event. Its page opens with "Search" on the back button. Go back: the results are as you left them.
7. Tap a place. A sheet shows Directions and the latest event there. Directions opens the maps app.
8. Turn on Airplane Mode and type another word: the offline look shows. Turn it off: the search goes by itself.
9. With search open, turn Rounds+ off with the test switch. Search closes with no message and the glass is gone.
10. Turn on Reduce Motion and open search: it fades in with no growing.
11. At the largest text size, open search and type: Cancel sits over the field and nothing is cut.

## Checks

- `python3 scripts/check_all.py`: clean (names, references, Dart, release guards, push words, 251 built boards, 9 tour stops).
- `flutter analyze`: no issues.
- `flutter test test/features/search`: 61 passed.
- `flutter test --update-goldens test/board_shots/board_shots_test.dart --plain-name "V2Search"`: the 26 new goldens, made on purpose. No shipped golden changed.
- The whole suite, run once: 7,531 passed, 25 skipped, 7 failed. Six were one fault in this part, found by that run: the glass set its state from a listener, which could land while a screen was being built (five tests that leave the Events tab for an event's chat or an event that isn't there, and one Secret Santa screen test). The glass now works its answer out instead. The seventh was this part's own new motion test, which ran while it was still being written. Those test files and `test/features/events` were run again: all passed. The suite was not run a second time in full.
- `/design-check`: three must-fixes, fixed (see Done-when 7), and one should-fix, fixed (B18).
- After `dev` with the photos pull request was merged in (the strings file and `docs/built-boards.json` took both sides, and the generated strings were made again): `check_all` clean with 289 built boards, `flutter analyze` no issues, and `test/features/search`, `test/features/events`, `test/core/navigation`, `test/docs`, the icon test and the search board shots all passed.
- No database change, so no database tests.
