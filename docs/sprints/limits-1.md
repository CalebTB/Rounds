# Raised limits piece 1 · Rounds+ opens the limits

Dates: Dec 25 to 27, 2026. Status: built and merged into `dev`; waiting on Caleb's phone steps. A piece has no sprint tag. It ships with 2.0.

Plan: `docs/sprints/limits-search-plan.md`, approved by Caleb on Dec 25, 2026 ("approved of all plans", 2:48 PM Central), with amendment 1 approved on Dec 27, 2026 (11:22 AM Central, card "Approve it"). The plan holds two pieces; this note is `limits-1`'s. `search-1` closes on its own.

- Part A · Limits on the server: [`limits-1-part-a.md`](limits-1-part-a.md) (`limits-1/server`, [PR 166](https://github.com/CalebTB/Rounds/pull/166), merged Dec 25, 8:08 PM Central)
- Part G · Groundwork: [`limits-1-part-g.md`](limits-1-part-g.md) (`limits-1/groundwork`, [PR 178](https://github.com/CalebTB/Rounds/pull/178), merged Dec 27, 12:58 PM Central)
- Part T · The emoji test on real phones: no note in the repo and never merged (`limits-1/emoji-test`). It passed on Caleb's iPhone and on an Android emulator on Dec 27, which let Part B start.
- Part B · Any emoji: [`limits-1-part-b.md`](limits-1-part-b.md) (`limits-1/reactions`, [PR 188](https://github.com/CalebTB/Rounds/pull/188), merged Dec 27, 2:43 PM Central)
- Part C · The other limits: [`limits-1-part-c.md`](limits-1-part-c.md) (`limits-1/screens`, [PR 187](https://github.com/CalebTB/Rounds/pull/187), merged Dec 27, 3:02 PM Central)
- The Join: [`limits-1-join.md`](limits-1-join.md) (`limits-1/limits`, [PR 192](https://github.com/CalebTB/Rounds/pull/192), merged Dec 27, 3:54 PM Central)

The close is on `limits-1/close`; phone steps in [`limits-1-phone-steps.md`](limits-1-phone-steps.md). Nothing has been run on a phone. The iPhone app was built once for the simulator at the close, which is the first time the new iPhone code was compiled.

## What was built

The limits the app has today stay for free groups, and a group with Rounds+ gets more. A free group is never told what it doesn't have (Caleb, Dec 27): no line, lock, card or hint at any limit.

| Limit | Free, as before | Rounds+ |
| --- | --- | --- |
| Crew chat | Clears after a year | Kept while the group has Rounds+ |
| Reactions | Six | Any emoji |
| Wishlist | 10 links | 30 |
| Chat poll | 6 choices | 12 |
| Find a date | 5 days | 10 |

**On the server** (Part A, Builds 1, 2 and 7). `group_limit(group_id, key)` is the one place a limit is read: `app_config`'s key, or its `plus_` key while `group_has_plus` says yes. `group_limits(group_id)` is what a phone asks. The nightly clear skips a group with Rounds+. When Rounds+ ends the limits go back at once; what is over them stays and is refused only when something is added; crew messages older than a year lock, open again on renewal, and are deleted 60 days after the pass ended and never sooner than 14 days after a grey line in the chat says so.

**The phone's one place to ask** (Part G), in `lib/core/config/`: `groupLimitsProvider(groupId)`, `groupHasPlusProvider(groupId)`, which answers first from what the phone remembers, and `liveGroupLimitsProvider(groupId)`, which a screen wraps in `WhileShown` to stay current. The crew chat's copy on the phone goes by its group's limits, so a kept chat is no longer dropped at start-up and locked messages leave the copy. Part G also copied the 49 approved boards, their dark twins and six motion boards into `design/`, for this piece and `search-1`.

**Any emoji** (Part B, Builds 3, Motion 74; `V2ReactMore`, `V2ReactMoreOwn`, `V2EmojiPick`, `V2EmojiPickDroid`, `V2EmojiLetters`, `V2EmojiReacted`, `V2EmojiYours`, `V2EmojiWho`). Where a chat's group has Rounds+, the hold menu's row ends in a seventh spot. It opens the phone's own emoji keyboard on iPhone (`ios/Runner/EmojiKeyboard.swift`) and Google's emoji picker on Android (`EmojiPicker.kt`, `androidx.emoji2:emoji2-emojipicker` 1.7.0), both behind one interface, `EmojiKeyboard`. One emoji becomes your reaction in place of the one you had; the six stay one tap away; your own emoji sits lit in the spot and a tap takes it back. A letter typed shows "That's a letter. Tap ☺ on your keyboard for emoji." and sends nothing. The notification reads "Sam reacted 🥧: I'll bring the pie." An event's chat goes by its event's own group, and a one-off has the six.

**The other limits** (Part C, Builds 4 to 7, Motion 75):

| What people see | Boards |
| --- | --- |
| New poll takes 6 or 12 choices; its title and Send poll stay put while the choices scroll | `V2PollAskEight`, `V2PollAskTwelve`, `V2PollAskTwelveLarge` |
| A poll's card past six choices shows six and "and 6 more choices", which opens the rest in place | `V2PollCardTwelve`, `V2PollCardTwelveOpen`, `V2PollCardTwelveLarge` |
| Your wishlist takes 10 or 30 links, and past 10 folds under "Show all 22 links" | `V2WishMany`, `V2WishManyOpen`, `V2WishLapsed` |
| Find a date offers 5 or 10 days, five to a row | `V2DaysFull`, `V2DaysTen`, `V2DaysTenLarge` |
| The vote and pick cards at ten days | `V2DaysTenVote`, `V2DaysTenVoteLarge`, `V2DaysTenPick` |
| Everyone's answers past five days: the names stay put while the days slide | `V2DaysTenGrid`, `V2DaysTenGridEnd`, `V2DaysTenGridLarge` |
| The crew chat says "Messages are kept" with Rounds+; a group whose Rounds+ ended sees the locked line and the warning | `V2CrewChatKept`, `V2CrewChatKeptEmpty`, `V2CrewChatLocked`, `V2CrewChatClearing` |

**The Join** made the crew chat's locked line open Rounds+ the way the rest of the app does (`openRoundsPlus`; Group settings until `plus-1` builds the Buy screen), fixed that call for a screen that covers the tabs (J1), and added tests of Parts B and C in one crew chat.

Thirty boards are built, each with its light and dark golden and its entry in `docs/built-boards.json`: 60 new goldens, and no shipped golden changed.

**From the close** (no golden changed):

- **The seventh spot fades into its waiting slot** (Z1, the review's one must-fix). It snapped: the spot is a button while closed and only a label while open, and that change threw the fade away with it. `lib/features/chat/chat_emoji_spot.dart` now keeps the fade's state across the change. Motion 74 draws the fade, "the slot opens".
- **The connection going with the emoji keyboard open puts the keyboard away** (Z2, `chat_hold_menu.dart`), and the row says "You're offline. Reactions come back when you are.", as it does for the six. Before, an emoji picked then flew and was dropped without a word.
- **An emoji is given even if its message's row left the thread during the flight** (Z3, `chat_held_message.dart`, `chat_reacting.dart`). Before, it was dropped.
- **The bring list's Add tile under Reduce Motion** (Z4, `lib/features/bring/screen/bring_add_tile.dart`). Opening it failed a check inside Flutter in debug builds. It now takes its height at once, the way Part C's lists do.
- **Part G's test has a name that is true** (Z5): "opening an event's chat asks for no group's limits: it asks only once its hold menu opens".

## What was left out, and why

- **The plan's "Not yet":** any line, lock, card or hint about Rounds+ at a limit; more than one reaction each; any emoji in one-offs; a longer Secret Santa list; the event chat's 30 days, which is `photos-2`'s. The review found none of them built.
- **The Buy screen.** The locked line opens Group settings until `plus-1` builds it.
- **The boards' small line under the open spot** ("pick any emoji") and any words for someone whose emoji keyboard is off (Caleb, Dec 27).
- **The spec's `wishlist_items` row** still says up to 10 links. Caleb's yes on Dec 25 covered the settings, reaction and crew chat rows only.
- **The boards' wrong color name** (G10): fixed at the close, on Caleb's yes (Z7).
- **Board shots as screenshots** (`/board-shots`): after 2.0 ships.

## Schema changes

All in Part A. Nothing later in the piece touches the database.

- `20261225233000_plus_limits.sql`: no new table. `app_config` keys `plus_wish_links_max_count` (30), `plus_poll_choices_max_count` (12), `plus_poll_max_days` (10), `crew_chat_lapse_days` (60), `crew_chat_warn_days` (14). Functions `group_limit`, `wishlist_limit`, `group_limits`, `is_emoji`, `group_plus_until`, `crew_chat_locks_before`, `crew_chat_locked`, `my_locked_crew_chats`, `crew_chat_clears_at`, `refuse_locked_crew_message`. Changes `react_to_message`, `react_to_group_message`, `start_chat_poll`, `create_poll`, `enforce_poll_max_days`, `wishlist_place_item` and `clear_old_group_chats`; the read policies of `group_messages` and `chat_polls`; the reaction check on both reaction tables. New error RD105 `plus_only`.
- `20261225233500_locked_crew_cards.sql`: changes `refuse_locked_crew_message`, and adds its triggers on `headcounts` and `chat_polls`.
- `20261225234000_search_skips_locked.sql`: `search_group` leaves out locked messages. `search-1` A2 (`20261227180000_search_asks_for_plus.sql`) changed `search_group` again and kept that.

All three are on staging since PR 166 merged. None is on live.

## Decisions made along the way

The plan's Decided 1 to 22 stand. These are the parts' defaults, each waiting on Caleb unless it names him. The full wording is in each part note.

Part A:

- **A1.** A wishlist takes the best limit of the groups its owner is in.
- **A2.** Secret Santa's wish lists stay at 10 links.
- **A3.** Any emoji works in the crew chat and in the group's event chats. A one-off has the six.
- **A4.** An emoji given with Rounds+ stays after it ends. It can be taken back or changed for one of the six.
- **A5.** The warning is a grey line in the crew chat, 14 days before the first message goes, with no notification.
- **A6.** A refund, or the buyer leaving in Apple's grace days, starts the 60 days then.
- **A7.** A locked message can still be taken away by whoever wrote it, and so can your own reaction, answer or vote.
- **A8.** A year after the pass ended the group is a free group like any other.

Part G:

- **G1.** Part G built the remembered answer of Decided 18.
- **G2.** Forgetting at sign-out is the memory's own job; the sign-out flow is untouched.
- **G3.** A kept crew chat's copy on the phone clears a year from the last time it was read online.
- **G4.** Pass changes are heard for every group the person can read.
- **G5.** Screens keep the limits current with `WhileShown`.
- **G6.** The providers take a group id that is never null.
- **G7.** Locked messages are left out when the copy is written.
- **G8.** The fakes are wired into the shared test harness.
- **G9.** The limits are kept per person and group.
- **G10.** The contrast test held one more pair, `onMint` on `rose`, until the boards named `on-rose`. They do now, and the pair is gone (Z7).

Part B:

- **B1.** A reaction is one of two kinds in the code, the six or an emoji.
- **B2.** A heart with and without its color mark is one reaction on the phone.
- **B3.** The phone checks "is this one emoji" with the server's own rule, and a test compares the two.
- **B4.** An emoji badge shows its count from 2, like the six. The boards draw a "1" beside a single emoji.
- **B5.** Who reacted keeps its shipped look.
- **B6.** The seventh spot shows when the group has Rounds+, or when an emoji of yours is on the message. Tapping your lit emoji takes it back and closes the menu.
- **B7.** With the keyboard open, a tap outside closes the whole menu, and each of the six still works.
- **B8.** The message lifts only as far as needed. On Android the panel is 302 points plus the bottom inset, and never more than 55% of the screen.
- **B9.** The emoji is given as its flight lands.
- **B10.** Under Reduce Motion the message still moves clear of the keyboard.
- **B11.** An emoji refused because Rounds+ ended is put back quietly and nothing is said.
- **B12.** The notification has no app version gate.
- **B13.** An event's chat asks whether its group has Rounds+ the first time its hold menu opens.
- **B14.** Google's picker is a blank panel in the Android golden, and the iPhone goldens leave the keyboard's room empty.
- **B15.** The Android picker's theme is a new resource file.

Part C:

- **C1.** Where a list folds comes from the free numbers in `app_config`.
- **C2.** New poll pins its title and Send poll. The shared sheet gained `pinnedHeader`, off for every other sheet.
- **C3.** A poll card that opens at the thread's newest grows upward.
- **C4.** The wishlist folds to nine links and Add.
- **C5.** Show fewer on the wishlist takes the extra tiles away at once.
- **C6.** Find a date waits for the group's first limits read before it shows.
- **C7.** If Rounds+ ends while more than five days are offered, Send is off until the list is back to five.
- **C8.** Everyone's answers slides only past the free number of days.
- **C9.** The locked line shows when locked messages were left out, when the thread is empty, or once the oldest page is reached.
- **C10.** One line in `chat_thread_controller.dart`: when a lock lifts, the thread asks for older pages again.
- **C11.** Date tiles keep the app's rule on the ten-day screens: the weekday inside the coming week, the month after it. The boards draw the weekday on all ten.
- **C12.** Tapping the locked line opens Group settings until the Buy screen exists.
- **C13.** Two shared pieces are new: `lib/core/widgets/button/fold_line.dart` and `lib/core/widgets/motion/moves_along.dart`.
- **C14.** The shots use marks whose totals add up, where two totals on `V2DaysTenGrid` don't.
- **C15.** `V2CrewChatClearing`'s shot uses a free group's limits with the warning line in the thread.
- **C16.** Until a crew chat's limits are read, its words go by what the phone remembers.
- **C17.** Names in Everyone's answers are measured in the font they are drawn in.

The Join:

- **J1.** From a screen that covers the tabs, another group's settings are gone to, not pushed (`lib/features/photos/locked/open_rounds_plus.dart`).
- **J2.** `openRoundsPlus` stays in the Photos folder until `plus-1` B rewrites it.
- **J3.** `docs/SOURCES.md` lists the Rounds · Search canvas.
- **J4.** The Join ran no review and no whole test suite; the close did.

The close:

- **Z1.** The seventh spot's fade is fixed here, because Motion 74 draws it and the app didn't do it. A test now catches the spot halfway.
- **Z2.** Going offline with the emoji keyboard open puts it away. The other choice was to keep it up and say nothing when the emoji is dropped.
- **Z3.** A picked emoji is given even when its row has gone. Only the "Couldn't save your reaction" toast needs the row, so that alone is lost.
- **Z4.** The bring list's Add tile is fixed here though it is not this piece's file: Part C's note handed it to the close, and it is six lines with a test.
- **Z5.** Part G's test was renamed and not changed.
- **Z6.** The iPhone app was built on the Mac mini for the simulator (`flutter build ios --simulator --debug`, Flutter 3.50.1, Xcode 26.3, `dev` at `118b2dc`), in a throwaway copy that was removed afterwards. It built first time, with no warning in `EmojiKeyboard.swift` or `AppDelegate.swift`. It was not run.
- **Z7.** G10 is fixed, on Caleb's yes (Dec 27, 4:10 PM Central, the card "Fix the wrong color name on the new Chat boards, on the canvas and in design/?", "Yes, fix the boards"). It was 19 board files, not nine: the nine screens in light and in dark and `MotionAnyEmoji`, each naming `on-mint` on Casey's rose avatar where `on-rose` was meant. The two are the same color in both themes, so no board looks different. The one name changed, by script, in `design/` in one commit that starts "Design:", and in the same 19 files on the Rounds · Chat canvas; the extra pair left `test/theme/token_contrast_test.dart`.
- **Z8.** Three things the review named were left as they are, each with its reason, and are in `docs/handoff/open-questions.md`: New poll's Send after Rounds+ ends (it needs new words), the locked line over a part copy while offline (the files are `search-1` C's now), and seven spots on the narrowest phone.

## Names added or changed

In `docs/names.json`, all from Part A: the ten functions listed under "Schema changes". No table. No name was retired.

Strings: `chatReactMoreLabel`, `chatEmojiPickLabel`, `chatEmojiLetterHint`, `pushChatReactionEmojiTitle`, `pushChatReactionEmojiBody` (Part B); `limitsPollMoreChoices`, `limitsShowFewer`, `limitsWishShowAll`, `limitsChatKept`, `limitsChatKeptEmpty`, `limitsChatLocked`, `limitsChatClearing` (Part C). Two platform channels: `rounds/emoji_keyboard` and the view `rounds/emoji_picker`.

## Known bugs and rough edges

- **The iPhone emoji keyboard has never run.** It compiles (Z6). Whether the hidden field opens the emoji keyboard inside the finished app, and whether the message follows the keyboard's height, is phone step 2.
- **A real Android phone is still owed** for Google's picker (Caleb, Dec 27: "An emulator now, a real phone later"). Smooth scrolling is the open question: phone step 3.6.
- **Another company's keyboard on iPhone** was never tried: phone step 2.7.
- **Goldens can't show emoji.** The test font has none, so every emoji is an empty box in the pictures: phone step 2.3.
- **New poll after Rounds+ ends with more than six choices filled in:** Send stays on, the server refuses, and the sheet says only "Check the choices and try again." Find a date turns Send off in the same case and says "up to 5". New poll has no such line to show.
- **Offline, in a group whose Rounds+ ended, the locked line can sit over a part of the chat.** When the phone's copy holds only the newest page, the line can show above last week's messages while older, unlocked ones exist on the server. Found by reading the code (`chat_thread_controller.dart`, `chat_body.dart`), not seen.
- **Seven spots on the narrowest phone.** At 320 points wide the row scales down so each spot is about 39 points, under the 44 the app keeps for a tap. Nothing overflows.
- **"One emoji" on the server lets a few odd things through,** for a Rounds+ group only: several emoji joined by the invisible joiner, which a phone may draw as a row; an emoji followed by a skin tone it doesn't take; © and ™; a pair of letters that is no country's flag. The phone uses the same rule (B3).
- **The crew chat on the smallest phone at the largest text** overflows by 63 points, as it did before this piece.
- **At the largest text a long choice in New poll** scrolls sideways in its field rather than wrapping.
- **From another group's crew chat the locked line closes the chat** (J1), and there is no way back but opening it again.
- **`chat_body.dart` is 768 lines** and now carries the lapse's logic beside the chat's own. `chat_hold_menu.dart` is 591. Both are under the limit, and both would split well.
- **A pass change is not checked against a real server.** The listening on `group_passes` has no test: phone steps 4.5 and 6.
- **The day lines in the crew chat** read "Nov 28, 2025" where `V2CrewChatLocked` draws "Fri, Nov 28, 2025". That is the chat's rule from before this piece.
- **A locked poll or question can be handed back to its own sender** on an identical repeated send, and a locked message can still be reported by someone whose phone remembers its id (Part A; both on purpose).

## Done-when checks

"Passed" means in the tests on `dev`. No line has been run on a real phone.

1. **Each limit holds on the server for free and Rounds+ groups.** Passed: `plus_limits_test.sql`, at the limit and one over, for free, Rounds+, grace days, lapsed, another group and a one-off; run again at the close with every other database test.
2. **Nothing a free group can do today is taken away.** Passed: tests reach six choices, ten links and five days as a free group; every older database test passes unchanged; no shipped golden changed. **Not run:** phone step 1.
3. **The crew chat of a Rounds+ group keeps a message older than a year, with the clock moved.** Passed: the clear run as of now, ten days on and five years on. **Not run:** phone step 6.1.
4. **A free group that never had Rounds+ sees nothing about it.** Passed: tests open the hold menu, New poll, the wishlist, Find a date and the crew chat at their limits and look for the word and the seventh spot, on screen and for a screen reader; the close's review searched every string and label again. **Not run:** phone step 1.
5. **When a group gets Rounds+ the limits rise and the seventh spot shows without closing the app; when it ends, they go back.** Passed in tests for each screen and for both parts in one crew chat. **Not run:** phone steps 4.5, 4.6 and 6.
6. **On a real iPhone and a real Android phone, an emoji lands and shows for everyone else, and a letter sends nothing.** **Not run.** Phone steps 2 and 3. The emoji test passed on Caleb's iPhone and an Android emulator before the build, on a throwaway app.
7. **A group whose Rounds+ ended sees the two grey lines with the right day, and no other group does.** Passed in tests, the day in the phone's own time zone. **Not run:** phone steps 6.3 to 6.6.
8. **Someone else's emoji reaction to your message sends a notification with the emoji in it.** Passed for the words (`words_test.ts`). **Not run:** the delivery, phone step 5.
9. **Screens match their boards, light and dark, on a small and a large phone and at the largest text size.** Passed against 60 goldens and the size tests, but for the emoji themselves, the recorded defaults (B4, B5, C11) and the rough edges above. **Not run:** phone step 7.

## Checks at the close

On `dev` at `118b2dc`, with all five pull requests in, Dec 27, 2026:

- `python3 scripts/check_all.py`: clean (names, references, 2,420 Dart files, release guards, push words, 306 built boards, the tour's nine stops). `python3 scripts/selftest.py`: 174 of 174.
- `flutter analyze` (Flutter 3.50.4, CI's): no issues.
- The database tests, on a scratch Postgres 16 with pgTAP built from every migration: 115 of 115 files, 6,088 checks, all passed.
- The whole `flutter test`: GitHub's run on that commit, all eight parts green, with the Android build, the Edge Function tests and "Migrations and access tests".
- **The iPhone build** (Z6): built for the simulator on the Mac mini, no error, no warning in the two new Swift files.
- **The access audit** (`rls-auditor`), over Part A's three migrations and what later pieces changed on top: nothing a non-member or a signed-out caller can read; no way over the poll, date or wishlist limits by any write path; no way to read, find, vote on, answer, react to or build on a locked message, poll or headcount; no way for a member to run the clear or stop the warning. It confirmed with probes that a member can take back their own vote, answer or reaction on a locked card, which is A7, and it found the odd "one emoji" cases under "Known bugs". Realtime was not tested: the scratch database has no Realtime server, and its table rules are the ones probed. It also noted, outside this piece, that `pass_tokens`, `event_photo_trash` and `pass_charges` have row-level security on and no policy, which denies every phone and looks meant; and that on staging, where the test switch is on, `set_test_plus(…, 'off')` makes a group one that never had Rounds+, so its year-old messages are cleared that night with no warning. The phone steps say to use `'lapsed'`.
- **The review** (`reviewer`, two passes: Part B, and Parts G, C and the Join with the whole-piece questions) against the plan: nothing from "Not yet" is built; every Builds line is there; no file changed by two parts lost anything; all 30 boards have both goldens and their entry in `docs/built-boards.json`; nothing reads `with_plus`, and no place with a group reads a raw limit; no word about Rounds+ reaches a free group on screen or through a screen reader; no value outside the theme. **One must-fix,** the seventh spot's fade, fixed here (Z1). Its should-fixes are Z2, Z3 and Z4, fixed here, and the three in Z8, left with their reasons. The Swift, the Xcode project entries and the Kotlin were read line by line against the Dart side and nothing was found.

On `limits-1/close`, with the fixes: `check_all.py` and `flutter analyze` clean; every board shot and the tests round the piece, 3,715 of 3,715, with no golden changed. They were run here on the branch only: `dev` itself is covered by GitHub's whole run above. GitHub runs the whole suite on the pull request.

**The tour.** No stop changes (the plan's "Tour:" line). Nothing a stop points at moved, and nothing this piece ships would beat a stop in `docs/tour-pick.md`: the seventh spot is Rounds+ only and inside a hold menu.

## Where the next piece picks up

There is no `limits-2`. What follows from this one:

1. **Caleb's phone steps** (`limits-1-phone-steps.md`), with a real Android phone for the picker, and the defaults that wait on him (`docs/handoff/open-questions.md`).
2. **`search-1` C** is being built from `dev` with this piece in it. It owns `chat_body.dart` and `chat_thread_controller.dart`, where the offline locked line (under "Known bugs") would be fixed.
3. **`plus-1` B (the Buy screen):** `openRoundsPlus` has three callers, the locked Photos page, the Photos line after Rounds+ ends and the crew chat's locked line, which covers the tabs. The Buy screen must open over all three, and the function can move out of the Photos folder then (J2).
