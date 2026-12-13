# Chat piece 1 · Reactions and replies · the plan

**Approved by Caleb on Dec 13, 2026**, together with the dark twins of the piece's boards ("begin and approved", in the "Plan Chat Deep Dive screens" thread).

Written on Dec 12, 2026, in the "Plan Chat Deep Dive screens" thread. It comes from three sources: the Chat deep dive plan (https://claude.ai/artifact/9UHbNaVvr1ADwfgQMMGJpB), the boards Caleb approved on Dec 12 on the Chat canvas (https://claude.ai/artifact/WCP23Azerp2ccZUAenej62), and the repo on `dev` with Sprint 17 (PR 66). Caleb made two changes on Dec 12:

- Chat is one feature, released in pieces, not numbered sprints. This plan is piece 1, named `chat-1`, and goes through the same `/sprint` steps under that name (Part A teaches the tools the name).
- The six reactions are Rounds' own art (the reaction pack), not icons or emoji.

## The piece

**Goal:** in every event chat, holding a message lifts it and shows six Rounds reactions and a menu of Rounds' own, a double tap gives a thumbs up, and a swipe answers one message with a quote of it. Mentions and a "3 new" pill come with it.

**Needs first:**

1. Sprint 17 (PR 66) merged into `dev`. It rewrites who can see an event's chat (`can_see_event`), and every change here sits on top of it.
2. The dark twins of the piece's boards drawn on the Chat canvas and approved, because each chat piece ships light and dark together (decided Dec 12).
3. The piece's boards copied from the Chat canvas into `design/` and listed in `design/INDEX.md` under a "Chat piece 1" heading, as a "Design:" commit that Caleb asks for. `design/` is read-only to a build thread.

**Screens** (Chat canvas, Planned page, "Chat · reactions and replies"; each with a `DarkV2…` twin):

- Event chat · Hold a friend's message: `V2ChatHold`
- Event chat · Hold your own message: `V2ChatHoldOwn`
- Event chat · Reactions: `V2ChatReactions`
- Event chat · Who reacted: `V2ChatWhoReacted`
- Event chat · Replying: `V2ChatReplying`
- Event chat · Replies in the chat: `V2ChatReply`
- Event chat · Reply to a message that's gone: `V2ChatReplyGone`
- Event chat · Mention someone: `V2ChatMention`
- Event chat · New messages below: `V2ChatNewBelow`
- Rounds reactions (the art and sizes, not a screen): `V2ReactionPack`

The hold boards replace `MvpChatMenu` and `MvpChatMenuOwn`. `MvpChatDelete`, `MvpChatReport` and `MvpChatReported` stay as built.

**Builds**

1. **The hold menu.** Holding a message lifts the bubble and dims the thread behind it. Six reactions sit above it, and below it are Reply, Copy, and Report on a friend's message or Delete on your own. It replaces the phone's menu. Delete and Report open the confirmations already built.
2. **Rounds reactions.** Like, Love, Dislike, Ha ha, Wow and Question, drawn as in `V2ReactionPack`: filled shapes in the theme's mint, coral, peach, sunny, berry and sky, with an `on-sunny` outline. They are drawn in code or from shapes that take their colours from the theme, so they follow light and dark. They are never emoji text. Sizes are 30 in the hold row, 24 in Who reacted and 16 on a badge, from tokens.
3. **Reacting.** Each person has one reaction per message. Picking another one swaps it, and tapping your own takes it back. A double tap on a message gives Like.
4. **Reactions on the bubble.** Badges sit on the bubble's corner, each with a count, and yours is tinted. Past 9 it reads "9+".
5. **Who reacted.** Tapping a badge opens a sheet of people grouped by reaction, and tapping your own row takes it back.
6. **Live.** A friend's reaction arrives live and lands on its message in place, without reading the newest page again.
7. **Offline.** The reaction row is dimmed and does nothing. Messages still wait and send as today.
8. **Reaction push.** Only the person who wrote the message gets a push (`chat_reaction`), with no row in the bell list. A muted chat gets none. Taking a reaction back sends nothing.
9. **Replies.** Swiping a message right, or tapping Reply, raises the reply bar over the message box: a plum edge, the name, one line of the original and an X. The sent message carries a small quote of the original, and tapping the quote glides to the original, which glows. A grey line can't be replied to.
10. **A reply to a message that's gone.** The quote reads "Message deleted", or "Message hidden" when its sender is blocked or the message was reported.
11. **Mentions.** Typing @ lifts a list of the chat's people that match what's typed, with nothing shown when none match. A picked name shows plum in the bubble. The person mentioned gets a push (`chat_mention`) even when they muted the chat.
12. **"3 new" pill.** When you're scrolled up and messages land, a pill above the message box counts them, and tapping it takes you down.
13. **Safe with newer messages.** A message kind the phone doesn't know reads "Update Rounds to see this" in place of failing the whole chat. Later pieces add kinds.
14. **Version 1.5 phones keep working.** They keep sending with today's `send_message` call and reading `event_messages`, and they simply don't see reactions or quotes.
15. **Rules.** In `CLAUDE.md`, build rule 5 drops "the chat message menu", and rule 8 says each chat piece ships with its light and dark boards.
16. **Tools take a named piece.** `/sprint chat-1 A` works like `/sprint 18 A`. See Part A.

**Tables:**

- `event_messages` gains `reply_to_id` (another message in the same chat, set to null when that one goes). The mentioned people are kept with the message in its `data`.
- New table `message_reactions`: one row per person per message, with the reaction (one of `like`, `love`, `dislike`, `haha`, `wow`, `question`) and when. It goes with its message: a delete, a cancel or the 7-day clear removes it.
- New server functions `react_to_message` and `take_back_reaction`. `send_message` gains an optional reply and mentions, and its current call still works.
- New notification kinds `chat_reaction` and `chat_mention`.
- New shared value `rate_reactions_max_count`, beside `rate_messages_max_count`.

All of them go into `docs/names.json` in the same change.

**Motions:** new Motion 38 · Hold a message (`MotionChatHold`), Motion 39 · React (`MotionChatReact`), Motion 40 · Swipe to reply (`MotionChatSwipe`) and Motion 41 · Jump to the original (`MotionChatJump`). Reused as built: Motion 21 (send and arrive, replies included), Motion 10 (the Who reacted sheet and the confirmations), Motion 12 tile 1 (Copy), Motion 13 tile 6 (the pill pops in) and Motion 11 tile 4 (press-down). Under Reduce Motion each new motion is the fast crossfade.

**Not yet:** the crew chat (piece 2), the headcount and polls (piece 3), the hold menu's actions such as Add to bring list (piece 4), cards, suggestions, a typing sign, read receipts, any emoji beyond the six, editing a message, photos, and anything for guests on the web.

**Done when**

1. Holding a friend's message shows the six reactions above and Reply, Copy and Report below. Holding your own shows Delete in place of Report. Both match their boards in light and dark.
2. Picking a reaction lands it on the bubble with Motion 39. A second pick swaps it, and tapping yours takes it back.
3. A double tap gives Like.
4. A friend's reaction shows on your phone within a few seconds, without the chat jumping or reloading.
5. Who reacted lists people under their reaction, and a blocked person's reactions are never shown or counted.
6. Offline, the reaction row is dimmed and nothing is sent.
7. The writer of a message gets one push for a reaction, with no bell row. A muted chat gets none.
8. A swipe right starts a reply, and the sent reply shows the quote. Tapping the quote glides to the original. A deleted or hidden original reads as its board.
9. @ lists only the matching people of the chat, a picked name shows plum, and the person mentioned gets a push even with the chat muted.
10. Scrolled up, new messages show the pill with their count, and tapping it goes down.
11. A phone with version 1.5 still opens the chat, sends and receives. A message of an unknown kind shows "Update Rounds to see this" on the new build.
12. Every table has row-level security, policies and tests: a person reads a reaction only where they can read the message, nobody writes `message_reactions` from the phone, and reactions are rate-limited.
13. `/sprint chat-1 <part>` finds this plan, the hook protects it once committed, and `python3 scripts/selftest.py` covers the new name.
14. Every screen holds on a small and a large phone, at the largest text size, and in dark.

## Decided

Caleb's answers from Dec 12, 2026, plus the defaults this plan takes. A build thread treats these as settled.

- Double tap is Like (thumbs up). Six fixed reactions, drawn as the Rounds reaction pack (approved Dec 12 as a starting point).
- Mentions stay; the typing sign is dropped. A mention reaches someone who muted the chat.
- A reaction pushes only to the message's writer, with no bell row. **Default:** not when that person muted the chat, and never for a taken-back reaction.
- Rounds draws its own hold menu; build rule 5 changes (Builds 15).
- The "3 new" pill is in. No reacting offline.
- Each chat piece ships with its light and dark boards together (rule 8, Builds 15).
- **Default:** no reaction or quote on a grey line. A reply to a message that's gone keeps its quote's place and reads "Message deleted" or "Message hidden".
- **Default:** the error codes are the next free `RD` codes after Sprint 17's (RD061 is the last on PR 66) and Sprint 18's.
- **Default:** a piece gets no `sprint-<n>` tag. It is done when Caleb has checked it on phones, and it ships in the next release, whose `v<X.Y.Z>` tag is made as today.
- **Default:** the website's create flow (Sprint 18) and this piece run side by side. Sprint 18 touches only `web/` and Edge Functions; if both add a migration, the second to merge takes the later timestamp.

## Parts

| Part | What it builds | Branch | Starts after | Done when lines |
| --- | --- | --- | --- | --- |
| A | The tools take a named piece | `chat-1/tools` | nothing | 13 |
| B | Schema: the migration, its access rules and tests, names, push words, rule 5 | `chat-1/schema` | A, and PR 66 merged into `dev` | 7 (server half), 12 |
| C | The data side: model, repository, live reactions in place, safe unknown kinds | `chat-1/data` | B merged | 4, 11 |
| D | The hold menu, reactions and Who reacted, Motions 38 and 39 | `chat-1/reactions` | C merged, and the design copy in `dev` | 1, 2, 3, 5, 6 |
| E | Replies, mentions and the pill, Motions 40 and 41 | `chat-1/replies` | D merged, as both change the bubble | 8, 9, 10 |
| Close | Checks on everything together, phone steps, the note and the hand-off | `chat-1/close` | every part merged into `dev` | 7, 14, all on `dev` |

### Part A · The tools take a named piece

- **Builds:** line 16.
- **Owns:** `.claude/skills/sprint/`, `pickup/`, `handoff/` and `screen/` where they name `sprint-<n>`; `.claude/hooks/pre_edit.py` (a committed `docs/sprints/<name>-plan.md` such as `chat-1-plan.md` is protected like a sprint's); `.claude/hooks/pre_bash.py`'s branch hint; `scripts/selftest.py`; `docs/RELEASES.md` and the "How a sprint runs" section of `CLAUDE.md`.
- **Leaves alone:** `.github/workflows/sprint-tag.yml` (a piece gets no tag), every check's rules.
- **Gives the other parts:** `/sprint chat-1 <part>`, the plan at `docs/sprints/chat-1-plan.md`, part notes at `docs/sprints/chat-1-part-<x>.md`, branches `chat-1/<topic>`.
- **Done when:** line 13.
- **Notes:** a piece's name is a feature and a number, such as `chat-1`. Numbered sprints keep working unchanged. This part can start today; it waits on nothing.

### Part B · Schema

- **Builds:** the server half of lines 3, 5, 6, 8, 9, 10, 11 and 14, and line 15.
- **Owns:** one migration in `supabase/migrations/` and its tests in `supabase/tests/`, `docs/names.json`, the send-push Edge Function's words for `chat_reaction` and `chat_mention`, and build rules 5 and 8 in `CLAUDE.md`.
- **Leaves alone:** `lib/`.
- **Gives the other parts:** `event_messages.reply_to_id`; mentions in `data`; `message_reactions` in Realtime; `react_to_message(message_id, reaction)`, `take_back_reaction(message_id)` and `send_message` with its optional `reply_to_id` and `mentions`; the error codes, listed in the part note.
- **Done when:** line 12 and the server half of line 7.
- **Notes:** use `schema-architect`, then `/rls-audit`. Reactions follow the message's access through `can_see_event` and the block rules, as messages do. `clear_old_chats` and a cancel take reactions with them (cascade).

### Part C · The data side

- **Builds:** line 13, and the data under lines 3 to 6 and 9 to 11.
- **Owns:** `chat_message.dart` (reply quote, reactions, mentions, a tolerant `ChatMessageKind.fromWire`), `chat_repository.dart` and `supabase_chat_repository.dart` (`react`, `takeBack`, `whoReacted`, send with a reply and mentions), `supabase_chat_changes.dart` and `chat_thread_controller.dart` (hear `message_reactions` and apply each change in place), and the offline copies.
- **Leaves alone:** every widget.
- **Gives the other parts:** the model fields and repository methods the screens call, and a thread state that holds reactions per message.
- **Done when:** lines 4 and 11.

### Part D · The hold menu and reactions

- **Builds:** lines 1 to 7 on the phone.
- **Screens and boards:** `V2ChatHold`, `V2ChatHoldOwn`, `V2ChatReactions`, `V2ChatWhoReacted` and their dark twins; `V2ReactionPack`; `MotionChatHold`, `MotionChatReact`.
- **Owns:** new `chat_hold_menu.dart`, `chat_reaction_row.dart`, `chat_reaction_art.dart`, `chat_reaction_badges.dart`, `chat_who_reacted_sheet.dart`; `chat_bubble.dart`'s badges; it removes `chat_message_menu.dart`, `chat_menu_items.dart` and `chat_menu_controller.dart` through `/prune`.
- **Leaves alone:** the composer.
- **Gives the other parts:** the hold menu's Reply item, which calls a hook Part E fills in.
- **Done when:** lines 1, 2, 3, 5 and 6.

### Part E · Replies, mentions and the pill

- **Builds:** lines 9 to 12 on the phone.
- **Screens and boards:** `V2ChatReplying`, `V2ChatReply`, `V2ChatReplyGone`, `V2ChatMention`, `V2ChatNewBelow` and their dark twins; `MotionChatSwipe`, `MotionChatJump`.
- **Owns:** new `chat_reply_bar.dart`, `chat_reply_quote.dart`, `chat_swipe_to_reply.dart`, `chat_mention_list.dart`, `chat_new_below_pill.dart`; `chat_composer.dart`; the quote in `chat_own_message.dart` and `chat_friend_message.dart`.
- **Leaves alone:** the hold menu, except wiring its Reply item.
- **Done when:** lines 8, 9 and 10.

### Close

Starts once every part is merged into `dev`. One thread, `/sprint chat-1 close`:

- the full checks on `dev`, the database tests and `/rls-audit`;
- a `reviewer` pass over the whole piece against this plan, in light and dark;
- the phone steps, `docs/sprints/chat-1-phone-steps.md`, including line 11 on a phone still on 1.5 and line 7 on two phones;
- `/handoff`: the piece's note `docs/sprints/chat-1.md`, and `docs/HANDOFF.md` rewritten.
