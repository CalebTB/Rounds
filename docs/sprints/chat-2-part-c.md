# Chat piece 2 · Part C · The crew chat

Built Dec 14, 2026 on `chat-2/crew`, from `docs/sprints/chat-2-plan.md`, Part C. The whole piece goes on one branch and one pull request into `dev` (Decided), so this part has no pull request of its own.

The close folds this note into `docs/sprints/chat-2.md`.

## What was built

Builds lines 1 to 9 on the phone, but for the headcount Ask who's free opens (Part D).

- **The crew chat's data** (Builds 1, 3, 6, 20). `SupabaseChatRepository` serves a group's room as it serves an event's: `send_group_message`, `delete_group_message`, `report_group_message`, `react_to_group_message`, `take_back_group_reaction`, `set_group_chat_muted`, `mark_group_chat_read`, `group_chat_summary`, reads of `group_messages` and `group_message_reactions`, and Realtime filtered by `group_id`. Each room's names sit in one private `_ChatNames` record, so no call site picks a table. A Realtime delete carries only ids, so it is heard as "read again" and never counted (C2).
- **Chat people for a crew chat** (Builds 3). `@` offers the group's active members but you, without the "Going" answer line an event chat shows (`ChatPerson.inEvent`).
- **The phone's copy** (Builds 5). A crew chat's saved copy clears `crew_chat_keep_days` (365, read from `app_config`) after its newest message, so start-up's `dropCleared` keeps it (C3).
- **The crew chat** (Builds 3), `V2CrewChat`: the same chat screen, its top bar "Crew chat" over the group's name, the bell switch and "Messages clear after a year". Everything from piece 1 works: send and arrive, the New line, reactions, replies, `@`, delete, report, the "3 new" pill, offline and the outbox. Back goes to the Crew tab when nothing is under it. Route `/<tab>/crew-chat/<groupId>` on the root navigator, over the tab bar.
- **Nothing yet** (Builds 4), `V2CrewChatEmpty`: the drifting faces (Motion 13, tile 4; still under Reduce Motion), "Say hi to The Usuals" and who can read it. Ask who's free is a named hook Part D fills, hidden until then (see For the other parts).
- **The card on the Crew tab** (Builds 2), `V2CrewChatCard`: `lib/features/crew/crew_chat_card.dart` on `crew_list.dart`, under the group's name and Invite, above Birthdays. "Crew chat", the time, the last message with who sent it, the unread count (Motion 13, tile 6: the count pops in, its number crossfades), the crossed bell when muted, and "Say hi to The Usuals" when empty. The last line crossfades when it changes. Tapping opens the crew chat (Motion 10). Live while shown, and refreshed with the Crew tab's pull. Its skeleton holds the card's place while the tab loads.
- **The bell row** (Builds 8), `V2CrewChatBell`: "Jordan and 2 others wrote in the crew chat." with the group's name and the time. Tapping it switches to that group if needed and opens its crew chat over Home. A kind this build doesn't know is still left out.
- **The push tap** (Builds 7, 8). A `crew_message` push, and a `chat_reaction` or `chat_mention` push on a crew message, opens that group's crew chat, switching group first. The banner keeps quiet only while that group's crew chat is on screen (`ChatOnScreen.showsCrew`).
- **App version with the device token** (Builds 9). `register_device` gets its fourth argument, `device_app_version`, from the installed-version interface in `lib/core/launch/`. If the version can't be read, the token is still registered, with no version.
- **Board shots and goldens** for `V2CrewChatCard`, `V2CrewChat`, `V2CrewChatEmpty` and `V2CrewChatBell`, light and dark: `test/board_shots/chat_2_crew_shots.dart`, rows in `docs/built-boards.json` with `"sprint": "chat-2"`.

## What was left out, and why

- **Ask who's free and the + button.** Part D builds the headcount, so the button stays hidden. The board's own default state, "Before headcount", draws it hidden too.
- **The headcount and poll cards.** Parts D and E.
- **The crew chat inside a circle or a one-off.** Neither has one (Builds 1).

## Schema changes

None. Part A's functions and tables were enough.

## Decisions made along the way

All default, waiting on Caleb.

