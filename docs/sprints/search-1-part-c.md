# Search piece 1 · Part C · Opening what was found

Built Dec 27, 2026 on `search-1/open-result`, from the approved raised limits and search plan with amendment 1 (Caleb, Dec 27, 2026), Part C. The plan is `docs/sprints/limits-search-plan.md`. Started from `dev` with the raised limits Join in it (pull request 192, `118b2dc`), with `search-1/screen` merged in, and `dev` taken again after the raised limits close (193, `0ff411a`). It waits on no open pull request. One pull request into `dev` for Parts B and C together, "Search 1 · Search", as the plan says.

The close folds this note into the piece's own note.

## What was built

- **The rest of Builds 1: the glass in the crew chat.** A group with Rounds+ has the glass before the bell (`V2SearchFromChat`). It opens search with messages first, and Motion 76 grows it into the field from there. A group without Rounds+ has no glass, no gap and no mention (`V2SearchHiddenChat`).
- **Results from the chat**, messages first (`V2SearchResultsChat`).
- **The rest of Builds 3: a message result opens its chat on that message.** The crew chat (`V2SearchFoundCrew`) or the event's chat (`V2SearchFoundEvent`) slides in over the results already on it, however old it is, with 50 messages either side. Scrolling reads on both ways. Back returns to the results as they were left.
- **Motion 77.** The ring round the message lights once the slide is over, and an arrow to the newest messages pops in. Tapping it crossfades to today. With Reduce Motion on, the ring only fades.
- **A message deleted since** (`V2SearchGone`): nothing opens and a toast says it isn't there anymore.
- **Two older crew chat faults, inside lines this part was changing** (from `docs/handoff/open-questions.md`). Both are fixed, see C15 and C16.

Every board above has its dark twin, its goldens in `test/goldens/` and its entry in `docs/built-boards.json`.

Every file this part touched:

| File | Why |
| --- | --- |
| `lib/features/chat/chat_past.dart`, `chat_place.dart` | New: reading a chat's past a page at a time; where the list stands, and the crossfade between places |
| `lib/features/chat/chat_thread_controller.dart`, `chat_repository.dart`, `supabase_chat_repository.dart` | Reading a chat around one message, on from it, and back to today |
| `lib/features/chat/chat_body.dart`, `chat_thread_view.dart`, `chat_screen.dart`, `chat_jump.dart`, `chat_new_below_pill.dart`, `chat_top_bar.dart` | Opening on a message, the ring, the arrow, the glass, and the two faults |
| `lib/features/chat/chat_scroll_controller.dart` | Outside the plan's list (see C14) |
| `lib/features/search/open_found.dart`, `search_body.dart`, `search_route.dart` | `FoundMessageOpener`, and the chats that open over the search |
| `lib/core/navigation/app_routes.dart`, `app_tabs.dart` | The chats' routes over the search |
| `lib/core/theme/search_amounts.dart`, `lib/l10n/app_en.arb` and the generated strings | The arrow's icon size; two strings, `searchMessageGone` and `searchToNewest` |
| `test/features/search/found_chat_kit.dart`, `open_found_test.dart`, `test/features/chat/chat_top_bar_test.dart` | New: the kit and the tests |
| `test/features/chat/crew_chat_limits_test.dart`, `supabase_chat_repository_test.dart`, `test/support/fake_chat_repository.dart` | Tests for the partial copy and for reading on from a message; the fake reads on too |
| `test/board_shots/search_1_shots.dart`, `test/goldens/`, `docs/built-boards.json` | Six boards, 12 new goldens, and 20 changed ones (see "Look changes") |
| `docs/sprints/search-1-part-c.md` | This note |

`chat_jump_glow.dart` was in the plan's list and needed no change.

### Look changes

No shipped golden changed. Twenty goldens of the raised limits piece, not shipped yet, gained the glass in the crew chat's bar and nothing else: `V2CrewChatKept`, `V2CrewChatKeptEmpty`, `V2EmojiLetters`, `V2EmojiPick`, `V2EmojiPickDroid`, `V2EmojiReacted`, `V2EmojiWho`, `V2EmojiYours`, `V2ReactMore` and `V2ReactMoreOwn`, light and dark.

## What was left out, and why

- **Everything on the plan's "Not yet" line.**
- **A glass in an event's chat.** The plan puts it in the crew chat only.

## Schema changes

None.

## Decisions made along the way

All defaults, waiting on Caleb.

