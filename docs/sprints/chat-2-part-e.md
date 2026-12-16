# Chat piece 2 · Part E · Polls

Built Dec 14, 2026 on `chat-2/crew`, from `docs/sprints/chat-2-plan.md`, Part E. The whole piece goes on one branch and one pull request into `dev` (Decided), so this part has no pull request of its own.

The close folds this note into `docs/sprints/chat-2.md`.

## What was built

- **10. The + button, Poll.** The crew chat's + menu now has Poll ("Ask a question with choices") first, then Ask who's free. An event chat gets its + beside the message box, and its menu holds Poll alone (`V2ChatAddMenu`, the event chat's state). Offline the + is dimmed, as Part D built it.
- **16. New poll** (`V2PollAsk`): the question, two choices to start, "Add a choice" up to `poll_choices_max_count`, an X on each choice while there are more than two, "People can pick more than one", the note, and Send poll. Send poll calls `start_chat_poll` for the chat it was opened in (`event_id` or `group_id`). The sheet closes, the thread goes to its newest, and the card arrives with the thread's Motion 21 rise, which is Motion 42's unfold.
- **17. The poll card** (`V2PollCard`), in both chats: "You asked" or "Priya asked" and the time, the question, "Pick one" or "Pick any", each choice with its bar, faces and count, and "6 of 12 voted". Your picks are filled plum with a tick. With Pick one a tap votes, a tap on another moves the vote, and a tap on yours takes it back. With Pick any each tap adds or takes back one pick. Every tap gives a light haptic. Votes land live over Realtime on `chat_polls` and `chat_poll_votes`; a heard delete means "read again". The bar grows, a face drops in and the count crossfades (Motion 42, `ChatCardChoice`); with Reduce Motion they crossfade. Offline the choices are dimmed and take nothing. A vote that fails goes back, with a toast and Retry.
- **In an event chat** the poll is the server's grey line, `event_messages` kind `system` with `data {line: 'poll', poll_id, actor_id}`. `ChatMessage.fromRow` reads it as a poll card. Any other system line this build doesn't know is still skipped, and so is a poll line without its `poll_id`.
- **18 and 19. Closing.** Holding a poll opens the hold menu with the card lifted: the reactions, Reply, Close (only for whoever asked, while it's open), Delete (for the asker) and Report (for everyone else). There is no Copy. Close calls `close_chat_poll`. A closed card shows at `closedOpacity`, takes no votes, and reads "Closed. Pumpkin won.", or "Closed. Pumpkin and Apple tied." (every choice that tied, "Pumpkin, Pecan and Apple" for three), or "Closed. No votes.". A close made on another phone lands live. The headcount's Close goes through the same shared path and still passes Part D's tests.

Boards: `V2ChatAddMenu` (event chat state), `V2PollAsk`, `V2PollCard` and their dark twins. Motion board: `MotionHeadcountFill` (Motion 42), reused.

## Schema changes

None. The part uses Part A's `start_chat_poll`, `vote_in_chat_poll` and `close_chat_poll`, its `chat_polls`, `chat_poll_choices` and `chat_poll_votes` tables, and the `app_config` keys `poll_choices_max_count` and `poll_choice_max_length`.

## Decisions made along the way

All default, waiting on Caleb.

- **E1.** An event chat's poll line reads as a message of kind `poll`. Its author is the line's `actor_id`, so "You asked", Close, Delete and Report work as they do on a crew chat's card. The phone's own copy of the chat keeps it as a `poll` row.
- **E2.** Each bar is its choice's share of the votes, as the board's widths are (4 of 6 is 67%). The headcount's bars are a share of the group.
- **E3.** In "N of M voted", N is the number of people who voted, and M is everyone who can read the chat: the chat's @ list plus you, and never fewer than N. For an event for a circle that means the circle's people.
- **E4.** A poll the reader can't read shows nothing. The server hides the poll of someone the reader blocked, but an event chat's grey line has no writer, so the line still arrives. Any other failed read shows "Couldn't load this." with Try again, as the headcount does (D9).
- **E5.** New poll is the app's standard sheet with its X, as the Ask sheet is (D10). The board draws Cancel. Its panel is on `bg`, as the board draws it (`showAppSheet(onBg: true)`, added after the review), so the choices group and the switch row stand out in light as in dark. The Ask sheet takes the same (V2HeadcountAsk draws `bg` too); both sheets' goldens were remade.
- **E6.** Send poll waits for a question and two filled choices. Empty choices are left out. The X shows only while there are more than two choices. Add a choice goes once there are `poll_choices_max_count`; while the limits load it has no maximum, and the server has the last word (RD069). Choices are capped at `poll_choice_max_length`. The question is capped at `event_title_max_length` (Part A's A5).
- **E7.** New poll's errors show under the question: no connection, refused words (23514), bad choices (RD069: "Check the choices and try again."), and a cancelled event (RD015). The same client id is sent on a retry.
- **E8.** A vote that meets a poll closed in the meantime (RD067) gets no toast. The card is read again and shows the result.
- **E9.** "You closed the poll", the grey line on `V2PollCard`'s Closed state, isn't shown. The server writes no line for a close, as Part D found for the headcount.
- **E10.** The message box's "Message" now shrinks to fit rather than break inside the word (`OneWordFits`, Sprint 1's decision 28). With the + beside it, it broke at the largest text on the smallest phone (`chat_sizes_test.dart`). At every other size it draws exactly as before, and the crew chat's goldens didn't move.
- **E11.** `V2ChatAddMenu`'s event chat state has no golden of its own. `scripts/check_board_shots.py` names each golden after a board file in `design/screens/`, one per board, so a second state of one board has no name it accepts. The golden stays Part D's crew state, now with Poll in it. The event chat's menu is checked by `start_chat_poll_test.dart`, and the event chat's + is drawn on the `V2PollAsk` and `V2PollCard` goldens. If Caleb wants a golden for each state, the check needs a rule for states first.
- **E12.** As the last message, a poll reads "Priya started a poll" on the event page's Chat card and on the crew chat card. A reply's quote of a poll reads "Poll". Polls take reactions in both chats (Part A's A9 and A10).
- **E13.** The choices group has `radius-lg`, as on the board. The switch row is an `AppListGroup` row with `radius-md`, also as on the board.
- **E14.** A choice shows at most four faces (`ChatCardAmounts.facesShown`, Part D), and its count gives the total. The board's Closed state draws six.
- **E15.** Two of Part D's tests checked the in-between state: no Poll in the menu, and no + in an event chat. They now check the plan's behaviour: Poll in the crew menu, and no Ask who's free in an event chat. A chat model test used `poll` as its example of a kind the build doesn't know. It now uses `cost`, and its row test still shows that a `poll` row without its id reads as unknown.

## Names added or changed

None in `docs/names.json`. The tables and server functions are Part A's. The new Dart names all start with `chat_poll`/`ChatPoll`. The date poll (`lib/features/poll/`, `date_poll_*`) is untouched.

## Outside `lib/features/chat_poll/`

- `lib/features/chat/`: the `poll` kind and `ChatPollCard` (`chat_message.dart`, `chat_card.dart`), the poll case in `ChatCardView` with the shared `_held` wrapper used for both cards, Poll in `chatAddItems` and `ChatBody._startPoll`, the poll's words in `chat_card_words.dart` and `chat_quote.dart`, `canTakeReaction`, and the message box's hint (E10).
- `lib/core/config/`: `ChatPollLimits`, `LimitsRepository.chatPollLimits`, `chatPollLimitsProvider`.
- `lib/core/theme/chat_card_amounts.dart`: `pollRemoveIcon`, `pollAddIcon`.
- `lib/core/widgets/icons/app_icons.dart` and `assets/icons/chat_poll.svg`: `AppIcons.chatPoll`, the board's three lines.
- `test/support/app_harness.dart` (`chatPolls:`, defaulting to `FakeChatPollRepository`), `test/support/fake_limits_repository.dart` (`fakeChatPollLimits`), `test/features/chat/chat_test_kit.dart` (`ChatWorld.chatPolls`).

## Known bugs and rough edges

- A poll the reader can't read (E4) still brings its day row into the thread, and it still counts toward the unread count the server keeps.
- Every count on the goldens is out of the fakes' seven, not the board's twelve.
- New poll's golden has no keyboard. The board draws the phone's own.

## Done-when checks

- **11.** In any chat, a poll of 2 to 6 choices can be sent, voted on with one pick or many, the vote changed and taken back, and the votes land live. **Passed** in widget tests on fakes. `start_chat_poll_test.dart` covers sending to the event chat and the crew chat, two to six choices, and Pick any. `chat_poll_card_test.dart` covers vote, move and take back, Pick any, and a friend's vote landing live. Live on two phones: phone steps 2 and 3.
- **12.** Whoever asked can close a poll or a headcount, and it shows the result and takes nothing more. Nobody else can. **Passed** for polls in `chat_poll_card_test.dart`: Close only for the asker, the win, tie and no-votes wording, no votes after closing, and a close landing live. The repository test reads RD068 as `notAsker`. For headcounts, Part D's `headcount_card_test.dart` still passes. Phone step 4.

## Phone steps

1. Sign in as Casey. Open Friendsgiving's chat. A + sits left of the message box. Tap it: a small menu with Poll alone. Tap Poll, type "Which pie?", fill Pumpkin and Pecan, tap Add a choice and add Apple, then Send poll. The card unfolds at the bottom of the thread, reading "You asked", "Pick one" and "0 of N voted".
2. On a second phone, sign in as Riley and open the same chat. Tap Pumpkin. On Casey's phone, within a few seconds, Pumpkin's bar grows, Riley's face drops in and the line reads "1 of N voted". On Riley's phone, tap Apple (the vote moves), then Apple again (it is taken back).
3. In The Usuals' crew chat, tap +: Poll, then Ask who's free. Start a poll with "People can pick more than one" on. It reads "Pick any", and two taps leave two choices filled.
4. As Casey, hold the poll from step 1: Close is offered. Tap it. The card dims and reads "Closed. Pumpkin won." (or names each choice that tied, or "Closed. No votes."), and its choices take no taps. As Riley, hold the same poll: Report, with no Close or Delete.
5. On a phone still on 1.5, open Friendsgiving's chat: no poll shows, and the chat still sends and receives (Part A's phone step 1).
6. Turn on Reduce Motion and repeat step 2: votes crossfade rather than grow or pop.
7. Airplane mode: the + and the poll's choices are dimmed and take no taps.

## Checks

- `flutter analyze`: no issues.
- `python3 scripts/check_all.py`: clean (1747 Dart files, 159 built boards).
- `flutter test test/features/chat_poll`: 34 passed.
- `flutter test test/features/chat_poll test/features/chat test/features/headcount test/features/events`: 709 passed. The two words tests were added after this run.
- `flutter test test/board_shots/board_shots_test.dart test/features/chat_poll test/core/config`: 367 passed. Every golden passes. The goldens added are the four for `V2PollAsk` and `V2PollCard`, light and dark. The look changes below were made again on purpose.

## Look changes

The event chat's + now sits left of its message box. Every event chat golden that shows the message box changed for that alone:

- `MvpChat`, `DarkChat`
- `MvpChatMenu`, `DarkChatMenu`
- `MvpChatMenuOwn`, `DarkChatMenuOwn`
- `MvpChatReported`, `DarkChatReported`
- `MvpChatMuted`, `DarkChatMuted`
- `MvpChatOffline`, `DarkChatOffline` (the + is dimmed)
- `MvpChatFailed`, `DarkChatFailed`
- `MvpChatAfter`, `DarkChatAfter`
- `MvpChatEmpty`, `DarkChatEmpty`
- `V2ChatHold`, `DarkV2ChatHold`
- `V2ChatHoldOwn`, `DarkV2ChatHoldOwn`
- `V2ChatReactions`, `DarkV2ChatReactions`
- `V2ChatReplying`, `DarkV2ChatReplying`
- `V2ChatReply`, `DarkV2ChatReply`
- `V2ChatReplyGone`, `DarkV2ChatReplyGone`
- `V2ChatMention`, `DarkV2ChatMention`
- `V2ChatNewBelow`, `DarkV2ChatNewBelow`

The `MvpChat*` boards have shipped (v1.5.0), so their goldens are their look. The + comes from the plan's Builds 10.

`V2ChatAddMenu` and `DarkV2ChatAddMenu`: the crew chat's menu now has Poll above Ask who's free, as the board draws it.