- **C1.** Each room's table, column and function names live in one private record in `supabase_chat_repository.dart`. The repository stays the only code that knows them.
- **C2.** A deleted reaction in the crew chat is heard on the messages' channel and read again, as a deleted message is. Realtime sends only ids for a delete, so the phone never counts a person from it.
- **C3.** A crew chat's saved copy clears a year after its newest message, or a year from now when it has none. The server clears each message a year after it was sent, so the copy never outlives its newest message.
- **C4.** A `chat_reaction` or `chat_mention` push opens its chat: the crew chat when it names only a group, and the event's chat when it names an event. Piece 1 left both opening nothing. In the app, a reaction push may still briefly show the bell's dot, as before.
- **C5.** The crew chat's route sits under each tab, `/<tab>/crew-chat/<groupId>`. The card opens it under Crew; the bell row and pushes open it under Home, as the event chat's do. Its back button always reads "Crew".
- **C6.** The Muted pill shows in the notice row, as on the event chat's `MvpChatMuted`. `V2CrewChat`'s "Muted" state draws it in the header.
- **C7.** A group of just you shows no card, as it shows no birthdays. There is nobody to say hi to.
- **C8.** The bell's labels reuse the event chat's `chatMute` and `chatUnmute`.
- **C9.** The unread count pops in by scaling its coral ground only. The number crossfades rather than rolling, as text never changes size in a motion.
- **C10.** The empty state's faces use `AppAvatar`'s medium style, as every other face in the app does. The drift runs `durationLoader × 3` (2.7 s) on `easeGlide`, the nearest the tokens give to the motion board's 2.6 s.
- **C11.** The card's "Say hi to The Usuals" and its grey lines wrap at large text rather than cut off. While the Crew tab loads, the skeleton holds "Say hi to <group>" with the name from the group list, so the card lands without a jump.

## Names added or changed

