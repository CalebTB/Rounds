# Chat piece 2 · Crew chat, headcount and polls · the plan

**Approved by Caleb on Dec 13, 2026**, together with the dark twins of the piece's boards ("Approve as written" on the thread's card, then "start plan!").

Written on Dec 13, 2026, in the "Plan Chat Deep Dive screens" thread, from the Chat deep dive plan (https://claude.ai/artifact/9UHbNaVvr1ADwfgQMMGJpB), the boards Caleb approved on Dec 12 on the Chat canvas (https://claude.ai/artifact/WCP23Azerp2ccZUAenej62), their dark twins drawn on Dec 13, and the repo on `dev` with Chat piece 1 merged (PR 85, Dec 13). Caleb's changes:

- Dec 13: pieces 2 (crew chat) and 3 (the headcount) are planned and built together, with the chat polls he added on Dec 12. This plan is named `chat-2` and covers all three, so the next piece keeps the deep dive's numbering, `chat-4` (messages that do things).
- Dec 12: chat polls in every chat, from Event detail 3's "Which pie?" poll. They share the + button and the live card with the headcount.

## The piece

**Goal:** each group gets one crew chat, opened from a card at the top of the Crew tab, with everything piece 1 gave the event chat. In the crew chat anyone can ask who's free, and anyone can turn the answers into an event. In any chat anyone can start a poll.

**Needs first:**

1. Chat piece 1 merged into `dev`. Done Dec 13 (PR 85).
2. The 12 light boards, their 12 dark twins and Motions 42 and 43 copied from the Chat canvas into `design/`, and listed in `design/INDEX.md` under a "Chat piece 2" heading, as a "Design:" commit. **Approving this plan says yes to that commit**, and to adding the new tables to `docs/spec/v1-feature-spec.md` as Caleb's edit. Both are done as piece 1's were.

**Screens** (Chat canvas, Planned page; each with a `DarkV2…` twin in the row below it):

Crew chat and headcount:

- Crew tab with the crew chat: `V2CrewChatCard`
- Crew chat: `V2CrewChat`
- Crew chat, nothing yet: `V2CrewChatEmpty`
- Notifications, crew chat: `V2CrewChatBell`
- Ask who's free: `V2HeadcountAsk`
- Headcount in the crew chat: `V2HeadcountCard`
- Headcount, ready to make an event: `V2HeadcountHost`
- New event from a headcount: `V2CreateFromHeadcount`
- Headcount became an event: `V2HeadcountDone`

Polls:

- Add to the chat (the + menu, in an event chat and in the crew chat): `V2ChatAddMenu`
- New poll: `V2PollAsk`
- Poll in the chat: `V2PollCard`

The crew chat's muted, offline, not sent, delete and report states look as the event chat's boards (`MvpChatMuted`, `MvpChatOffline`, `MvpChatFailed`, `MvpChatDelete`, `MvpChatReport`) and piece 1's.

**Builds**

The crew chat:

1. **One crew chat per group.** Every group has one, always there, never made by hand. A circle doesn't get its own, and a one-off has none (it has its event chat).
2. **The card on the Crew tab.** Under the group's name and Invite, above Birthdays: "Crew chat", the last message with who sent it and when, and an unread count. A muted chat shows its bell crossed out. With nothing yet it reads "Say hi to The Usuals". Tapping it opens the crew chat (Motion 10). Its last line crossfades when a message lands.
3. **The crew chat.** The thread titled "Crew chat" over the group's name, the bell switch, and "Messages clear after a year". Everything the event chat does: send and arrive (Motion 21), the New line, failed and offline sends, delete, report, block hiding, the hold menu and reactions, replies, mentions of the group's people, and the "3 new" pill.
4. **Nothing yet.** The drifting circles, "Say hi to The Usuals", one line on who can read it, and "Ask who's free", which opens the headcount (Builds 11).
5. **Talk lasts a year.** A crew message is cleared 365 days after it was sent (`crew_chat_keep_days`), by a nightly job. Reactions, headcounts and polls go with their message. An event made from a headcount stays.
6. **Who can read it.** The group's active members, less anyone they blocked, as in an event chat. Someone who left reads nothing; on coming back they read it again. Deleting the group takes its crew chat with it.
7. **Pushes.** A new kind, `crew_message`, works as `chat_message` does: one push, then quiet until the person opens the chat, with the same merged bell row. Muting the crew chat (its bell) or the whole group (Sprint 16) stops the pushes, but the bell still gets its row. Mentions (`chat_mention`) and reactions (`chat_reaction`) work as in an event chat.
8. **The bell row.** "Jordan and 2 others wrote in the crew chat", with the group's name and the time. Tapping it, or the push, switches to that group if needed and opens its crew chat.
9. **Pushes only to phones that can open them.** A phone tells the server its app version when it registers for pushes. Crew, headcount and poll pushes go only to phones on a version that has them. A phone still on 1.5 gets none, and its bell list already leaves out a kind it doesn't know.

The headcount (crew chat only):

10. **The + button.** Beside the message box. In the crew chat it opens a small menu with Poll and Ask who's free; in an event chat, Poll alone (`V2ChatAddMenu`). Offline it is dimmed.
11. **Ask who's free.** A sheet with the question and an optional day, picked on the phone's own date screen, and Ask. The card unfolds out of the message box (Motion 42).
12. **The headcount card.** "Priya asked", the question, the day, then In, Maybe and Out, each with faces and a count, and "6 of 9 answered". Your answer is filled plum. Tapping a row answers (Motion 5), tapping another changes it, and tapping yours takes it back. Answers land live (Motion 42: the bar grows, a face drops in, the count rolls).
13. **Make it an event.** Under the card, for anyone in the group, once someone is In. It opens the New event form filled in: the question as the name, the day, the group, and "4 people said In. They'll be marked Going. The other 5 get the invite." Whoever sends it hosts.
14. **The headcount becomes the event.** Saving makes the event, marks the In people Going, and closes the headcount. A grey line "Priya made Lake day an event" and an event card with its date tile join the chat, and the card folds its In row into Going (Motion 43). Tapping the event card opens the event (Motion 14). A cancelled event shows as cancelled on the card.
15. **Closing a headcount.** Whoever asked can close it from the hold menu; it reads "Closed" and takes no more answers.

Polls (every chat):

16. **New poll.** A sheet with the question, 2 to 6 choices ("Add a choice"), and "People can pick more than one". Send poll puts the card in the chat (Motion 42's unfold).
17. **The poll card.** "You asked" or "Priya asked", the question, "Pick one" or "Pick any", each choice with faces and a count, and "6 of 12 voted". Tapping a choice votes, tapping it again takes it back, and with "Pick one" tapping another moves the vote. Votes land live as the headcount's do.
18. **Closing a poll.** Whoever asked closes it from the hold menu. It reads "Closed. Pumpkin won." (a tie names each choice that tied), and takes no more votes.
19. **The hold menu on a card.** Reactions and Reply as on any message, Close for whoever asked while it's open, Delete for whoever asked, Report for everyone else. No Copy.

Under all of it:

20. **One chat screen for both rooms.** The chat code learns which chat it shows (a `ChatRoom`: an event's or a group's). The screen, the thread and outbox, the copies kept on the phone, the live changes and the repository all take a room, so the crew chat is the event chat's code, not a copy of it.
21. **Version 1.5 phones keep working.** They never read the crew chat's tables. A poll in an event chat is written so a 1.5 phone leaves it out of the thread instead of failing.
22. **Safe with newer messages.** A card this build doesn't know reads "Update Rounds to see this", as piece 1 set up.

**Tables:**

- `group_messages`: as `event_messages`, with `group_id` in place of `event_id`, and `reply_to_id` from the start. Kinds: `text`, `system`, `headcount`, `poll` and `event` (the event made from a headcount).
- `group_message_reactions`: as `message_reactions`, for crew messages.
- `group_chat_state`: one row per person per crew chat: muted, last read.
- `headcounts`: the message it lives in, the question, the optional day, who asked, when it closed, and the event it became.
- `headcount_answers`: one per person per headcount: `in`, `maybe` or `out`.
- `chat_polls`: the message it lives in (an event's or a group's), the question, one pick or many, who asked, when it closed.
- `chat_poll_choices`: 2 to 6 per poll, in order.
- `chat_poll_votes`: one row per person per choice they picked.
- `device_tokens` gains `app_version`.
- New server functions on the event chat's pattern: `send_group_message`, `delete_group_message`, `report_group_message`, `react_to_group_message`, `take_back_group_reaction`, `set_group_chat_muted`, `mark_group_chat_read`, `group_chat_summary`, `clear_old_group_chats`. For the cards: `ask_headcount`, `answer_headcount`, `close_headcount`, `headcount_to_event`, `start_chat_poll`, `vote_in_chat_poll`, `close_chat_poll`. `register_device` takes the app version.
- New notification kind `crew_message`. `chat_reaction` and `chat_mention` also carry a crew message.
- New shared values: `crew_chat_keep_days` (365), `poll_choices_max_count` (6) and `poll_choice_max_length`, and the app version that first has crew pushes.

All of them go into `docs/names.json` in the same change. The date poll's names (`create_poll`, `vote_on_poll`, `date_poll_*`, `lib/features/poll/`) stay as they are; the chat poll's are all `chat_poll…`.

**Motions:** new Motion 42 · The headcount fills (`MotionHeadcountFill`), also used by polls, and Motion 43 · Headcount becomes the event (`MotionHeadcountEvent`, built on Motion 22). Reused as built: Motions 38 to 41 (piece 1), Motion 5 (In, Maybe, Out), Motion 10 (opening the crew chat, the sheets, the form), Motion 13 tiles 4 and 6 (the drifting circles, the unread count), Motion 14 (the event card opens its event), Motion 15 tile 5 (offline) and Motion 21 (send and arrive). Under Reduce Motion each new motion is the fast crossfade.

**Not yet:** a crew chat for a circle; a headcount in an event chat; polls for guests on the web; messages that do things, live cost cards and suggestions (pieces 4 to 6); a typing sign, read receipts, photos and editing a message. Find a date stays its own date poll.

**Done when**

1. The Crew tab shows the crew chat card with the last message, who sent it, the time and the unread count, and "Say hi" when there's nothing yet. It matches its board in light and dark.
2. Tapping the card opens the crew chat. A message sent there arrives on a friend's phone within a few seconds, and the card's last line changes.
3. Reactions, replies, mentions, delete, report and the "3 new" pill work in the crew chat exactly as in an event chat.
4. Someone who left the group, and anyone outside it, reads nothing of its crew chat. A blocked person's messages, reactions, answers and votes are never shown or counted.
5. A crew message older than a year is cleared by the nightly job, with its reactions, headcount or poll, and an event made from a headcount stays.
6. A friend gets one push for a run of crew messages, and the bell shows one row for them. Muting the crew chat or the group stops the pushes, not the row. Tapping the push or the row opens that group's crew chat.
7. A phone on 1.5 gets no crew, headcount or poll push, and its event chats still open, send and receive with a poll in them.
8. Ask who's free puts a headcount card in the crew chat (Motion 42). Answering In, Maybe or Out fills your row, changes it and takes it back, and a friend's answer lands live.
9. Make it an event opens the New event form filled in with the name, the day and the In count. Saving makes the event with its asker as host, the In people Going, the headcount closed, and the grey line and event card in the chat (Motion 43).
10. Pressing Make it an event a second time, from another phone, makes no second event and says it's already an event.
11. In any chat, a poll of 2 to 6 choices can be sent, voted on with one pick or many, the vote changed and taken back, and the votes land live.
12. Whoever asked can close a poll or a headcount, and it shows the result and takes nothing more. Nobody else can.
13. Every new table has row-level security, policies and tests, as each of the seven test people: a member, someone who left, someone outside the group and the signed-out caller. Nobody writes any of them from the phone, and sending, answering and voting are rate-limited.
14. Every screen holds on a small and a large phone, at the largest text size, and in dark.

## Decided

Caleb's answers, with the date, and the defaults this plan takes. A build treats these as settled.

- Crew chat talk is kept 1 year (Dec 12).
- Anyone in the group can turn a headcount into an event, and whoever does hosts it (Dec 12).
- Polls: in every chat, 2 to 6 choices, one pick or many, votes can change, whoever asked closes it, and no new motion (Motion 42 is reused) (Dec 12, defaults he approved with the boards).
- Each piece ships with its light and dark boards together (Dec 12).
- Pieces 2 and 3 are planned and built together (Dec 13).
- **Default:** built like piece 1, straight through on one branch, `chat-2/crew`, with one pull request into `dev` and one part note per part. Caleb tests the whole piece, then asks for tweaks.
- **Default:** a crew chat has no 7-day clear tied to an event; only the year.
- **Default:** a headcount or a poll counts as a message in the chat's push and bell row ("Priya asked who's free" is the push's words). Closing one, and answering or voting, sends nothing.
- **Default:** the In people who blocked the person making the event, or whom that person blocked, aren't marked Going; they get the invite like everyone else.
- **Default:** a headcount stays open until it's made an event or closed; its day passing doesn't close it.
- **Default:** a poll's tie names every choice that tied. A poll closed with no votes reads "Closed. No votes."
- **Default:** in an event chat a poll is a grey-line row with the poll's id, so a 1.5 phone, which leaves out grey lines it doesn't know, simply doesn't show it. The crew chat's tables are new, so its cards have kinds of their own.
- **Default:** the error codes are the next free `RD` codes, from RD065 (piece 1 ended at RD064; PR 90 adds none).
- **Default:** a piece gets no `sprint-<n>` tag; it ships in the next release once Caleb has checked it on phones.

## Parts

All parts are built in order on the one branch `chat-2/crew` (Decided). Each still gets its own part note, `docs/sprints/chat-2-part-<x>.md`, so the close can be written from them.

| Part | What it builds | Branch | Starts after | Done when lines |
| --- | --- | --- | --- | --- |
| A | Schema: both migrations, access rules and tests, names, push words | `chat-2/crew` | the plan approved and the design copy made | 4 (server), 5, 7 (server), 10, 12 (server), 13 |
| B | `ChatRoom` through the chat feature, with no change on screen | `chat-2/crew` | nothing; it can go beside A | 7 (event chats) |
| C | The crew chat: the card, the screen, the bell row, push taps | `chat-2/crew` | A and B | 1, 2, 3, 4, 6 |
| D | The + menu, the headcount and Make it an event, Motions 42 and 43 | `chat-2/crew` | C | 8, 9 |
| E | Polls in every chat, and the hold menu on cards | `chat-2/crew` | D, as both use the + menu and the card | 11, 12 |
| Close | Checks on everything together, phone steps, the note and the hand-off | `chat-2/close` | the pull request merged into `dev` | 14, all on `dev` |

### Part A · Schema

- **Builds:** the server half of lines 1 to 19, and 21.
- **Owns:** two migrations in `supabase/migrations/` (the crew chat; then headcounts and polls) and their tests in `supabase/tests/`, `docs/names.json`, the spec's new rows (as Caleb's edit), and the send-push Edge Function's words and its version check.
- **Leaves alone:** `lib/`.
- **Gives the other parts:** the tables, the server functions and their error codes (listed in the part note), `group_messages`, `group_message_reactions`, `headcount_answers` and `chat_poll_votes` in Realtime, and `register_device` with the app version.
- **Done when:** lines 5, 10 and 13, and the server half of 4, 7 and 12.
- **Notes:** use `schema-architect`, then `/rls-audit`. Copy the event chat's functions, not its access rule: a crew chat's reader is an active member of the group (`is_group_member`), not `can_see_event`. `reports.message_id` has no foreign key, so a crew message's report fits; `resolve_report` learns to find it in either table. `headcount_to_event` calls `create_event`'s rules, so the event is checked the same way as one made from the form. Delete group (Sprint 17) cascades to every new table. Piece 1's `/rls-audit` found that Realtime sends a deleted reaction row to anyone listening, without the read policy: hear deletes of `group_message_reactions`, `headcount_answers` and `chat_poll_votes` only as "read again", and drop a mention of someone blocked either way.

### Part B · One chat screen for both rooms

- **Builds:** line 20, and 21 on the phone.
- **Owns:** every file in `lib/features/chat/` that takes an event id today (21 files), and the chat route in `lib/core/navigation/`.
- **Leaves alone:** how anything looks.
- **Gives the other parts:** `ChatRoom` (an event's or a group's), a `ChatRepository` whose methods take a room, and providers keyed by room.
- **Done when:** the event chat's tests and goldens pass unchanged, and line 7 for event chats.
- **Notes:** the biggest change in the piece, and it touches every chat file once. Do it as a pure refactor first, with no crew chat yet, so a failing test means the refactor and nothing else.

### Part C · The crew chat

- **Builds:** lines 1 to 9 on the phone.
- **Screens and boards:** `V2CrewChatCard`, `V2CrewChat`, `V2CrewChatEmpty`, `V2CrewChatBell` and their dark twins.
- **Owns:** new `lib/features/crew/crew_chat_card.dart` on `crew_list.dart`, the crew chat's route, the bell row in `lib/features/inbox/`, the push tap in `lib/core/pushes/`, and sending the app version with the device token.
- **Done when:** lines 1, 2, 3, 4 and 6.

### Part D · The headcount

- **Builds:** lines 10 to 15.
- **Screens and boards:** `V2ChatAddMenu` (the crew chat's), `V2HeadcountAsk`, `V2HeadcountCard`, `V2HeadcountHost`, `V2CreateFromHeadcount`, `V2HeadcountDone` and their dark twins; `MotionHeadcountFill`, `MotionHeadcountEvent`.
- **Owns:** new `lib/features/headcount/` (the card, the Ask sheet, its repository); the + button and its menu in `lib/features/chat/`; the New event form opening from a headcount, beside its Do it again (`lib/features/event_form/`).
- **Done when:** lines 8, 9 and 10.

### Part E · Polls

- **Builds:** lines 16 to 19.
- **Screens and boards:** `V2ChatAddMenu` (the event chat's), `V2PollAsk`, `V2PollCard` and their dark twins.
- **Owns:** new `lib/features/chat_poll/` (the card, the sheet, its repository); the Poll item in the + menu; the hold menu's Close, for polls and headcounts.
- **Done when:** lines 11 and 12.

### Close

Starts once the pull request is merged into `dev`. One thread, `/sprint chat-2 close`:

- the full checks on `dev` (on GitHub, as Caleb asked on Dec 13), the database tests and `/rls-audit`;
- a `reviewer` pass over the whole piece against this plan, in light and dark;
- the phone steps, `docs/sprints/chat-2-phone-steps.md`, including line 6 on two phones and line 7 on a phone still on 1.5;
- `/handoff`: the piece's note `docs/sprints/chat-2.md`, and `docs/HANDOFF.md` rewritten.
