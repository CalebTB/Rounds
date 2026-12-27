# Raised limits piece 1 · Part C · The other limits

Built Dec 27, 2026 on `limits-1/screens`, from the approved raised limits and search plan with amendment 1 (Caleb, Dec 27, 2026), Part C. The plan is `docs/sprints/limits-search-plan.md`. Cut from `dev` at `97c875d`, which has Part G (pull request 178, merged), with `dev` at `1d7c7f3` merged in (the menus' new look, the photos' close, the pill beside the title). Pull request 187 into `dev`: "Limits 1 · Part C: longer polls, wishlist, Find a date and the crew chat's lines".

The close folds this note into the piece's own note.

## What was built

Builds 4 to 7 on the phone and Motion 75, from 22 boards and their dark twins.

- **New poll** (`V2PollAskEight`, `V2PollAskTwelve`, `V2PollAskTwelveLarge`). Takes as many choices as the chat's group has: 6, or 12 with Rounds+. At that many, Add a choice just goes. A new choice opens above Add and the sheet keeps to it. The title and Send poll stay put while the choices scroll between them. The number follows the group's pass while the sheet is up.
- **A poll's card** (`V2PollCardTwelve`, `V2PollCardTwelveOpen`, `V2PollCardTwelveLarge`). Past six choices it shows six and "and 6 more choices", which opens the rest in place; "Show fewer" folds them back.
- **Your wishlist** (`V2WishMany`, `V2WishManyOpen`, `V2WishLapsed`). Takes the person's own best number from all their groups: 10 links, or 30. Past 10 it folds under "Show all 22 links". A list over its number after Rounds+ ends keeps every link and loses only Add.
- **Find a date** (`V2DaysFull`, `V2DaysTen`, `V2DaysTenLarge`). Offers up to the group's own days, 5 or 10, five to a row. A new day opens in place and Add glides along.
- **The poll's vote and pick cards** at ten days (`V2DaysTenVote`, `V2DaysTenVoteLarge`, `V2DaysTenPick`). They held ten rows as they were; no code changed.
- **Everyone's answers** (`V2DaysTenGrid`, `V2DaysTenGridEnd`, `V2DaysTenGridLarge`). Past five days the names stay put while the days slide, a whole day at a time, fading into the card at the side more days wait on.
- **The crew chat** (`V2CrewChatKept`, `V2CrewChatKeptEmpty`, `V2CrewChatLocked`, `V2CrewChatClearing`). With Rounds+ the small line at the top and the empty chat say "Messages are kept". A group whose Rounds+ ended sees two plain grey lines: where locked messages start, "Older messages are locked until Rounds+ is renewed. They're deleted on Thu, Jan 14.", which opens Group settings on a tap; and the server's `chat_clearing` warning, "Without Rounds+, messages over a year old are deleted on Thu, Jan 14." The day is the phone's own.

A free group sees none of it: its limits, its words and its screens are as they were, and no screen names Rounds+ at a limit.

## What was left out, and why

- The plan's "Not yet": any line, lock, card or hint about Rounds+ at a limit; a longer Secret Santa list; event chat's 30 days.
- `openRoundsPlus` is not in `dev` in a form this part can call from the crew chat, so the locked line opens Group settings through a stand-in in `chat_body.dart` (`_openRoundsPlus`). The Join swaps it (C12).
- The tour: no wrapped control moved, renamed or went.

## Schema changes

None.

## Decisions made along the way

All are defaults, waiting on Caleb, unless they say otherwise.

