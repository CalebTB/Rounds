# Chat piece 1 · Part B · Schema

Built Dec 13, 2026 on `chat-1/tools`, pull request 85 into `dev`. From `docs/sprints/chat-1-plan.md`, Part B. Caleb asked for the whole piece on one branch (Dec 13), so this part has no branch or pull request of its own.

The close folds this note into `docs/sprints/chat-1.md`.

## What was built

The server half of Builds lines 3, 5, 6, 8, 9, 10, 11 and 14, and line 15.

- **Migration** `supabase/migrations/20261213065918_chat_reactions_and_replies.sql`:
  - `event_messages.reply_to_id`, set to null when the original goes. `data.reply_to` keeps the original's id as text after that, so a quote can say "Message deleted". `data.mentions` is a list of 1 to 20 profile ids, absent when there are none. A text row's `data` holds only these keys.
  - `message_reactions`: primary key (message, person), one of six reactions. Read where the reader can read the message, less people they blocked; never written from the phone. Published to Realtime with replica identity full.
  - `react_to_message(message_id, reaction)` inserts or swaps; `take_back_reaction(message_id)` is quiet when there's nothing to take back. Both are rate-limited (kind `reactions`, `rate_reactions_max_count` = 300).
  - `send_message` gains optional `reply_to_id` and `mentions`; the version 1.5 call is unchanged.
  - Pushes `chat_reaction` (to the writer only, the first time a person reacts to a message, never to yourself, never when muted or across a block) and `chat_mention` (passes a single chat's mute only). Neither has a bell row.
- **Tests** `supabase/tests/chat_reactions_test.sql` (70), plus updates to the crew, events and rate-limit tests.
- **Push words** in `lib/l10n/app_en.arb` and the send-push Edge Function (`words.ts`, `chat.ts`, `send_pending.ts`, `types.ts`, `prefs.ts`).
- **Rules 5 and 8** in `CLAUDE.md`, and `.claude/agents/flutter-builder.md`.

## Errors

| Code | Name | When |
| --- | --- | --- |
| RD062 | bad_reply | `reply_to_id` isn't a text message of this chat the caller can read |
| RD063 | bad_mentions | more than 20 mentions, an empty one, or someone the event doesn't reach |
| RD064 | not_reactable | the message is a grey system line |

Reused: RD027 message_not_found, RD015 event_cancelled, RD047 too_many_writes.

## Decisions made along the way

- **B1.** Reading reactions uses the one-way block rule, like messages: you don't see the reactions of someone you blocked. Default.
- **B2.** At most 20 mentions on a message. Default.
- **B3.** Mentioning yourself is stored but sends nothing. Default.
- **B4.** A reaction pushes only the first time that person reacts to that message, so swapping doesn't send again. Default, from "one push for a reaction" (Done when 7).

## Names added

`message_reactions`, `react_to_message`, `take_back_reaction`, `blocked_either_way`, `chat_reaction`, `chat_mention`, `rate_reactions_max_count`, in `docs/names.json`.

## Done-when checks

- **Line 12: passed.** `supabase test db`: 86 files, 3,583 tests.
- **Line 7, server half: passed** in `chat_reactions_test.sql` and the send-push tests (`deno test`, 113).

## Known bugs and rough edges

- Realtime delivery and guest or one-off chats aren't covered by a database test.
- Sprint 18's migration (PR 90) also replaces `rate_counts_kind_known`. If this merges after PR 90, this migration takes a timestamp after `20261213072106` and keeps PR 90's five kinds.
