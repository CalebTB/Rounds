# Chat piece 4 · Messages that do things

Dates: Dec 15 to 16, 2026. Status: built and merged into `dev`; waiting on Caleb's phone steps. A piece has no sprint tag: it ships in the next release once Caleb has checked it on phones.

Plan: `docs/sprints/chat-4-plan.md`, approved by Caleb on Dec 14, 2026 (11:00 PM Central), with `docs/sprints/chat-4-6-together.md`, which runs pieces 4, 5 and 6 side by side. The parts were built at the same time on their own branches and joined onto `chat-4/actions` for one pull request, [PR 100](https://github.com/CalebTB/Rounds/pull/100), merged into `dev` on Dec 15 (9:58 PM Central). Part notes:

- Part G · Groundwork for pieces 4 to 6: [`chat-4-part-g.md`](chat-4-part-g.md) (`chat-4/groundwork`)
- Part A · Server: [`chat-4-part-a.md`](chat-4-part-a.md) (`chat-4/server`)
- Part B · The hold menu, Add to bring list and the lines: [`chat-4-part-b.md`](chat-4-part-b.md) (`chat-4/hold-menu`)
- Part C · Split it, Make an event, Start a date poll: [`chat-4-part-c.md`](chat-4-part-c.md) (`chat-4/forms`)

Changed after the merge by Caleb's simulator run (Dec 15) in [PR 102](https://github.com/CalebTB/Rounds/pull/102), and by the crew chat's + in [PR 107](https://github.com/CalebTB/Rounds/pull/107); both are folded in below and in `chat-6.md`. One close for pieces 4 to 6 on `chat/close-4-6`: this note, `chat-5.md`, `chat-6.md`, the phone steps [`chat-4-6-phone-steps.md`](chat-4-6-phone-steps.md) and the hand-off.

## What was built

From the six boards, their dark twins and Motion 45 copied into `design/` by Part B's "Design:" commit (49fe978, Caleb's yes with the plan):

- **The plan reader** (Part G, Builds 2). `PlanReader.read(text, now, zone)` in `lib/features/chat_plan/`: plain rules on the phone, no AI and no network, that find a name, days, a time, an amount and "I'll bring …". Piece 6 reuses it.
- **Plans in the hold menu** (`V2ChatHoldPlan`, Part B, Builds 1). A second group between Reply and Copy, and Delete or Report. As built after Caleb's Dec 15 call: an event's chat offers **Add to bring list** (while its bring list is on) and **Split it** (your own message only); the crew chat offers **Make an event** and **Start a date poll**. None in a cancelled event's chat, offline, or on a card, a grey line or a message still sending. The menu scrolls its actions when they don't fit.
- **Add to bring list** (`V2BringFromChat`, Part B, Builds 3). A sheet (Motion 10) with "What's needed" filled in. Your own message has "I'm bringing it", on unless you already bring something ("You're bringing rolls. Turn this on to swap."). A friend's message has a note and no switch, and the item goes on open. One server call adds, claims and swaps.
- **Split it** (`V2ExpenseFromChat`, Part C, Builds 4). Money piece 1's Split the cost, with the "From your message" banner, the note and total filled in, you as payer, and "Going · N" before the event's day ends or "Who came · N" after.
- **Make an event** (`V2CreateFromChat`, Part C, Builds 5). New event with the banner, the name, the day, the time and Who's it for (the crew chat's group). With no day or time in the message, only the name.
- **Start a date poll** (`V2PollFromChat`, Part C, Builds 6). Find a date with the banner, the name and the message's days as tiles, or none ("Add two days or more to send it.").
- **The grey line** (`V2ChatMadeLines`, Parts A and B, Builds 7). "You added **chips** to the bring list", "Dana split **$40 for ice and drinks** among 8": the name underlined, opening what was made. It sits right under its message. On your phone it rises in and the message glows once (Motion 45); friends get it as any message (Motion 21); Reduce Motion gets the crossfade. An event or date poll line turns into piece 5's card where the reader can see the event.
- **Nothing without a tap** (Builds 8). Backing out of any sheet or form makes nothing and writes no line.
- **The "From X's message" banner** (`FromMessageBanner`, `lib/core/widgets/banner/`, Part G).

## What was left out, and why

- Everything on the plan's "Not yet" line: cards (piece 5), chips (piece 6), AI or server reading, uneven splits, a split from a friend's message, actions on a card or a grey line.
- **Make an event and Start a date poll from an event's chat** (Caleb, Dec 15): event chats stay about their event. The plan's "Make an event from an event chat keeps that event's circle" default no longer applies. Built in PR 102.
- **An outbox that outlives the app** for the line (Part C). If the line can't be written within about 8 minutes while the app is open, the thing stays made with no line.
- **A rate-limit kind** for the lines (Part A). Each line needs a new thing the caller made, and making it is already limited.