- **C1. Where a list folds comes from the free numbers** in `app_config` (6 choices, 10 links, 5 days), the same ones a free group is held to. Until they are read, nothing folds or slides.
- **C2. New poll pins its title and Send poll**, as its three boards draw. The shared sheet had no way to, so it gained one optional setting, `pinnedHeader`, off for every other sheet (coordinator's yes, Dec 27; an edit outside C's files: `app_sheet_panel.dart`, `app_sheet_route.dart`). Send poll follows the rule every pinned button has: when it would take more than its share of the room, as at the largest text on a small phone with the keyboard up, it scrolls with the choices.
- **C3. A poll card that opens at the thread's newest grows upward**, the thread staying on its newest; further up the thread the question stays where it is. Whether a card is open is kept only while the chat is.
- **C4. The wishlist folds to as many tiles as a free list has**: nine links and Add, or ten links when there is no Add. The eleventh link folds it. A link added while it is folded keeps it folded. A new link fades in.
- **C5. Show fewer on the wishlist** takes the extra tiles away at once while the height closes over them.
- **C6. Find a date waits for the group's first limits read** before it shows, so Add never flickers. A new day opens from its middle by a clip, not a scale, so its words never change size.
- **C7. If Rounds+ ends while more than five days are offered**, the days stay, Add goes, and Send is off until the list is back to five. The hint says "up to 5".
- **C8. Everyone's answers slides only past the free number of days.** Columns are as wide as five days get. At large text the names take up to half the card, and give up their faces before they shrink.
- **C9. The locked line shows** when locked messages were left out, when the thread is empty, or once the oldest page is reached. After a renewal it folds away and the older messages fade in.
- **C10. One line in `chat_thread_controller.dart`** (coordinator's yes, Dec 27; outside C's files): when a lock lifts, the thread asks for older pages again. Without it a renewed chat showed no older messages until it was opened again. Test: "once Rounds+ is renewed the line folds away, the older messages come back and the top says they are kept".
- **C11. Date tiles keep the app's rule** on the vote card, the pick card and Everyone's answers: the weekday inside the coming week, the month after it. The ten-day boards draw the weekday on all ten.
- **C12. Tapping the locked line opens Group settings** until `plus-1` builds the Buy screen, as the plan says.
- **C13. Shared pieces made new, outside C's files:** `lib/core/widgets/button/fold_line.dart` (the "Show all" line, used by the poll card and the wishlist) and `lib/core/widgets/motion/moves_along.dart` (a child gliding to its new place, used by the wishlist's and Find a date's Add). New files in owned folders: `chat_poll_more.dart`, `chat_locked_line.dart`, `offered_day_arrives.dart`, `answers_slide.dart`, `answers_grid_row.dart`, `answers_sliding_grid.dart`.
- **C14. The boards' data.** Two totals on `V2DaysTenGrid` don't add up to its marks; the shots use marks whose totals match the vote and pick boards (4, 5, 3, 3, 4, 2, 1, 3, 2, 0). The boards' cast is the seven test people.
- **C15. `V2CrewChatClearing`'s shot uses a free group's limits** with the warning line in the thread, so it shows the warning alone, as the board does.
- **C16. Until a crew chat's limits are read, its words go by what the phone remembers** (`groupHasPlusProvider`): a kept chat opened offline says "Messages are kept", not that it clears. A phone that remembers nothing shows a free group's line until the server answers, as Decided 18 has it.
- **C17. Names in Everyone's answers are measured in the font they are drawn in** (`answers_name.dart`, older code). Tests measured them in the test font, so their pictures drew names smaller than a phone does. No shipped golden changed; `V2DaysTenGridLarge` now shows what a phone shows.

## Names added or changed

No table or server function. Seven strings in `lib/l10n/app_en.arb`: `limitsPollMoreChoices`, `limitsShowFewer`, `limitsWishShowAll`, `limitsChatKept`, `limitsChatKeptEmpty`, `limitsChatLocked`, `limitsChatClearing`.

## For the other parts

- **The Join:** swap `_openRoundsPlus` in `lib/features/chat/chat_body.dart` for the real `openRoundsPlus`. `places-1` may add its one call in `lib/features/poll_form/poll_form_page.dart`, which this part did not touch.
- **Any sheet that wants a pinned title:** `showAppSheet(pinnedHeader: true)` keeps the header put and hands the scrolling to the content, which gets the height left under it. `places-1` B's tall sheet can build beside it: the default path is unchanged.
- **Test kits gained helpers:** `wishlist_kit.dart` (`manyWishes`, group limits in `pumpYourWishlist`), `chat_poll_kit.dart` (`twelvePies`), `answers_support.dart` (`tenDayGameNight`), `poll_form_support.dart` and `board_world.dart` (`groupLimits`), `chat_test_kit.dart` (`groupPlus`, what the phone remembers). `test/core/widgets/sheet_test.dart` gained the pinned header's tests.
- **One test changed its meaning:** in `start_poll_screen_test.dart`, the most days now come from the group's own limits, not `app_config` alone.
- **For the close:** `lib/features/bring/screen/bring_add_tile.dart` gives `AnimatedSize` a zero duration under Reduce Motion, which asserts when its size changes; this part met the same in its own files and fixed it there only.

