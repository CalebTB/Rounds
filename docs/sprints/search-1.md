# Search piece 1 · Search

Dates: Dec 25 to 28, 2026. Status: built and merged into `dev`; waiting on Caleb's phone steps. A piece has no sprint tag. It ships with 2.0.

Plan: `docs/sprints/limits-search-plan.md`, approved by Caleb on Dec 25, 2026, with amendment 1 approved on Dec 27, 2026 (11:22 AM Central, card "Approve it"). The plan holds two pieces; this note is `search-1`'s, and `limits-1`'s is [`limits-1.md`](limits-1.md).

- Part A · Search on the server: [`search-1-part-a.md`](search-1-part-a.md) (`search-1/server`, [PR 164](https://github.com/CalebTB/Rounds/pull/164), merged Dec 25)
- Part G · Groundwork, shared with `limits-1`: [`limits-1-part-g.md`](limits-1-part-g.md) ([PR 178](https://github.com/CalebTB/Rounds/pull/178), merged Dec 27)
- Part A2 · Search asks for Rounds+: [`search-1-part-a2.md`](search-1-part-a2.md) (`search-1/plus-only`, [PR 175](https://github.com/CalebTB/Rounds/pull/175), merged Dec 27, 11:44 AM Central)
- Part B · The search page: [`search-1-part-b.md`](search-1-part-b.md) (`search-1/screen`, in PR 195)
- Part C · Opening what was found: [`search-1-part-c.md`](search-1-part-c.md) (`search-1/open-result`, [PR 195](https://github.com/CalebTB/Rounds/pull/195), merged Dec 28, 10:31 AM Central)

The close is on `search-1/close`; phone steps in [`search-1-phone-steps.md`](search-1-phone-steps.md). Nothing has been run on a phone.

## What was built

One search for a Rounds+ group's chats, events and places. A free group has no search and nothing in its place (Caleb, Dec 27: "i would want it to be out of sight like hidden as a whole then when rounds+ is gotten then it appears").

**On the server** (Parts A and A2, Builds 2, 4 and 5). `search_group(group_id, query)` answers one group at a time with events by name or place, text messages in the crew chat and in event chats that still exist, and places the group has used: up to 20 of each, newest first, and whether there were more. It finds only what the caller could already open. A group without Rounds+ is refused with RD105 `plus_only`, after the check that the caller is in the group.

**The two ways in** (Builds 1, Motion 76). A magnifying glass before the "+" on the Events tab (`V2SearchFromEvents`) and before the bell in the crew chat (`V2SearchFromChat`). Without Rounds+ there is no glass, gap or mention (`V2SearchHiddenEvents`, `V2SearchHiddenChat`). It comes and goes with Rounds+ while the app is open.

**The search page** (Part B, Builds 2 and 3). `V2SearchEmpty`, `V2SearchTyping`, `V2SearchLoading`, `V2SearchResults`, `V2SearchResultsChat`, `V2SearchAll`, `V2SearchMore`, `V2SearchNothing`, `V2SearchOffline`, `V2SearchFailed`, `V2SearchLarge`, and a place's sheet, `V2SearchPlace`. An event opens over the results, and Back returns to them as they were.

**A message opens its chat on itself** (Part C, Builds 3, Motion 77). `V2SearchFoundCrew`, `V2SearchFoundEvent`: the chat slides in already on the message, however old it is, reads on both ways, and a round arrow goes to today. One deleted since says so (`V2SearchGone`).

Nineteen boards are built, each with its light and dark golden and its entry in `docs/built-boards.json`. No shipped golden changed.

**From the close** (no golden changed), each with its test:

- **A search cancelled while a message was still opening froze the crew chat under it** (Z1, the review's one must-fix). From the crew chat: search, tap an old message, tap Cancel before it opens. The chat looked right but was holding the old stretch, so new messages stopped showing until you left it. Now a chat someone has gone away from is left as it is.
- **An event's chat opened while its found message was still being read** stayed on its grey loading shapes (Z2). It opens as any chat does.
- **A message a friend deletes goes from an old stretch too** (Z3). Before, its words stayed up until you left that part of the chat.
- **The arrow marks the chat read** when the crew chat was already open under the search (Z4), as C4 says it does.
- **A screen reader says what came of a search** (Z5): the first heading of the results, "Nothing for…", offline, or that it didn't load. Before, it said nothing.
- **Search ran against a real server for the first time** (Z6): `test/local_stack/search_local_stack_test.dart`, below under "Checks".

## What was left out, and why

- **The plan's "Not yet":** recent searches, search across groups, one-offs, event notes, poll questions, a missing accent or a typo, more than 20 of a kind. The review found none of them built.
- **A glass in an event's chat.** The plan puts it in the crew chat only.
- **"Chat clears 30 days after the event"** on `V2SearchFoundEvent` is `photos-2`'s. Until then the chat says seven days.
- **Board shots as screenshots** (`/board-shots`): after 2.0 ships.

## Schema changes

Nothing at the close. All are on staging, checked Dec 28; none is on live.

- `20261225214500_search.sql`: `search_group`, the extension `btree_gin`, the indexes `group_messages_search_idx` and `event_messages_search_idx`, and `app_config`'s `search_results_max_count` (20) and `search_query_max_length` (100). No table, no policy.
- `20261225214600_search_settings_listed.sql`: two keys put back in `app_config`'s comment.
- `20261225234000_search_skips_locked.sql` (`limits-1` A): search leaves out locked crew messages.
- `20261227180000_search_asks_for_plus.sql`: search asks `group_has_plus`.

## Decisions made along the way

The plan's Decided 1 to 22 stand. These are the parts' defaults, each waiting on Caleb. The full wording is in each part note.

Part A:

- **A1.** One object with three lists. **A2.** Every word must match, each from its start; capitals don't matter, accents and typos do. **A3.** An event's name, place and address, and text messages; not notes or poll questions. **A4.** One-offs aren't searched. **A5.** A cancelled event is found, its place isn't. **A6.** A place is its name and address together. **A7.** A message you reported isn't found. **A8.** 20 of each at most, and no next page. **A9.** No limit on how often. **A10, A11, A14.** How the index, the query and the second migration are made. **A12.** A message gives its writer's id, not a name. **A13.** The plan's file name.

Part A2:

- **A2-1.** Membership is checked first. **A2-2.** An empty query is refused too. **A2-3.** Two older checks now expect the refusal. **A2-4.** The cut for locked messages stays. **A2-5.** The migration's date.

Part B:

- **B1.** Typing rests 300 ms before a search goes. **B2.** Back to one letter keeps what was found. **B3.** A year shows only for an earlier year. **B4.** An event still picking its day shows a calendar and "Picking a day". **B5.** Someone who left is "Someone". **B6.** How a message's time reads. **B7.** A place with no address has no Directions. **B8.** The sheet's latest event is read from the event itself. **B9.** A cancelled event's tile is the app's past tile. **B10.** At large text Cancel goes over the field and the Cancelled chip under the words. **B11.** A failed search says "didn't load"; the offline look is for one still waiting. **B12, B13, B16, B17.** Files and shots. **B14.** The field says "Search" until the group's name is known. **B15.** The page closes itself when Rounds+ ends. **B18.** A marked word stays in one piece. **B19.** The field's words ride in the growing pill.

Part C:

- **C1.** 50 messages either side are read before the chat slides in. **C2.** A chat slow to read doesn't open over something else. **C3.** The message sits in the middle. **C4.** Nothing is marked read in an old stretch. **C5.** Sending from one goes to today. **C6.** The arrow offline shows the phone's copy, or a toast. **C7.** The "isn't there anymore" toast uses the app's check, where the board draws a speech bubble. **C8.** A chat that can't be read uses the chat's own words. **C9.** The glass in a chat opened from a result goes back to that search. **C10.** Day lines read "Jul 19", where the board draws "Sun, Jul 19". **C11.** The event chat says seven days for now. **C12.** The ring is Motion 41's. **C13.** At large text a long group name is cut. **C14.** Files. **C15.** The crew chat no longer overflows on the smallest phone. **C16.** The locked line no longer sits over part of a chat offline.

The close:

- **Z1.** A found message nobody is waiting for any more changes nothing (`showAround`'s `wanted`), rather than going into the past and out again.
- **Z2.** Whichever screen opens a chat at its newest says so (`openedAtNewest`), and the thread reads itself if it hasn't.
- **Z3.** In an old stretch every live change reads that stretch again, one read at a time, and only as far as it reached. New messages still wait for today, and nothing is marked read (C4).
- **Z4.** The arrow, and scrolling all the way to today, mark the chat read there and then.
- **Z5.** The first heading of the results is what a screen reader says as they land, so no new words were needed.
- **Z6.** The local-stack test sets up its year of chat and the test switch with `supabase db query`, in the local database only. Everything it checks goes through the app's own code, signed in as the test people.
- **Z7.** Part B's test "a message does not open yet: that is Part C" went. It has opened since Part C, and `open_found_test.dart` covers it and the message that isn't there.
- **Z8.** The timed search was run on a real local server, not on staging, which holds 16 crew messages. The phone steps put a year of chat on staging and time it by eye.

## Names added or changed

In `docs/names.json`, from Part A: `search_group`. No table, and no name retired. Strings: one block of `search…` words. Routes: `/search/<group id>` and, over it, `/search/<group id>/crew-chat/<group id>` and `/search/<group id>/chat/<event id>`, each with `?at=<message id>`.

## Known bugs and rough edges

- **A message sent from an old stretch with no connection** goes out when the phone is back, but if this phone has never opened that chat at its newest there is no copy to show it in: a toast says the chat couldn't load, and the message shows once Try again works.
- **No sign of a new message while an old stretch is open.** The chat counts as on screen, so no banner shows, and nothing on the arrow says something came.
- **A place's sheet stays open if Rounds+ ends under it.** Search closes once the sheet does.
- **After a very long scroll through an old stretch,** each live change reads all of it again, 100 messages at a time.
- **Two files are near the 1,000-line limit:** `chat_thread_controller.dart` (957) and `chat_body.dart` (926). The next feature to add to either splits it first; reading the past is the natural piece to move out.
- **"cafe" doesn't find "café"** (A2), and marks are worked out on the phone, so now and then a row has none.
- **`group_has_plus` tells anyone signed in whether a group has Rounds+,** if they have its id. It has since `plus-1` A, on purpose; both access audits named it.

## Done-when checks

"Passed" means in the tests. No line has been run on a phone.

1. **Events, messages and places within a second on a group with a year of history.** Passed: 8 to 25 ms through the real API with 2,900 crew messages (Z6); 15 to 65 ms in the database with 40,000 (Part A). **Not run:** phone step 3.1, with a phone's own connection.
2. **Never a result from a circle or event they aren't in.** Passed: `search_test.sql` and the access audit below. **Not run:** phone step 3.5.
3. **A free group has no search, and the server refuses; the same once Rounds+ ends, its days of grace excepted.** Passed: `search_glass_test.dart`, `open_found_test.dart`, `search_test.sql`, and the local-stack test for free, active, grace and ended. **Not run:** phone steps 1 and 6.
4. **In two groups, only the one with Rounds+ has the glass.** Passed: `search_glass_test.dart`. **Not run:** phone step 2.2.
5. **When Rounds+ starts, the glass appears without closing the app.** Passed: `search_glass_test.dart`, `open_found_test.dart`. **Not run:** phone step 2.1.
6. **A message result lands on the right message, also one more than 2,000 back.** Passed: `open_found_test.dart` on the screen with a fake server, and the local-stack test reading 2,900 messages on from the oldest, none missed or doubled. **Not run:** phone step 5.
7. **Screens match their boards, light and dark, on a small and a large phone and at the largest text size.** Passed against the goldens and the size tests, but for C7, C10 and C11. **Not run:** phone step 7.

## Checks at the close

On `dev` at `2a438ae`, with every part in, Dec 28, 2026:

- `python3 scripts/check_all.py`: clean. `python3 scripts/selftest.py`: 174 of 174. `flutter analyze` (Flutter 3.50.4, CI's): no issues.
- The database tests on a real local Supabase stack: 115 files, 5,930 checks, all passed. `supabase db lint`: no errors.
- The whole `flutter test`: GitHub's run on that commit, all eight parts green, with the Android build, the Edge Function tests and "Migrations and access tests".
- **Search against a real server** (Z6), through the app's own repositories, signed in: refused without Rounds+ and to someone outside the group, found with it and in its days of grace, refused once it ended; the message, the event and the place for one word; the oldest of 2,900 messages opened and read on to today.
- **The access audit** (`rls-auditor`): no leak. Seven people, two groups and 15 queries gave 302 results, every one readable by that person through the ordinary rules. Nothing comes back to someone removed from the group or a circle, or to a deleted account's old sign-in, and nobody finds a message they reported or one from a person they blocked. Secret Santa, birthday plans, wishlists and chip-ins are out of its reach, by reading the function. No way to bend it by its search path, a temporary table or 3,019 odd queries. It didn't test someone being removed while a search runs. A locked crew message can't be read round a found one either. Its one note is `group_has_plus`, above.
- **The review** (`reviewer`) against the plan and boards: every Builds line there, nothing from "Not yet", no rule broken. One must-fix (Z1) and four should-fixes: Z3 and Z5 fixed here; the message sent offline from an old stretch and the toast's picture (C7) are in `docs/handoff/open-questions.md`.

On `search-1/close`, with the fixes: `check_all.py` and `flutter analyze` clean; every test of chat, search, the free group's screens and the strings, and the chat and search board shots, passed, with no golden changed. The new tests for Z1 to Z4 fail without the fixes. GitHub runs the whole suite on the pull request.

**The tour.** No stop changes (the plan's "Tour:" line). Nothing a stop points at moved, and the glass can't be one: a free group doesn't have it.

## Where the next piece picks up

There is no `search-2`. What follows from this one:

1. **Caleb's phone steps** (`search-1-phone-steps.md`), and the defaults that wait on him (`docs/handoff/open-questions.md`).
2. **`photos-2`** changes the event chat's seven days to 30, which `V2SearchFoundEvent` already draws.
3. **Whatever next adds to the chat** splits `chat_thread_controller.dart` first.