## Schema changes

| Migration | Adds | Changes |
| --- | --- | --- |
| `20261215051500_chat_made_from_message.sql` (Part A) | functions `bring_from_message`, `mark_made_from_message`, and the owner-only helpers `chat_made_source`, `chat_made_line_data`; constraints `event_messages_made_line_known`, `group_messages_made_line_known`; unique indexes `event_messages_one_made_line`, `group_messages_one_made_line`; config `made_line_window_minutes` (10) | the `event_messages` read policy also hides a made line by someone the reader blocked; comments on both chats' `data` |
| `20261216060000_chat_made_in_crew_chat.sql` (PR 107) | `mark_made_in_crew_chat` (the crew chat's +, see `chat-6.md`) | both made-line rules rewritten so a missing `actor_id`, `source_id` or `made_id` fails (a `jsonb_typeof` check on a missing key came out null, and a null check passes); the crew chat's line may leave `source_id` out |

No new table. The line is a `system` row with `data {line, actor_id, actor_name, source_id, made_id}`, `line` one of `bring_added`, `cost_split`, `event_made`, `poll_started`. No title, label or amount.

**Errors:** RD072 `message_not_found`, RD073 `not_a_message`, RD074 `no_event_here`, RD075 `not_your_message`, RD076 `made_not_found`, RD077 `already_marked` (the phone treats it as done). RD078 and RD079 stay free. With piece 5's RD080, the next free code is **RD085**.

## Decisions made along the way

**Caleb's**

- Plans made from a message land as a grey line, not a card (Dec 14, with the plan).
- **Event chats stay about their event** (Dec 15, on the simulator): only Add to bring list and Split it there; Make an event and Start a date poll are the crew chat's. Event chats keep the + menu's Poll. The Chat canvas boards were redrawn on Dec 16.

**Part G** (details in its note)

- **G1.** The line keeps `actor_id` and `actor_name`, as every grey line does, so a phone can say "Dana split …".
- **G2.** `made_kind` is `cost`, `event` or `poll`; a date poll's `made_id` is its event's id.
- **G3.** Error codes as above, RD080 for piece 5's read.
- **G4.** `chat_card_events` carries `host_id` for piece 6's row.
- **G5.** The reader doesn't cut a name; the form cuts it to its field's limit.
- **G6.** Reader rules: days earliest first; "next Friday" is the coming Friday; lower-case "sat", "sun", "wed" aren't days; "grab", "get" and "pick up" bring only after someone who'd do it; a bring item drops "the/some/a/an" and gets a capital; with an amount, "I paid", "Spent" or "Grabbed" leave the name.
- **G7.** The reader uses the app's `CalendarDay`, `ClockTime` and `PhoneTimeZone`.
- **G8.** Every message of yours carries piece 6's chip slot, so a message keeps its place as it sends.
- **G9.** The New line can sit above a made line.

**Part A**

- **A1.** As G1.
- **A2.** In an event chat, a made line by someone you blocked is hidden (the crew chat already did this).
- **A3.** "Made by you" is the event's `creator_id` or the cost's `payer_id`, within `made_line_window_minutes` (10).
- **A4.** From a one-off's chat, Make an event may only mark a one-off, and a date poll isn't possible (it needs a group). Moot in the app since Caleb's Dec 15 call.
- **A5.** Cut from `dev`, not PR 96; its timestamp comes after money-1's, so no rename.

**Part B**

- The bring sheet follows the board: a friend's message shows a note, no switch.
- The plan group shows only when it has something.
- `startPlan` is shared with piece 6's chips.
- The line is one tap target and opens the tab under the chat, so Back returns there.
- Names mid-sentence are lower-cased ("added chips"), unless all capitals ("BBQ sauce").
- The hold menu scrolls its actions when they don't fit (the smallest phone at the largest text).
- No new bring repository method.

**Part C**

- **C1.** Split it's people are the group's members Going, you first as payer, before and after the event.
- **C2.** A message with several days fills in the earliest for Make an event.
- **C3.** Who's it for never offers just a guest list from a message.
- **C4.** No form opens when the chat's event can't be read, is a one-off, is cancelled or still a date poll (for a split), or on someone else's message (for a split).
- **C5.** The banner sits `space-2` under the top bar, so those forms' fields start 4 points lower.
- **C6.** Find a date's line under the days uses the board's words.
- **C7.** A reader's name, total or note is cut to its field's limit before the form opens.

**After the merge (PR 102, simulator fixes)**

- "next week": with "next week" in a message, a weekday is next week's (Monday to Sunday), and the name drops "next week".
- Making a plan from the hold menu clears that message's chips, as Not now does.

## Names added or changed

In `docs/names.json`, under server functions: `bring_from_message`, `mark_made_from_message`, `chat_made_source`, `chat_made_line_data` (and `mark_made_in_crew_chat`, PR 107). No table, tab or rename. Strings start `chatPlan`, `chatBring`, `chatMade`, `fromYourMessage`, `fromTheirMessage`, `splitGoing`, `splitNoteGoing`, `pollFormDaysFromMessage`, `pollFormNoDaysFromMessage`. Icons `plan_bring`, `plan_split`, `plan_event`, `plan_poll` and `quote`.

## Look changes

From PR 100: the hold menu's goldens `MvpChatMenu`, `MvpChatMenuOwn`, `V2ChatHold`, `V2ChatHoldOwn` and their dark twins gained the plan group; new goldens `V2ChatHoldPlan`, `V2BringFromChat`, `V2ChatMadeLines`, `V2ExpenseFromChat`, `V2CreateFromChat`, `V2PollFromChat`, light and dark. From PR 102: the same hold menu goldens and `V2ChatHoldPlan` lost Make an event and Start a date poll in an event's chat. The close changes no golden.

## Known bugs and rough edges

- The reader is English only and reads "12/20" month first. "Friday night dinner" reads as "Night dinner". Mistakes are fixed in the form.
- On a Saturday, "Fri or Sat?" offers today and next Friday ("today counts if the time hasn't passed").
- A made line stays when what it names is removed (a bring item or a cost deleted); it shows with no link.
- If the line can't be written within about 8 minutes, nothing says so; the thing is made and opens from its own place.
- **A message can make more than one thing.** Nothing stops holding the same message again and making a second event or poll from it; each gets its own line under the message. Found on the simulator, Dec 15. Kept as built for now; it's in the open questions.
- **`V2ChatMadeLines` still draws an event line and a date poll line in an event's chat,** both on its golden and in `design/`, though event chats no longer make either. The Chat canvas board was redrawn on Dec 16 (bring and cost lines only); the golden follows when the redrawn boards are copied into `design/` (a "Design:" commit Caleb asks for).

## Done-when checks

1. **Passed, as changed by Caleb on Dec 15**, in `test/features/chat_plan/plan_hold_test.dart`: your own message in an event chat offers Add to bring list and Split it; a friend's offers Add to bring list; the crew chat offers Make an event and Start a date poll; bring list off, a cancelled event, a card, a grey line and offline as Builds 1 says. Caleb tried it on two simulators on Dec 15. **Not run:** real phones (phone steps 1).
2. **Passed** in `plan_hold_test.dart` ("Done when 2": chips claimed, rolls swapped back to open, a friend's ice on open) and on the server in `chat_made_from_message_test.sql`. **Not run:** real phones (phone steps 2).
3. **Passed** in `start_split_test.dart` (Ice and drinks, $40.00, Going before, Who came after, one cost with you as payer, the line). The `expense_new` push is money-1's own and unchanged. **Not run:** the push on a real phone (phone steps 3).
4. **Passed, in the crew chat** (Caleb, Dec 15), in `start_event_test.dart`: Leftovers lunch, the coming Sunday, 1:00 PM, the group; "Same again next month?" fills only the name; the sender hosts (and is Going, PR 106). **Not run:** real phones (phone steps 4).
5. **Passed, in the crew chat,** in `start_poll_test.dart`: Game night with two days; no days opens empty. **Not run:** real phones (phone steps 5).
6. **Passed:** `plan_reader_test.dart` covers 55 example messages, plus "next week" (PR 102).
7. **Passed** in `plan_hold_test.dart` and `plan_lines_test.dart` (under its message, each kind's words, the link, Motion 45 once), and on two simulators on Dec 15. **Not run:** two real phones, and Reduce Motion on a real iPhone (phone steps 2 and 12; Reduce Motion on iPhone was fixed in PR 105).
8. **Passed:** a Cancel test in each of `plan_hold_test.dart`, `start_split_test.dart`, `start_event_test.dart`, `start_poll_test.dart`.
9. **Passed** in `chat_made_from_message_test.sql` (84 checks, as the test people) and the close's access audit (`chat-6.md`, "Checks at the close").
10. **Server half passed** (no existing function changed; a 1.5 phone's `ChatLine.fromData` returns null for an unknown line). **Not run:** a phone on 1.5 (phone steps 8).
11. **Passed for the goldens:** all six boards, light and dark, match on `dev` (CI's board-shot suite), and the forms and the hold menu are checked on the smallest and largest phone at the largest text in widget tests. **Not run:** the smallest real phone (phone steps 9). `V2ChatMadeLines` and `V2ChatHoldPlan` in `design/` are out of date (above).

## Where the next piece picks up

See `chat-6.md`, which closes all three.