None in `docs/names.json`: no new table or server function. New strings in `lib/l10n/app_en.arb`: `inboxCrewMessage`, `crewChatTitle`, `crewChatNotice`, `crewChatSayHi`, `crewChatEmptyMessage`, `crewChatAskWhosFree`, `crewChatCardSender`. New icon `chat` (`assets/icons/chat.svg`, the board's bubble). New route segment `crew-chat`.

## For the other parts

- **Part D: Ask who's free.** `ChatBody.askWhosFree` in `lib/features/chat/chat_body.dart` is the hook: a getter returning null for now. Return the callback that opens the Ask who's free sheet and the button appears under an empty crew chat (`CrewChatEmpty.onAskWhosFree`, `crewChatAskWhosFree` "Ask who’s free", a medium secondary `AppButton`). The + button beside the message box is not built.
- **Part D and E: the room.** `ChatBody` knows its room's group as `_room.groupId ?? currentGroupId`. The crew chat's `ChatPerson`s carry `inEvent: false`.
- **Files touched outside what this part owns:** the chat feature (`chat_body.dart`, `chat_top_bar.dart`, `chat_people.dart`, `chat_mention_list.dart`, `chat_thread_controller.dart`, `chat_providers.dart`, `supabase_chat_repository.dart`, `supabase_chat_changes.dart`, and new `crew_chat_empty.dart` and `crew_chat_faces.dart`); `lib/core/config/limits_repository.dart` and `supabase_limits_repository.dart` (`crewChatKeepDays`); `lib/core/theme/crew_chat_amounts.dart` (new, exported from `theme.dart`); `app_icons.dart`; `app_routes.dart` and `app_tabs.dart`; `crew_screen.dart` and `crew_skeleton.dart`; the test fakes `fake_limits_repository.dart` and `fake_pushes.dart`; and `test/board_shots/sprint_06_inbox_shots.dart`, whose `_inbox` is now `openBoardInbox` with a `crewChat` switch (its own goldens unchanged).
- **Look changes for the close.** The Crew tab's shipped goldens changed because the card now sits on the tab. Each was remade on purpose and checked by eye:
  - `MvpCrew` / `DarkCrew`
  - `V2TabCrew` / `DarkV2TabCrew`
  - `V2CircleCrew` / `DarkV2CircleCrew`

  All three boards shipped in v1.5.0, so their Mac shots need taking again once this ships (`/board-shots`).

## Known bugs and rough edges

- The board shots use the seven test people, so `V2CrewChat`'s Tess and Priya are Riley and Morgan, and the reader is Casey. The bell shot's times follow the existing `V2Inbox` shot's clock: 7:41 AM, where the board has 12:41 PM.
- The board draws the bell row first in New. The app sorts rows by time, so it sits just above the Friendsgiving chat row, a minute newer.

## Done-when checks

1. **Passed** in widget tests and goldens. `crew_chat_card_test.dart` covers the last message, the sender, the time, the count, the crossed bell, "Say hi" and a group of just you. The goldens cover `V2CrewChatCard` light and dark. A real phone still needs a check.
2. **Passed** in widget tests, as far as fakes go. Tapping the card opens the crew chat; a message sent there changes the card's last line when you come back; a friend's message heard live changes it while it's shown (`crew_chat_card_test.dart`, `crew_chat_screen_test.dart`). Arriving on a friend's phone within a few seconds is a phone step.
3. **Passed** in widget tests. `crew_chat_screen_test.dart`, "everything an event chat does", covers reactions from the hold menu, swipe to reply, `@` with the group's people, delete and report, and the New pill with live arrivals. `supabase_crew_chat_test.dart` checks every call goes to the group functions with `group_id`.
4. **Server half passed in Part A.** On the phone, `supabase_crew_chat_test.dart` checks every read is filtered by `group_id`, and that the server refusing someone who left, or anyone outside the group, comes back as a refusal (`ChatFailure`), not a thread. Leaving and blocking on real phones are phone steps.
6. **Passed** in widget tests, as far as the phone goes. `inbox_crew_chat_test.dart` covers the row's sentence, group and time, and its tap opening the crew chat, switching group first. `crew_chat_pushes_test.dart` and `crew_push_target_test.dart` cover the push tap, the switch, a reaction or mention push, and the banner staying quiet only for the chat on screen. One push per run of messages, and muting, are server behaviour (Part A) and a phone step.

## Phone steps

1. Sign in as Sam on one phone and Jordan on another, both in The Usuals. On Sam's Crew tab, the Crew chat card sits under The Usuals' card and reads "Say hi to The Usuals".
2. Tap the card. The crew chat opens over the tab bar, "Crew chat" over "The Usuals", with the faces drifting. Turn on Reduce Motion: the faces keep still.
3. As Sam, send "Saturday works for me." On Jordan's phone, within a few seconds, the Crew tab's card shows "Sam: Saturday works for me.", the time and a 1. A push arrives on Jordan's phone (lock it first).
4. As Sam, send two more. Jordan gets no second push, and the bell shows one row: "Sam wrote in the crew chat." Tap it: the crew chat opens.
5. On Jordan's phone, react to Sam's message, swipe to reply, `@`-mention Sam, delete your own message and report one of Sam's. Each works as in an event chat.
6. On Jordan's phone, tap the bell in the crew chat to mute it. The card shows the crossed bell. Send from Sam: Jordan gets no push, but the bell's row is still there.
7. Put Jordan in a second group and select it. Send from Sam in The Usuals' crew chat, and tap the push on Jordan's phone: the app switches to The Usuals and opens its crew chat.
8. With Jordan's crew chat open, send from Sam: no banner on Jordan's phone. With an event chat open instead: the banner shows.
9. Have Jordan leave The Usuals. Jordan's Crew tab and bell no longer reach its crew chat.
10. As Jordan, block Sam. Sam's crew chat messages and reactions no longer show or count on Jordan's phone, in the chat or on the card.

## Checks

- `python3 scripts/check_all.py`: clean (names, refs, 1698 Dart files, release guards, push words, 151 built boards).
- `flutter analyze`: no issues.
- `flutter test test/features/chat test/features/crew test/features/inbox test/core/pushes test/core/config test/core/navigation`: 921 passed, 4 skipped.
- `flutter test test/board_shots/board_shots_test.dart` (with `test/features/inbox` and the card's tests): 496 passed. 8 new goldens; 6 remade on purpose (Look changes above).
- Database tests: not run; this part changes no server code.
