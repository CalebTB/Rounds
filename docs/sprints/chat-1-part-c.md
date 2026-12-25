# Chat piece 1 · Part C · The data side

Built Dec 13, 2026 on `chat-1/tools`, pull request 85 into `dev`. From `docs/sprints/chat-1-plan.md`, Part C. Built on the one branch with the rest of the piece (Caleb, Dec 13).

The close folds this note into `docs/sprints/chat-1.md`.

## What was built

Builds line 13, and the data under lines 3 to 6 and 9 to 11.

- **`chat_reaction.dart`**: `ChatReaction` (the six, with their wire names; an unknown name reads as null), `ChatReactions` per message (each person's reaction, counts in hold-row order), and `ChatReactionChange` for a change heard live.
- **`chat_message.dart`**: `ChatMessageKind.unknown`, so `fromWire` never throws; `replyToId`, `quotedId` (from `data.reply_to`), `replyGone`, `mentions` and `reactions`. The phone's copy reads copies written before this part.
- **Repository**: each page reads its reactions in one query; `message(id)`, `react`, `takeBack`, `whoReacted` (oldest first), `reactionChanges(eventId)`, and `send` with a reply and mentions. A plain message makes exactly today's call.
- **Live reactions**: their own Realtime channel. Inserts and updates are filtered by event; a delete carries only the message and the person, so it is applied only when that message is in the loaded thread. Each lands on its message in place.
- **Thread state**: `react` and `takeBack` show the change at once and roll back on failure (`false` means show the failure toast). Picking your own reaction takes it back. `chatCanReactProvider` is false offline.
- **Quotes**: `chatQuoteProvider` gives shown (with the first line), deleted or hidden; an original outside the loaded thread is read once by id.
- **Unknown kinds**: a grey line, "Update {appName} to see this" (`chatUnknownKind`), and the Chat card says the same when it's the last message.
- **Outbox**: a waiting message keeps its reply and mentions.

## Decisions made along the way

- **C1.** RD062, RD063, RD064 and RD047 read as refused, RD027 as not found, RD015 as cancelled. No new failure kinds. Default.
- **C2.** Reactions are kept per person, not just counted, because a live delete names only the person. Default.
- **C3.** Your own reaction stays on top of any read that lands before the server answers, and your own live echo is ignored meanwhile. Default.
- **C4.** When the original isn't loaded and the server won't return it, the quote reads "Message hidden": the phone can't tell a delete from a hide there. A reported original reads as hidden. Default.
- **C5.** The reactions channel has no reconnect signal of its own; the messages channel already rereads the newest page, with its reactions, when it reconnects. Default.

## Known bugs and rough edges

- A waiting reply whose original is deleted before it sends fails with RD062 and stays "Not sent". Part E may resend it without the reply.
- Reactions heard live reach the phone's copy at the next read.
- The Realtime channel isn't tested against a live server.

## Done-when checks

- **Line 4: passed in tests** (`chat_reactions_live_test.dart`): insert, swap and delete land in place without a reread. On phones at the close.
- **Line 11: passed in tests** (`chat_replies_reactions_models_test.dart`): an unknown kind reads as a grey line and old copies still read. A 1.5 phone at the close.

## Checks

- `flutter analyze`: clean. `flutter test test/features/chat`: 224 passed (185 before).
- `python3 scripts/check_all.py`: clean.
