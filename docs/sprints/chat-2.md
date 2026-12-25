# Chat piece 2 · Crew chat, headcount and polls

Dates: Dec 13 to 14, 2026. Status: built and merged into `dev`; waiting on Caleb's phone steps. Caleb marks it done.

Plan: `docs/sprints/chat-2-plan.md`, approved by Caleb on Dec 13, 2026. It covers the deep dive's pieces 2 (crew chat) and 3 (headcount) together, with chat polls, so the next piece is `chat-4`. Built straight through on one branch, as the plan decided: `chat-2/crew`, [PR 93](https://github.com/CalebTB/Rounds/pull/93), merged into `dev` on Dec 14. Part notes:

- Part A · Schema: `docs/sprints/chat-2-part-a.md`
- Part B · One chat screen for both rooms: `docs/sprints/chat-2-part-b.md`
- Part C · The crew chat: `docs/sprints/chat-2-part-c.md`
- Part D · The headcount: `docs/sprints/chat-2-part-d.md`
- Part E · Polls: `docs/sprints/chat-2-part-e.md`
- Close: this note, the phone steps `docs/sprints/chat-2-phone-steps.md`, and the hand-off, on `chat-2/close`.

## What was built

From the boards copied into `design/` on Dec 13 (commit d524d76, Caleb's yes with the plan), each light and dark:

- **One crew chat per group** (`V2CrewChat`, `V2CrewChatEmpty`): the event chat's screen and code, opened over the tab bar, "Crew chat" over the group's name, the bell switch and "Messages clear after a year". Everything piece 1 gave the event chat works in it. Talk is cleared after 365 days by a nightly job. Parts A, B and C.
- **The card on the Crew tab** (`V2CrewChatCard`): the last message, who sent it, the time, the unread count, the crossed bell when muted, "Say hi to The Usuals" when empty. Part C.
- **The bell row and pushes** (`V2CrewChatBell`): a new kind `crew_message`, one push per run, one merged row, muting by the chat or the group; tapping opens the crew chat, switching group first. Parts A and C.
- **Pushes only to phones that can open them:** a phone sends its app version with its token, and crew, headcount and poll pushes go only to 1.6.0 and later (`crew_pushes_min_app_version`). Parts A and C.
- **The + button** (`V2ChatAddMenu`): Poll and Ask who's free in the crew chat, Poll alone in an event chat. Parts D and E.
- **The headcount** (`V2HeadcountAsk`, `V2HeadcountCard`, `V2HeadcountHost`, Motion 42): In, Maybe and Out with faces, live. Part D.
- **Make it an event** (`V2CreateFromHeadcount`, `V2HeadcountDone`, Motion 43): the New event form filled in; the In people marked Going; the headcount folds away for a grey line and the event's card, which opens the event in the Crew tab. Part D.
- **Polls in every chat** (`V2PollAsk`, `V2PollCard`): 2 to 6 choices, one pick or many, live, closed by whoever asked with the result. In an event chat a poll is a grey line, so a 1.5 phone leaves it out. Parts A and E.
- **The hold menu on a card:** reactions, Reply, Close for the asker while open, Delete for the asker, Report for everyone else. Parts D and E.
- **`ChatRoom`**: every chat file takes an event's room or a group's, so the crew chat is the event chat's code. Part B.

## What was left out, and why

Everything on the plan's "Not yet" line: a crew chat for a circle, a headcount in an event chat, polls for web guests, pieces 4 to 6, a typing sign, read receipts, photos and editing. Also, by Caleb's word (Dec 13): no grey line when a headcount or poll is closed; the card's own "Closed" says it. The event chat's state of `V2ChatAddMenu` has no golden of its own (E11).

## Schema changes

- `20261213230057_crew_chat.sql`: tables `group_messages`, `group_message_reactions`, `group_chat_state`; the crew chat's nine functions; `push_message_texts`; `device_tokens.app_version` and a four-argument `register_device`; kind `crew_message`; `crew_chat_keep_days` and `crew_pushes_min_app_version`; `reports.message_id` loses its foreign key for a trigger (A1).
- `20261213230058_headcounts_and_chat_polls.sql`: tables `headcounts`, `headcount_answers`, `chat_polls`, `chat_poll_choices`, `chat_poll_votes`; `ask_headcount`, `answer_headcount`, `close_headcount`, `headcount_to_event`, `start_chat_poll`, `vote_in_chat_poll`, `close_chat_poll`; rate kind `answers`; `poll_choices_max_count` (6), `poll_choice_max_length` (40).
- `20261213233320_chat_2_audit_fixes.sql`: the `/rls-audit` fixes A17 to A21 (a circle's event writes no line in the crew chat; grey lines hide a blocked actor; and three more).
- Errors RD065 already_an_event, RD066 card_not_found, RD067 card_closed, RD068 not_asker, RD069 bad_choices, RD070 nobody_in. The next free code is **RD071**.

All reached staging (`staging-dev`) with the merge into `dev`. The send-push Edge Function's words and version check go with it.

## Decisions made along the way

By Caleb:

- **Whoever makes an event from a headcount hosts it** (Dec 13: "anyone can host… don't lock it into any one person"). The plan's Done when 9 says "its asker as host"; that was a slip in the plan, against its own Builds 13 and Decided. Built and tested as whoever makes it.
- **No grey line when a headcount or poll is closed** (Dec 13).
- **From his simulator test (Dec 14):** the crew chat's top bar centred like the event chat's; the crew chat's event card opens the event in the Crew tab (it had opened over the chat, with unstyled words and a crash on See all); and on the Crew tab every circle tile is the same short height as New circle, its name over "3 people", with the faces only on the circle's own page.

Defaults, from the part notes, with their numbers:

- **A1 to A21** (schema and audit fixes): the report key, the one-open-report index bug, own ids on reaction, answer and vote rows, one "card not found" error, limits, rate kinds, blocked mentions dropped silently, `headcount_to_event`'s rules, the poll line's `actor_id`, what takes reactions, push words, muting, the summary, the clear's timing, and the audit fixes.
- **B1 to B6:** a sealed `ChatRoom`; storage keys that keep 1.5's copies; rows naming their room; every repository call takes a room.
- **C1 to C11:** each room's names in one record; deletes heard as "read again"; the crew copy's clearing; reaction and mention pushes open their chat; the route under each tab; the Muted pill's place; no card for a group of just you; the unread count's motion; the drift's timing.
- **D1 to D13:** Make it an event under every open card, dimmed until someone is In; the headcount folds away (the motion board over `V2HeadcountDone`); the event card is the Events tab's; the second-press toasts; no guest list; counts; no double-tap Like on cards; the standard sheet with its X.
- **E1 to E15:** the poll line as a poll card; bars as a share of votes; "N of M voted"; an unreadable poll shows nothing; the sheet on `bg`; Send poll's rules and errors; no golden for the event chat's menu state; four faces per choice.

## Names added or changed

In `docs/names.json`: the eight tables, the server functions listed above with `reports_forget_messages` and `chat_polls_take_line`, and the kind `crew_message`. New Dart names start with `ChatRoom`, `crew_chat`, `headcount` and `chat_poll`; the date poll (`lib/features/poll/`, `date_poll_*`) is untouched. The tile grid's `matchHeights`, added and taken out during the test, is gone.

## Look changes

Remade on purpose. The shipped ones need their Mac shots taken again with `/board-shots` once this ships:

- **Shipped (v1.5.0):** the Crew tab with the crew chat card, `MvpCrew`, `V2TabCrew`, `V2CircleCrew` (also the short circle tiles); the event chat with its +, `MvpChat`, `MvpChatMenu`, `MvpChatMenuOwn`, `MvpChatReported`, `MvpChatMuted`, `MvpChatOffline`, `MvpChatFailed`, `MvpChatAfter`, `MvpChatEmpty`; each with its dark twin.
- **Not shipped:** piece 1's `V2Chat…` boards, for the +.

## Known bugs and rough edges

- On a 1.5 phone in an event chat with a poll, a reaction or reply to the poll line points at a row the phone left out. Not yet checked on a phone (phone step 10).
- The event's card in the crew chat doesn't hear a cancel live; it shows at the next read.
- A poll the reader can't read still counts toward the server's unread count (E4).
- Board shots use the seven test people, so their counts are out of seven, not the boards' nine or twelve, and the sheets' goldens have no keyboard.
- Carried from piece 1, still open: Realtime sends a deleted `message_reactions` row (the event chat's) to anyone listening, as ids only; the reaction art's widths are numbers in the painter.
- `/rls-audit` (Part A, Dec 13): one must-fix, fixed in `20261213233320_chat_2_audit_fixes.sql`. `reviewer` pass over the whole piece (Dec 13): one must-fix, fixed (the two sheets sit on `bg`). Changes after both, from the simulator test, were the top bar, the event card's route and the circle tiles, with no schema change.

## Done-when checks

"Simulators" means Caleb's test on the iPhone 17 and 17e simulators against the local stack on Dec 14 ("this looks good!"). Real phones on staging are still to run.

1. The crew chat card: **passed** in tests and goldens; simulators.
2. Opening and sending, live: **passed** in tests; simulators, two people.
3. Reactions, replies, mentions, delete, report, the pill: **passed** in tests; simulators.
4. Who reads it, blocks: server **passed** (`crew_chat_test.sql`, `headcounts_and_polls_test.sql`); phone side in tests. Leaving on a phone **not run**.
5. The year's clear: **passed** (`crew_chat_test.sql`).
6. One push per run, mute, the bell row: server and phone tests **passed**. Pushes **not run** on phones: the simulators had no 1.6 push build.
7. A 1.5 phone: server **passed** (`versions_test.ts`, `send_pending_test.ts`); event chats read old copies (`chat_room_test.dart`). A 1.5 phone **not run**.
8. Ask who's free, answering live: **passed** in tests; simulators.
9. Make it an event: **passed** in tests (`make_headcount_event_test.dart`), with whoever makes it as host (see Decisions); simulators.
10. A second press makes no second event: **passed** in tests (server and phone). Not run on two phones.
11. Polls in any chat: **passed** in tests; simulators.
12. Only the asker closes: **passed** in tests (server and phone).
13. Access rules and rate limits: **passed** (`supabase test db` on CI); `/rls-audit` must-fix fixed.
14. Small and large phone, largest text, dark: **passed** in the goldens and size tests. Not run on a phone.

CI on PR 93's last commit (827ec89): every job passed. CI on `dev` after the merge (c0b2b53) is linked from the close's pull request.

## Where the next piece picks up

1. Caleb runs `docs/sprints/chat-2-phone-steps.md` on real phones against staging, including pushes (9) and a phone still on 1.5 (10).
2. Next by Caleb's order (Dec 14): Money in the event, `money-1` (plan approved), then Chat piece 4 and Nudges (`nudges-1`) side by side.
3. A release (1.6.0) can carry pieces 1 and 2 once Caleb has checked them on phones; it also turns on crew pushes, which wait for 1.6.0.
