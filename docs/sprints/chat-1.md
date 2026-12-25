# Chat piece 1 · Reactions and replies

Dates: Dec 12 to 13, 2026. Status: built and merged into `dev`; waiting on Caleb's phone steps. Caleb marks it done.

Plan: `docs/sprints/chat-1-plan.md`, approved by Caleb on Dec 13, 2026. Caleb asked for the whole piece on one branch (Dec 13), so every part went in through one pull request: `chat-1/tools`, [PR 85](https://github.com/CalebTB/Rounds/pull/85), merged into `dev` on Dec 13. Part notes:

- Part A · The tools take a named piece: `docs/sprints/chat-1-part-a.md`
- Part B · Schema: `docs/sprints/chat-1-part-b.md`
- Part C · The data side: `docs/sprints/chat-1-part-c.md`
- Part D · The hold menu and reactions: `docs/sprints/chat-1-part-d.md`
- Part E · Replies, mentions and the pill: `docs/sprints/chat-1-part-e.md`
- Close: this note, the phone steps `docs/sprints/chat-1-phone-steps.md`, and the hand-off, on `chat-1/close`.

## What was built

Every event chat, from the boards copied into `design/` on Dec 13 (commit b3b7de4, Caleb's yes):

- **The hold menu** (`V2ChatHold`, `V2ChatHoldOwn`, Motion 38): holding a text message lifts it where it sits, dims and blurs the chat, and shows six reactions above and Reply, Copy, and Report or Delete below. It replaces the phone's menu (build rule 5 changed). Delete and Report open the confirmations already built. Part D.
- **Rounds reactions** (`V2ReactionPack`): Like, Love, Dislike, Ha ha, Wow and Question, painted in the theme's colours, never emoji. Part D.
- **Reacting and badges** (`V2ChatReactions`, Motion 39): one reaction each, swapped by picking another, taken back by tapping yours; a double tap gives Like; badges on the bubble's corner, yours tinted, "9+" past 9. Offline the row is dimmed. Parts C and D.
- **Who reacted** (`V2ChatWhoReacted`): the shared sheet, grouped by reaction, you first; tapping your row takes it back. Part D.
- **Live reactions**: each lands on its message in place, without reading the page again. Part C.
- **Replies** (`V2ChatReplying`, `V2ChatReply`, Motions 40 and 41): a swipe right or Reply raises the reply bar; the sent message carries a quote; tapping it glides to the original, which glows, with "Back to newest". Part E.
- **A reply to a message that's gone** (`V2ChatReplyGone`): "Message deleted" or "Message hidden", greyed. Part E.
- **Mentions** (`V2ChatMention`): @ lists the chat's people with their answers; a mentioned name shows in colour; the person gets a push even with the chat muted. Parts B and E.
- **The "N new" pill** (`V2ChatNewBelow`). Part E.
- **Safe with newer messages:** a kind this build doesn't know reads "Update Rounds to see this". Part C.
- **Every board above in dark** (`DarkV2Chat…`), each with light and dark goldens and its row in `docs/built-boards.json`.
- **The tools take a named piece:** `/sprint chat-1 <part>`, the plan's hook protection and the self-test. Part A.

## What was left out, and why

Everything on the plan's "Not yet" line: the crew chat, the headcount and polls (planned next as `chat-2`), the hold menu's actions, cards, suggestions, a typing sign, read receipts, other emoji, editing, photos and anything for web guests. `.github/workflows/sprint-tag.yml` is unchanged, as a piece gets no tag.

## Schema changes

`supabase/migrations/20261213065918_chat_reactions_and_replies.sql` (Part B):

- `event_messages.reply_to_id`, and in `data` the `reply_to` and `mentions` keys.
- New table `message_reactions`, in Realtime.
- New server functions `react_to_message`, `take_back_reaction` and `blocked_either_way`; `send_message` gains an optional reply and mentions, and the 1.5 call is unchanged.
- Notification kinds `chat_reaction` and `chat_mention` (pushes only, no bell row); rate kind `reactions` with `rate_reactions_max_count` (300).
- Errors RD062 bad_reply, RD063 bad_mentions and RD064 not_reactable. The next free code is RD065.

It reached staging (`staging-dev`) with the merge into `dev`.

## Decisions made along the way

From the part notes, with their numbers:

- **A1 to A3:** the branch moved from PR 84 to PR 85; Part A committed the plan; the self-test uses a made-up piece.
- **B1 to B4:** reactions follow the one-way block rule like messages; at most 20 mentions; mentioning yourself sends nothing; a reaction pushes only the first time a person reacts to a message.
- **C1 to C5:** how errors read, reactions kept per person, your own reaction staying on top of a slow read, an unloaded original reading as hidden, and no separate reconnect signal for reactions.
- **D1 to D5:** sizes 30 and 16 in `lib/core/theme/chat_reaction_amounts.dart`; badges in the order first given; Who reacted follows the thread live; a light haptic on every change; the hold lifts the message in place (Caleb, Dec 13, after testing).
- **E1 to E6:** a reply whose original was deleted goes out as plain; the swipe line at 48 points; who the @ list offers and how it matches; the quote's tap waits out a double tap; the box takes at most half the chat.
- **The board won over the plan's words twice** (`design/` wins for look): a mentioned name is `coral-ink`, not plum, and the reply bar has an `outline` edge, not plum.
- **Testing** (Caleb, Dec 13): the full suites run on GitHub; threads run only targeted tests, analyze and the checks locally, and still make goldens locally.

## Names added or changed

`message_reactions`, `react_to_message`, `take_back_reaction`, `blocked_either_way`, `chat_reaction`, `chat_mention`, `rate_reactions_max_count`, all in `docs/names.json`. Removed through the plan: `chat_message_menu.dart`, `chat_menu_items.dart`, `chat_menu_controller.dart`.

## Look changes

`MvpChatMenu`, `MvpChatMenuOwn`, `DarkChatMenu` and `DarkChatMenuOwn` (shipped in 1.5.0) now show the hold menu. Their goldens were remade (Part D).

## Known bugs and rough edges

- A message that gains badges near the bottom grows its row, nudging the rows above a little.
- Reactions heard live reach the phone's saved copy only at the next read.
- Not tested on a real phone: haptics, the blur, the swipe beside iOS's edge swipe, the 300 ms quote delay, right-to-left, circle events in the @ list.
- No database test covers Realtime delivery or guest and one-off chats.
- **From `/rls-audit` (close, Dec 13), no must-fix.** Should-fix: Realtime doesn't apply the read policy to deletes, so anyone signed in who listens to `message_reactions` hears that a person took a reaction off a message, as ids only, with no words. The phone applies a delete only to a message it holds. Also: `send_message` accepts a mention of someone blocked either way (they get no mention push, and the ids are already visible in the chat), and the reaction push's once-only check reads `notifications`, so a row cleared later would let a second push through. Each is listed in `docs/handoff/open-questions.md`.
- **From the `reviewer` pass (close, Dec 13), no must-fix.** Should-fix: the reaction art's stroke and bar widths are numbers in the painter, not in `chat_reaction_amounts.dart`.

## Done-when checks

"Simulators" means Caleb's test on two iOS simulators against the local stack on Dec 13 ("looks good and functions"). The real phones on staging are still to run.

1. Hold menu, light and dark: **passed** in tests and goldens; simulators.
2. Pick, swap, take back: **passed** in tests; simulators.
3. Double tap gives Like: **passed** in tests; simulators.
4. A friend's reaction lands live: **passed** in tests (`chat_reactions_live_test.dart`); simulators, two people.
5. Who reacted, blocked never shown: **passed** in tests (database and phone).
6. Offline row dimmed: **passed** in tests. Not run on a phone.
7. One push to the writer, none when muted: server half **passed** (`chat_reactions_test.sql`, send-push tests). **Not run** on phones: simulators don't get pushes.
8. Swipe, quote, jump, gone originals: **passed** in tests and goldens; simulators.
9. @ list and the mention push: list **passed** in tests; simulators. The push is **not run** on phones.
10. The pill: **passed** in tests; simulators.
11. A 1.5 phone keeps working; unknown kinds: unknown kind **passed** in tests. A 1.5 phone is **not run**.
12. Access rules and rate limit: **passed** (`supabase test db`, 3,583 tests, and CI on `dev`); `/rls-audit` at the close found no must-fix (see Known bugs).
13. `/sprint chat-1` and the hook: **passed** (`scripts/selftest.py`, 128 of 128).
14. Small and large phone, largest text, dark: **passed** in the goldens and size tests. Not run on a phone.

CI on `dev` after the merge (732ad61): every job passed.

## Where the next piece picks up

1. Caleb runs `docs/sprints/chat-1-phone-steps.md` on real phones against staging, including the pushes (7, 9) and a phone still on 1.5 (11).
2. Chat piece 2 · Crew chat, headcount and polls (`chat-2`): its plan waits for Caleb's approval, with its dark boards on the Chat canvas.
3. Sprint 18 (the website) waits until Chat is working all the way through (Caleb, Dec 13). Before PR 90 merges, its two migrations take timestamps after Chat's last one and keep every Chat rate kind.