## Known bugs and rough edges

- The crew chat on the smallest phone (320 by 568) at the largest text overflows by 63 points. It does on `dev` without this part. This part's large-text crew chat tests run on the everyday and the largest phone.
- At the largest text a long choice in New poll scrolls sideways in its field rather than wrapping.
- C5: Show fewer on the wishlist is abrupt.

## Done-when checks

- **2. Nothing a free group can do today is taken away.** Passed. Tests open New poll, the wishlist and Find a date as a free group and reach six choices, ten links and five days; the board shots show no shipped screen changed.
- **4. A free group sees nothing about Rounds+.** Passed. A test opens New poll, the wishlist, Find a date and the crew chat at its limit and looks for the word.
- **5. Limits rise when a group gets Rounds+ without closing the app, and go back when it ends.** Passed in tests for New poll, the wishlist, Find a date and the crew chat's line. Phone step 5 for the real thing.
- **7. A lapsed group sees the two grey lines with the right day, and no other group does.** Passed in tests, the day in the phone's own time zone. Phone step 6.
- **9. Screens match their boards, light and dark, small and large phone, largest text.** Passed against 44 goldens and the size tests, but for C11 and the rough edges above. Each light golden was held beside its board; the dark ones were looked over, not held beside theirs. Phone steps 1 to 4.

## Phone steps

Use the test switch from `plus-1` A to give The Usuals Rounds+ and take it away.

1. As Sam, with Rounds+ on, open an event chat, +, Poll. Add choices to twelve. See the title and Send poll stay while the choices scroll, Add a choice go at twelve, and nothing about Rounds+. Send it.
2. On the card see six choices and "and 6 more choices". Tap it: the rest open in place. Tap "Show fewer".
3. In You, add wishlist links past ten. See the list fold under "Show all 11 links", open and fold again.
4. Start Find a date and offer ten days: five to a row, Add gone at ten. Send it, vote as two people, open Everyone's answers and slide the days: the names stay put.
5. With New poll open at six choices in a free group, turn Rounds+ on: Add a choice comes back without closing the sheet. Turn it off: it goes.
6. In the crew chat with Rounds+ on, see "Messages are kept". End Rounds+ with messages over a year old: see "Messages clear after a year", the locked line with its day, and that a tap opens Group settings. In another group see neither line.

## Checks

On this branch, Dec 27, 2026, with CI's Flutter (stable 3.50.4):

- `flutter analyze`: no issues.
- `python3 scripts/check_all.py`: clean (names, references, Dart, release guards, push words, 298 built boards, the tour's 9 stops).
- Tests for what changed (`test/features/chat`, `chat_poll`, `poll_form`, `poll_answers`, `birthday/wishlist`, `poll`, `you`, and `test/core/widgets/sheet_test.dart`): 769 passed, after `dev` was merged in.
- The `reviewer` pass: no must-fix. Its findings were fixed here: C16, C17, a fade's curve that was made again on every rebuild (`chat_thread_view.dart`), and size tests for the vote and pick cards at ten days (`test/features/poll/poll_ten_days_test.dart`).
- `test/board_shots/board_shots_test.dart`: every board passes, light and dark, 44 of them new; no existing golden changed.
- After limits-1 Part B (PR 188) merged into `dev` and `dev` was merged in here: `flutter analyze` and `check_all.py` clean (306 built boards), the chat, chat poll and sheet tests pass (420), and all 606 board shots pass. Part B's eight boards are shot in the crew chat of a group with Rounds+, so their 16 goldens (`V2Emoji*`, `V2ReactMore*` and their dark twins) were made again: the line under the title now reads "Messages are kept" where it read "Messages clear after a year". Nothing else in them moved.
- Database tests: not run; nothing in `supabase/` changed. The full suites run on GitHub.