- **C1: 50 messages either side are read before the chat slides in,** so it never opens empty. Nothing on the row shows that a tap is loading; on a slow connection the chat opens a moment after the tap.
- **C2: a chat slow to read doesn't open over something else.** If you have gone on to an event or a place meanwhile, the tap is dropped.
- **C3: the message sits in the middle of the screen** where there is room for it.
- **C4: nothing is marked read while an old stretch shows.** Reaching the newest messages, by the arrow, by scrolling or by sending, marks the chat read as usual.
- **C5: sending from an old stretch goes to today,** where the message lands.
- **C6: the arrow with no connection** shows the copy the phone kept, or, with none, a toast with Try again. The old stretch stays.
- **C7: the "isn't there anymore" toast uses the app's own check.** The board draws a speech bubble; photos-1 made the same choice (its C15).
- **C8: a chat that can't be read** uses the chat's existing "couldn't load" words, with Try again. No board draws it.
- **C9: in a crew chat opened from a result, the glass goes back to that search** rather than open a second one on top.
- **C10: day lines stay as the chat writes them,** "Jul 19", where the board draws "Sun, Jul 19".
- **C11: an event chat's grey line still says seven days,** until photos-2 changes it.
- **C12: the ring is Motion 41's,** the one a tapped quote already uses. Quotes behave as before.
- **C13: at large text the crew chat's title gives up its centre,** and a long group name is cut, so back, the glass and the bell keep their full size.
- **C14: files outside the plan's list.** `chat_scroll_controller.dart` gained two readings (whether the list holds the newest, and where it opens). `chat_past.dart` and `chat_place.dart` are new, to keep the big files under the line limit.
- **C15: the crew chat no longer overflows** by 63 points on a 320 by 568 phone at the largest text. The notices over the messages take at most half of the room and scroll inside it.
- **C16: offline, in a group whose Rounds+ ended, the locked line no longer sits over part of a chat.** A phone's copy of 100 messages or more is not taken for the whole chat. A shorter copy is the whole chat, and keeps its line as before.

## Names added or changed

None in `docs/names.json`: no table or server function. Inside the app, Part B's empty `openFoundMessage` became the class `FoundMessageOpener`, because it holds the chat it has read until that chat closes.

## For the other parts

For the close:

- **The two questions in `docs/handoff/open-questions.md`** about the locked line and the 63 points are answered here (C15, C16). This part left that file alone.
- **Routes:** `/search/<group id>/crew-chat/<group id>?at=<message id>` and `/search/<group id>/chat/<event id>?at=<message id>`, made by `AppRoutes.foundInChat`.
- **One controller has both readings.** `ChatThreadController` is shared by a crew chat and the same chat opened over it from a result. `state.past` says an old stretch is showing; the chat underneath holds still until it is on top again.

For photos-2: `chat_body.dart` and `chat_thread_controller.dart` changed here, and no other chat file its Part A owns.

## Known bugs and rough edges

- **Two files are near the 1,000-line limit:** `chat_body.dart` (929) and `chat_thread_controller.dart` (908). The next feature to add to either should split it first; opening on a message and reading the past are the natural pieces to move out.
- **A refresh while a very long old stretch shows** reads the whole stretch again, 100 messages at a time.
- **Never run against a real server or on a phone.** The new read uses the same table and rules as the chat's own pages.

## Done-when checks

| Line | Result | How it was checked |
| --- | --- | --- |
| 3. A free group has no search: no glass on the Events tab or in the crew chat, and the server refuses | Passed for the crew chat. The Events tab is Part B's, the server Part A2's | `test/features/search/open_found_test.dart` |
| 5. When Rounds+ starts, the glass appears without closing the app | Passed for the crew chat, with the pop and nothing else moving, and it goes when Rounds+ ends | `open_found_test.dart` |
| 6. A message result lands on the right message, also one more than 2,000 messages back | Passed in tests with a fake server; the phone step is below | `open_found_test.dart` |
| 7. Screens match their boards, light and dark, small and large phone, largest text | Passed in tests. A fresh-eyes check found nothing that must be fixed and five smaller things: four fixed, and the file sizes noted above | 12 goldens compared with their boards by eye; `open_found_test.dart` on a small and a large phone at each text size; `chat_top_bar_test.dart` |

## Phone steps

On staging, with the test switch for Rounds+. Sign in as someone in a group with a long crew chat.

1. With Rounds+ off, open the crew chat. There is no magnifying glass and no gap before the bell.
2. Leave the crew chat open and turn Rounds+ on. The glass appears before the bell without closing Rounds.
3. Tap the glass. It grows into the search field. Search for a word from an old message: messages come first.
4. Tap an old message. The crew chat slides in already on it, a ring lights round it and fades, and a round arrow pops in at the bottom.
5. Scroll up and down from there. Older and newer messages load with nothing jumping.
6. Tap the arrow. The chat crossfades to the newest messages and the arrow goes.
7. Go back. The results are as you left them.
8. Tap a message from an event's chat. That chat opens on it, with the event's name under "Chat". Back returns to the results.
9. Search for a message, then delete it from another phone, then tap it. A toast says it isn't there anymore and the results stay.
10. Open an old message, turn on Airplane Mode and tap the arrow. The phone's own copy shows, or a toast with Try again.
11. Turn on Reduce Motion and open a message: the ring only fades.
12. At the largest text size, open the crew chat: back, the glass and the bell are all whole and can be tapped.

## Checks

- `python3 scripts/check_all.py`: clean (names, references, 2,465 Dart files, release guards, push words, 325 built boards, 9 tour stops).
- `flutter analyze`: no issues.
- After `dev` with pull request 193 was merged in: `test/features/chat`, `test/features/search`, `test/core/navigation`, `test/docs` and `test/theme`, 713 passed.
- The board shots of the chat and search boards: 198 passed.
- The whole suite was not run here. GitHub ran it on the pull request: all passed but four goldens this part had not updated, `V2ReactMore` and `V2ReactMoreOwn`, light and dark, where the glass shows blurred behind the hold menu. They were updated and pass.
- `/design-check`: see Done-when 7.
- No database change, so no database tests.
