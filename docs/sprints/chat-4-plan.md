# Chat piece 4 · Messages that do things · the plan

**Approved by Caleb on Dec 14, 2026** (11:00 PM Central, "Approve all, with Nudges changes" on the thread's card), together with `chat-4-6-together.md` and its two Nudges changes.

Written by Claude on Dec 14, 2026 (evening, Central), in the thread "Draw Chat boards for pieces 4 to 6". It draws on the Chat deep dive (Notion, and https://claude.ai/artifact/9UHbNaVvr1ADwfgQMMGJpB), the boards Caleb approved on Dec 14 on the Chat canvas (https://claude.ai/artifact/WCP23Azerp2ccZUAenej62), the `money-1` and `nudges-1` plans (approved Dec 14), and the repo on `dev` at `e8e2c6a` (Chat pieces 1 and 2 merged). Caleb made these changes:

- Dec 14: a plan made from a message lands in the chat as a **grey line, not a card**, so the chat doesn't get busy (Motion 45).
- Dec 14 (late): build pieces 4 to 6 **side by side**, not one part after another. How they fit together, and what still has to wait, is in `chat-4-6-together.md`, which goes with this plan.
- Dec 14: from piece 5 on, only a new event and a date poll become cards. Bring list items and costs stay grey lines for good. This piece's lines are written so piece 5 can draw the first two as cards with no new rows.

## The piece

**Goal:** hold a message and turn it into part of the plan. You can make a bring list item, a cost split, an event or a date poll, from the usual form filled in from the message's words. The chat then shows what was made as a grey line under that message.

**Needs first:**

1. **Nothing to start**, once this plan is approved: G and the server part begin at once, and the other parts begin once G is pushed (`chat-4-6-together.md`).
   - Part C (the forms) is cut from PR 96's branch (`money-1/event-costs`). Split it opens money-1's Split the cost, and PR 96 changes the New event form. This piece's pull request therefore merges after PR 96.
   - `nudges-1` is not needed.
2. The 6 light boards, their 6 dark twins and Motion 45 get copied from the Chat canvas into `design/` and listed in `design/INDEX.md` under a "Chat piece 4" heading, as a "Design:" commit. **Approving this plan says yes to that commit,** as it did for pieces 1 and 2.

**Screens** (Chat canvas, Planned page, "Chat · messages that do things · v2"; each with a `DarkV2…` twin in the row below):

- Hold a message, with plan actions: `V2ChatHoldPlan` (states: your message, a friend's message, in the crew chat)
- Add to bring list, filled from a message: `V2BringFromChat` (your message, already bringing something, a friend's message)
- Split the cost, filled from a message: `V2ExpenseFromChat` (before the event, after the event)
- New event, filled from a message: `V2CreateFromChat` (day and time found, words only)
- Find a date, filled from a message: `V2PollFromChat` (days found, no days in the message)
- What was made, as grey lines: `V2ChatMadeLines`

**Builds**

1. **The hold menu's plan actions.** Holding a message adds a second group under Reply and Copy: Add to bring list, Split it, Make an event, Start a date poll, each with its icon. Delete or Report stays in its own group below.
   - On a friend's message, Split it is left out, because you can only split a cost you paid.
   - In the crew chat only Make an event and Start a date poll show, because there is no event to hold a bring list or a cost.
   - Add to bring list shows only while the event's bring list is on. None of the four show in a cancelled event's chat, on a card or a grey line, on a message still sending, or offline.
2. **The plan reader.** A set of plain rules on the phone reads a message for a name, days, a time, an amount and "I'll bring …". It sends nothing anywhere and uses no AI. The forms in lines 3 to 6 fill in from it, and piece 6 reuses it for suggestions.
3. **Add to bring list.** A sheet (Motion 10): "Add to the bring list", "From your message 'I'll bring chips'", the "What's needed" field filled in, and a switch "I'm bringing it".
   - On your own message the switch starts on. If you're already bringing something, it starts off and reads "You're bringing rolls. Turn this on to swap.", because one each still holds.
   - From a friend's message the switch starts off and the item goes on open.
   - Add puts it on the list (and claims it, swapping your current claim, when the switch is on).
4. **Split it.** This opens money-1's "Split the cost" with a mint banner quoting the message, "What it was for" and the total filled in, you as the payer, and its people: "Going · 8" before the event's day ends and "Who came · 8" after. The button reads "Split $40 among 8". It adds one cost exactly as money-1's split does.
5. **Make an event.** This opens New event with the banner, the name, the day, the time, and Who's it for filled in. Who's it for is the event's own group and circle in an event chat, or the group in the crew chat. When the message has no day or time, only the name is filled in ("Pick a day", "Add a time"). The button reads "Send to The Usuals". Whoever sends it hosts it.
6. **Start a date poll.** This opens Find a date with the banner, the name, and the days the message names as day tiles, which you can still remove or add to. With no days in it, the tiles are empty and the line reads "Add the days to offer." Sending makes the poll as Find a date does today.
7. **The grey line.** Once the thing is made, a grey line sits right under the message it came from. The underlined part is a link that opens what was made:
   - "You added **chips** to the bring list"
   - "Dana split **$40 for ice and drinks** among 8"
   - "Sam made **Leftovers lunch**, Sun at 1 PM"
   - "Priya started a date poll for **Game night**"

   On your phone the form slides away and the line unfolds under the message, which glows once (Motion 45). On friends' phones the line arrives like any message (Motion 21).
8. **Nothing without a tap.** Every action opens the usual form, filled in. Nothing is made until its button is tapped, and backing out leaves no trace.
9. **Who can do it.** The same people who can do each thing today, from a message in a chat they can read. Split it works only on your own message.
10. **Version 1.5 phones keep working.** In an event chat the line is a grey-line row that a 1.5 phone doesn't know, so it leaves it out. Its own calls to the four server functions work as before.

**Tables:** no new ones. The grey line is a `system` row in `event_messages` or `group_messages`. Its `data.line` is one of `bring_added`, `cost_split`, `event_made` or `poll_started`, with the id of the message it came from and the id of what was made, and nothing else: no name or amount. The phone reads those from the thing itself, under its own access rules.

No existing server function changes, so nothing here collides with PR 96 or nudges-1. There are two new ones:

- `bring_from_message(message_id, label, bring_it)` adds the item to the event's bring list, as `add_slot` does. With `bring_it` set, it also claims the item and gives up the caller's current claim on that event. Then it writes the line, all in one go.
- `mark_made_from_message(message_id, made_kind, made_id)` writes the line for an event, a date poll or a cost the phone has just made with today's `create_event`, `create_poll` or money-1's split. The server checks that the caller made it, within the last 10 minutes, in the same group as the chat (and, for a cost, on that chat's event), and that no line exists for it yet.

Error codes RD072 to RD079 are set aside for this piece. Names go into `docs/names.json` in the same change.

**Motions:** new: Motion 45 · A plan lands in the chat (`MotionChatPlanLands`). Reused as built: Motion 38 (the hold menu), Motion 10 (the sheet and the three forms), Motion 31 (the split's shares), Motion 41's glow (inside Motion 45), Motion 21 (the line on friends' phones), and Motion 11 tile 4 (press-down on the actions). Under Reduce Motion, Motion 45 is the fast crossfade with no glow.

**Not yet:** cards in the chat for what was made (piece 5); chips that offer an action without the hold menu (piece 6); reading a message with AI or on the server; uneven splits; a cost split from a friend's message; any action on a card or a grey line.

**Done when**

1. Holding your own message in an event chat shows the four actions in their own group. A friend's message shows three, with no Split it. The crew chat shows two. A chat whose bring list is off, a cancelled event's chat, a card, a grey line and an offline phone show what line 1 of Builds says.
2. Add to bring list from "I'll bring chips" opens the sheet filled in with the switch on. Adding puts Chips on the list claimed by you. If you were bringing rolls, rolls goes back to open. From a friend's "Can someone grab ice?" the item goes on open.
3. Split it from "I paid $40 for ice and drinks" opens Split the cost with Ice and drinks, $40.00 and the Going list (Who came after the event). Splitting adds one cost with you as payer, exactly as money-1's split from Home does, and the `expense_new` push goes out as usual.
4. Make an event from "Leftovers lunch Sunday at 1?" opens New event with Leftovers lunch, the coming Sunday and 1:00 PM, for the chat's group (and circle). "Same again next month?" fills only the name. Saving makes the event with the sender as host.
5. Start a date poll from "Game night, Fri or Sat?" opens Find a date with Game night and the coming Friday and Saturday. A message with no days opens it with none. Sending makes the poll.
6. The plan reader's tests cover at least 40 example messages: days by name and date, "tonight" and "tomorrow", times with and without AM/PM, amounts with and without cents, "I'll bring", "I can bring" and "bringing", and messages with nothing to find. Each gives the expected name, days, time, amount and item.
7. After each of lines 2 to 5, the grey line sits under the source message on every phone in the chat within a few seconds, and its link opens the item, the cost, the event or the poll. Your phone plays Motion 45.
8. Backing out of any sheet or form makes nothing and writes no line.
9. The access tests prove these refusals, as the seven test people:
   - a message from a chat the caller can't read
   - a deleted message, or one whose author the caller blocked or is blocked by
   - Split it on someone else's message, or a line for a thing the caller didn't make, made elsewhere, or made too long ago
   - a thing the caller couldn't make from the event page

   Someone who can read the chat but not the thing made (an event for a circle they aren't in) sees "Sam made an event" with no name and no link. Nobody writes a line from the phone.
10. A phone on 1.5 opens an event chat with these lines in it, sees none of them, and its New event, Find a date, bring list and Add expense still work.
11. Every new state matches its light and dark board, on a small and a large phone and at the largest text size, with goldens.

## Decided

Caleb's answers, with the date, and the defaults this plan takes. A build treats these as settled.

- Plans made from a message land as a grey line, not a card (Dec 14).
- The boards and their defaults, approved Dec 14:
  - the plan actions get a group of their own in the hold menu
  - Split it shows only on your own message
  - the crew chat shows only Make an event and Start a date poll
  - Add to bring list is a sheet, with "I'm bringing it" on for your own message and swapping under one each
  - Split it reuses money-1's Split the cost, with Going before the event and Who came after
  - a plain-rules reader on the phone, no AI
- **Built side by side (Caleb, Dec 14):** each part in its own thread and branch, joined onto `chat-4/actions` for one pull request into `dev`. Caleb tests pieces 4 to 6 together on `chat-4-6/try`, then asks for tweaks. See `chat-4-6-together.md`.
- **Default:** what was made, and its line, are written by two calls (making it, then `mark_made_from_message`), so no existing function changes. If the second call fails, the phone retries it from the outbox, as a message does. Only the bring list's swap is done in one server call, because a half-done swap would lose your claim.
- **Default:** the reader reads English only and takes the phone's own time zone. A weekday means the next one to come (today counts if the time hasn't passed). A time with no AM or PM from 1 to 11 reads as PM, and 12 as noon. "Tonight" is today with no time. Two or more days in a message go to a date poll; one day goes to an event. Whatever it gets wrong, the person fixes in the form.
- **Default:** the event's name is the message with its days, times, "at" and closing punctuation taken off ("Leftovers lunch Sunday at 1?" gives "Leftovers lunch"), cut to the name's length limit. A date poll's title works the same way. A bring item is what follows "bring", up to the first comma, "and", "too" or full stop.
- **Default:** the grey line keeps its place under its source message even when messages came in between. If the source message is deleted, the line moves to where its own time puts it. It goes when the chat clears; what was made stays.
- **Default:** the line names nothing in the row itself (only ids). A person who can't see what was made sees the line with no name and no link.
- **Default:** a line sends no push of its own. What was made sends its usual pushes (`event_new`, `poll_new`, `expense_new`); adding to the bring list sends none, as today.
- **Default:** Make an event from an event chat keeps that event's circle in Who's it for. The person can still change it.
- **Default:** error codes RD072 to RD079 (set aside so the parts can't clash). The migration's timestamp comes after the last merged migration's; the join renames it if needed. PR 90 (held) keeps any rate-limit kind this piece adds when it is rebased.
- **Default:** testing as Caleb set on Dec 13. The full suites run on GitHub, and the thread runs the tests for what it changed, `flutter analyze` and `scripts/check_all.py`, and makes goldens locally.
- **Default:** a piece gets no `sprint-<n>` tag. It ships in the next release once Caleb has checked it on phones.

## Parts

The parts run at the same time, each in its own thread and branch (`chat-4-6-together.md`). Each gets its own part note, `docs/sprints/chat-4-part-<x>.md`. G is shared with pieces 5 and 6.

| Part | What it builds | Branch | Starts after | Done when lines |
| --- | --- | --- | --- | --- |
| G | Groundwork: the plan reader, the agreed names, the stub files, the banner | `chat-4/groundwork` | this plan approved | 6 |
| A | Server: `bring_from_message`, `mark_made_from_message`, the lines, access tests, names | `chat-4/server` | this plan approved | 9, 10 (server) |
| B | The hold menu's group, Add to bring list, the grey lines and Motion 45 | `chat-4/hold-menu` | G pushed | 1, 2, 7, 8 |
| C | Split it, Make an event and Start a date poll, opened filled in | `chat-4/forms`, cut from `money-1/event-costs` | G pushed | 3, 4, 5, 10 (app) |
| Join | Merge A, B, C (and G) onto the piece branch, the checks, the pull request | `chat-4/actions` | A, B and C pushed | all, together |
| Close | One close for pieces 4 to 6 | `chat/close-4-6` | chat-4, chat-5 and chat-6 merged | 11, all on `dev` |

### Part G · Groundwork (for pieces 4, 5 and 6)

- **Builds:** line 2 (the plan reader), and the seams the other parts plug into. Nothing changes on screen.
- **Owns, while it runs:**
  - `lib/features/chat_plan/plan_reader.dart` (and files beside it) and its tests in `test/features/chat_plan/`
  - `ChatLineMade` in `lib/features/chat/chat_line.dart`, with the thread placing it under its source message
  - the stub files `start_bring.dart`, `start_split.dart`, `start_event.dart`, `start_poll.dart`, `made_line_text.dart`, `made_card.dart` and `lib/features/chat_cards/host_row.dart`
  - the "From X's message" banner in `lib/core/widgets/`
  - fake repositories for the new server functions in `test/support/`
- **Gives the other parts:** `PlanReader.read(text, now, zone)` → `PlanReading` (name, days, time, amount in cents, bring item, all optional), and `PlanStarter.start(context, action, source, reading)`. The part note also lists every name in `chat-4-6-together.md`'s "What G agrees up front", with the line's `data` shape and each server function's arguments, results and error codes.
- **Done when:** line 6, the stubs compile, and every existing test and golden passes unchanged.
- **Notes:** the reader is pure Dart, with no Flutter, no network and no strings, so piece 6 reads the same way. After G, each stub file belongs to the one part `chat-4-6-together.md` names, and G's thread touches none of them again.

### Part A · Server

- **Builds:** the server half of lines 3 to 10.
- **Owns:** one migration in `supabase/migrations/`, its tests in `supabase/tests/`, and `docs/names.json`.
- **Leaves alone:** `lib/`, and every existing server function.
- **Gives the other parts:** `bring_from_message` and `mark_made_from_message` exactly as G's note names them.
- **Done when:** lines 9 and 10 on the server.
- **Notes:** use `schema-architect`, then `/rls-audit`.
  - One helper checks the message: it is in `event_messages` or `group_messages`, the caller can read that chat, it isn't deleted or a card or line, and nobody in the pair has blocked the other.
  - Split it also checks that the caller wrote the message.
  - A crew chat message can only lead to an event or a poll for that group.
  - The line rows follow the event chat's clear-after rules and the crew chat's year.
  - `data` carries only ids, so the access tests can prove a circle event's name never reaches someone outside the circle.

### Part B · The hold menu, Add to bring list and the lines

- **Builds:** lines 1, 3, 7 and 8.
- **Screens and boards:** `V2ChatHoldPlan`, `V2BringFromChat`, `V2ChatMadeLines` and their dark twins, and `MotionChatPlanLands`.
- **Owns:** the plan group in `chat_hold_actions.dart` and `chat_hold_menu.dart`; the new lines' words in `chat_line_words.dart`; and in `lib/features/chat_plan/`, `start_bring.dart`, the bring sheet, `made_line_text.dart` (the line and its link) and Motion 45.
- **Leaves alone:** `lib/features/bring/` (it adds one method to the bring repository's interface and its Supabase class only).
- **Done when:** lines 1, 2, 7 and 8, against G's fake server until A is joined.

### Part C · Split it, Make an event, Start a date poll

- **Builds:** lines 4, 5 and 6 of Builds.
- **Screens and boards:** `V2ExpenseFromChat`, `V2CreateFromChat`, `V2PollFromChat` and their dark twins.
- **Owns:** `start_split.dart`, `start_event.dart` and `start_poll.dart`. It also owns a "from a message" start in money-1's `lib/features/split/` (Split the cost already takes an amount and a note), in `lib/features/event_form/` (beside "from a headcount"), and in `lib/features/poll_form/`.
- **Done when:** lines 3, 4, 5 and 10 in the app.
- **Notes:** cut from `money-1/event-costs` with G merged in. If PR 96 changes while it is tested, merge it in again. The forms look as they do today apart from the banner and the filled fields, so shipped goldens stay; any that move are listed under "Look changes".

### Join

Once A, B and C are pushed, one thread merges them (with G) onto `chat-4/actions` and renames the migration if a later one has merged. It runs `flutter analyze`, the changed tests, `scripts/check_all.py` and the database tests, then opens "Chat 4 · Messages that do things" into `dev`. That pull request merges after PR 96.

### Close

One close for pieces 4, 5 and 6, once all three are merged into `dev`. One thread, on `chat/close-4-6`:

- the full checks on `dev` (on GitHub), the database tests and `/rls-audit`;
- a `reviewer` pass over the three pieces against their plans, in light and dark;
- the phone steps, `docs/sprints/chat-4-6-phone-steps.md`, including this plan's line 7 on two phones and line 10 on a phone still on 1.5;
- `/handoff`: a note per piece (`docs/sprints/chat-4.md`, `chat-5.md`, `chat-6.md`), and `docs/HANDOFF.md` rewritten.
