# Chat piece 1 · Part E · Replies, mentions and the pill

Built Dec 13, 2026 on `chat-1/tools`, pull request 85 into `dev`. From `docs/sprints/chat-1-plan.md`, Part E. Built on the one branch with the rest of the piece (Caleb, Dec 13).

The close folds this note into `docs/sprints/chat-1.md`.

## What was built

Builds lines 9 to 12 on the phone.

- **Swipe to reply** (`chat_swipe_to_reply.dart`, Motion 40): a swipe right follows the finger up to 64 points; past 48 the reply arrow pops in with a light tap and letting go starts a reply. Not on a grey line, a waiting message or a cancelled chat. A screen reader gets Reply as an action.
- **Reply bar** (`chat_reply_bar.dart`): over the box, with the name, one line and an X that keeps the draft. The hold menu's Reply opens it (`ChatBody.onReply`).
- **Quotes** (`chat_reply_quote.dart`): in own and friends' bubbles; "Message deleted" and "Message hidden" greyed and inert.
- **Jump** (`chat_jump.dart`, `chat_jump_glow.dart`, Motion 41): a quote glides to its original, loading older pages first (at most 20), the original glows lavender, and "Back to newest" returns you to where you were.
- **Mentions** (`chat_mention_list.dart`, `chat_mention_draft.dart`, `chat_people.dart`): @ lists the chat's people with their answers; picked names that are still in the text are sent as mentions and shown in colour.
- **"N new" pill** (`chat_new_below_pill.dart`): counts friends' messages and grey lines that land while you're scrolled up; tapping glides down; reaching the bottom clears it.
- **A reply whose original was deleted before it sent** goes out again as a plain message, same client id, mentions kept (`ChatFailureKind.replyGone` for RD062).
- **Board shots** `test/board_shots/chat_1_replies_shots.dart`, goldens for V2ChatReplying, V2ChatReply, V2ChatReplyGone, V2ChatMention and V2ChatNewBelow, light and dark, and their rows in `docs/built-boards.json`.

## Where the build follows the board over the plan

`design/` wins for look (CLAUDE.md, "Which doc wins").

- A mentioned name is `coral-ink` in a friend's bubble, as V2ChatMention draws it, not plum. In your own plum bubble it is `on-plum` bold, since no board draws that case. Both come from `ChatBubble._words`.
- The reply bar is `surface` with an `outline` edge, as V2ChatReplying and Motion 40 draw it; the plan's "plum edge" isn't on either board.

## Where the build differs from a board

- No "No one in this chat by that name" state: the plan says nothing shows when none match.
- A deleted original's quote has no name; the phone can't know who sent it. A hidden quote shows the name only when the thread still has the message.
- The @ list scrolls in the room left; the box with the bar or the list takes at most half the chat's height, so the golden shows about 2½ rows where the board draws 3.
- The keyboard isn't drawn in the goldens, as in the earlier chat shots.

## Decisions made along the way

- **E1.** RD062 resends as a plain message rather than failing for good. Part C's rough edge.
- **E2.** The swipe's line is 48 points, three quarters of Motion 40's 64-point limit; no board gives it.
- **E3.** The @ list offers the group's active members besides you, or the circle's for a circle event, ordered going, maybe, no answer, can't go.
- **E4.** An @ counts only at the start of a word; matching is on the start of the first name, ignoring case.
- **E5.** A tap on a quote waits out the double-tap time (300 ms), because a double tap on the bubble gives Like.
- **E6.** The box with the reply bar or the @ list takes at most half the chat's height, so the largest text fits on the smallest phone.

## Look changes

None.

## Known bugs and rough edges

- Not tested on a phone: haptics, the swipe beside iOS's edge back swipe, the 300 ms quote delay as it feels, circle events in the @ list, right-to-left.

## Done-when checks

- **Lines 8, 9 (phone half), 10: passed in tests** (`chat_replies_test.dart`, `chat_mentions_test.dart`, `chat_jump_test.dart`, `chat_outbox_controller_test.dart`) and the goldens. On phones: `docs/sprints/chat-1-phone-steps.md`.

## Checks

- `flutter analyze`: clean. `python3 scripts/check_all.py`: clean.
- `flutter test test/features/chat`: 249 passed. Chat board shots: 40 passed. The full suites run on GitHub (Caleb, Dec 13).
