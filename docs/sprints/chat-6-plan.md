# Chat piece 6 · Suggestions · the plan

**Approved by Caleb on Dec 14, 2026** (11:00 PM Central, "Approve all, with Nudges changes" on the thread's card), together with `chat-4-6-together.md` and its two Nudges changes.

Written by Claude on Dec 14, 2026 (evening, Central), in the thread "Draw Chat boards for pieces 4 to 6". It draws on the Chat deep dive, the boards Caleb approved on Dec 14 on the Chat canvas (https://claude.ai/artifact/WCP23Azerp2ccZUAenej62), the `chat-4`, `chat-5` and `nudges-1` plans, and the repo on `dev` at `e8e2c6a`. This is the last piece of the Chat feature. Caleb made these changes:

- Dec 14 (late): build pieces 4 to 6 **side by side**. See `chat-4-6-together.md`, which goes with this plan.
- Dec 14: when a message offers two suggestions and you use one, the other stays. Not now, or sending another message, clears both.

## The piece

**Goal:** when your own message looks like a plan, Rounds offers the next step as a chip under it, for you alone. On an event card, the host sees who hasn't answered and can nudge them in one tap.

**Needs first:**

1. **Nothing to start but Chat piece 4's groundwork (G) pushed.** G gives the chips the plan reader and `PlanStarter`, and gives the host's row its slot (`host_row.dart`) on piece 5's card. Both parts build against G's names and fakes, not against pieces 4 and 5's finished code.
2. **To merge**, this piece waits for:
   - chat-5 merged, since the row sits on its card;
   - `nudges-1` merged, since the Nudge button calls its `event_waiting` and `nudge_all` (pushed on `nudges-1/who-hasnt`, no pull request yet) and the row opens its Who hasn't screen. The row is built against those server names now. It does not wait for nudges-1's own screens.
3. The 3 light boards, their 3 dark twins and Motion 44 get copied from the Chat canvas into `design/` and listed in `design/INDEX.md` under a "Chat piece 6" heading, as a "Design:" commit. **Approving this plan says yes to that commit.**

**Screens** (Chat canvas, Planned page, "Chat · suggestions · v2"; each with a `DarkV2…` twin in the row below):

- A suggestion under your message: `V2ChatSuggest` (I'll bring …, an amount, days, a day and a time)
- More than one suggestion: `V2ChatSuggestMore` (two suggestions, one used)
- A card with people waiting: `V2ChatCardWaiting` (host before nudging, host nudged today, what friends see)

**Builds**

1. **A chip under your message.** Once your message has sent and settled, piece 4's plan reader reads it. If it finds a plan, a chip rises under the message (Motion 44), with the × Not now beside it. The chips are:
   - "I'll bring chips" offers **Add to bring list** (in an event chat whose bring list is on)
   - an amount offers **Split it** (in an event chat)
   - two or more days offer **Start a date poll**
   - a single day, with or without a time, offers **Make it an event**
2. **At most two,** in the order the message says them, then Not now.
3. **A tap opens the filled form.** Each chip opens exactly what the hold menu's action opens in piece 4, filled in the same way (Motion 10). What gets made lands as piece 4's grey line, or piece 5's card.
4. **When chips go.** Using one takes that chip away and leaves the other. Not now fades them all (Motion 44). Sending another message, or leaving the chat, clears them.
5. **Only you see them.** Chips show only on the phone that sent the message, under your newest message, and never on a friend's message. Everyone else can do the same from the hold menu. Nothing is sent anywhere to make a chip.
6. **Who hasn't answered, on the host's card.** On the event card (piece 5), the host sees a row:
   - the faces and "3 haven't answered"
   - "One push each. Rounds asks politely."
   - **Nudge 3**

   Tapping Nudge asks each of them once, using nudges-1's answer nudge, and the row then reads "Nudged today" with "You can nudge again tomorrow." Tapping the words opens Who hasn't (nudges-1). The row shows only to the host, only while someone hasn't answered, and only before the event starts. Friends see the card without it.

**Tables:** none, and no server part. The card asks for answers only through `nudge_all`'s optional `asks`, a small change **proposed for nudges-1's Part A** (`chat-4-6-together.md`). If Caleb says no to that, the button nudges for everything someone is waiting on and reads "Nudge all 3".

**Motions:** new: Motion 44 · A suggestion appears (`MotionChatSuggest`). Reused as built: Motion 10 (the forms), Motion 45 (what was made lands), Motion 32 (Nudge, from `nudges-1`), and Motion 11 tile 4 (press-down). Under Reduce Motion the chip and the form crossfade.

**Not yet:** suggestions written by AI (kept for Rounds+ later); suggestions to anyone but the sender; suggestions when nobody wrote anything; a "haven't voted" row on the date poll card; chips in a language other than English.

**Done when**

1. Sending each of the four kinds of message from the `V2ChatSuggest` board makes its chip rise under it on the sender's phone, and on no other phone.
2. "Grabbed ice and drinks, $40. I'll bring chips too" offers Split it and Add to bring list. Using one leaves the other. Not now, or another message, clears what's left.
3. Each chip opens the same filled form as its hold-menu action, and what's made lands as the grey line or card.
4. A message with no plan in it, a friend's message, and a message still sending show no chip. The crew chat never offers Add to bring list or Split it.
5. The host's event card shows "3 haven't answered" with Nudge 3. Nudge sends one answer nudge each, under nudges-1's 24 hour limit, and reads "Nudged today". A friend's card has no row. Someone with nudges turned down for the group gets none, and the host isn't told.
6. A second Nudge inside 24 hours, from the card or from Who hasn't, sends nothing and says when it comes back.
7. Every state matches its light and dark board, on a small and a large phone and at the largest text size, with goldens.

## Decided

Caleb's answers, with the date, and the defaults this plan takes. A build treats these as settled.

- Using one suggestion leaves the other; Not now or a new message clears both (Dec 14).
- The boards and their defaults, approved Dec 14:
  - chips for the sender only, at most two plus Not now
  - the host's card shows who hasn't answered, with a Nudge under the same 24 hour limit as Nudges, seen only by the host
  - no AI; the phone's plain-rules reader
- **Default:** chips appear only for your newest message and only on the phone that sent it. They aren't stored anywhere, so closing the chat forgets them.
- **Default:** the card's Nudge counts against nudges-1's one Nudge all a day per host per event (its Decided 6). After the card's Nudge, Who hasn't reads "Nudged today" too.
- **Default:** the card's row counts only people who haven't answered. Haven't paid and bringing nothing stay on Who hasn't, since costs and the bring list have no card (Dec 14).
- **Built side by side (Caleb, Dec 14):** each part in its own thread and branch, joined onto `chat-6/suggest` for one pull request into `dev`.
- **Default:** error codes, migration timestamps, PR 90 and testing as in `chat-4`'s Decided list. No `sprint-<n>` tag.

## Parts

The parts run at the same time, each in its own thread and branch (`chat-4-6-together.md`).

| Part | What it builds | Branch | Starts after | Done when lines |
| --- | --- | --- | --- | --- |
| A | The chips and Motion 44 | `chat-6/chips` | chat-4's G pushed | 1, 2, 3, 4 |
| B | The host's "haven't answered" row | `chat-6/host-row` | chat-4's G pushed | 5, 6 |
| Join | Merge A and B onto the piece branch, the checks, the pull request | `chat-6/suggest` | A and B pushed | all, together |
| Close | Shared with pieces 4 and 5 (`chat-4-plan.md`) | `chat/close-4-6` | all three merged | 7, all on `dev` |

### Part A · The chips

- **Screens and boards:** `V2ChatSuggest`, `V2ChatSuggestMore` and their dark twins, and `MotionChatSuggest`.
- **Owns:** a new `lib/features/chat_suggest/` (the chip row, which chips a reading gives, and what's been used or set aside), and the slot under your own newest message in the thread. G marks that slot's line in the thread for this part.
- **Leaves alone:** the plan reader and `PlanStarter` (G's and piece 4's). It calls them as they are, and a chip shows only for an action whose starter is ready.

### Part B · The host's row

- **Screens and boards:** `V2ChatCardWaiting` and its dark twin.
- **Owns:** `lib/features/chat_cards/host_row.dart` (G's slot), and a small repository in `lib/features/chat_suggest/` calling `event_waiting` and `nudge_all` with the arguments nudges-1 Part A gives.
- **Leaves alone:** the cards (piece 5's), and Who hasn't and everything in `lib/features/nudge/` (nudges-1's).
- **Notes:** tested with a fake server until nudges-1 is in `dev`.

### Join

Once A and B are pushed, one thread merges them onto `chat-6/suggest` (with G), runs the checks and opens "Chat 6 · Suggestions" into `dev` as a draft. It is marked ready once chat-5 and nudges-1 have merged.
