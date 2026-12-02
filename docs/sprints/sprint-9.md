# Sprint 9 · Event chat

Dates: Dec 2. Status: finished in code, waiting on Caleb. He still has the steps on real phones to run. The chat push also waits for Firebase (Sprint 6, decision 6).

- **Branch:** `sprint-9/event-chat`, cut from `main` at cf047ba (Sprint 8 merged, PR 13). Pull request [CalebTB/Rounds#14](https://github.com/CalebTB/Rounds/pull/14).
- **Live:** the migration has been on live since Dec 2, pushed on Caleb's word after a dry run.

## What was built

The build ran in four stages, then merged:
1. **The schema,** first (875682d).
2. **A contract** set by the main agent (8993384 and 74dd50f): the models, the repository, the outbox, the online status, every string, the route and the fakes.
3. **Two builders in parallel worktrees.**
   - **A:** the chat screen, the message box, sending, the outbox, offline and live updates.
   - **B:** the message menu, Delete and Report, the Chat card, the past event's chat, and the bell row.
4. **Joining the halves** (88a4c62).

- **Event chat** (`lib/features/chat/`), the screen at `/home/chat/<id>` or `/events/chat/<id>`. Boards: `MvpChat`, `MvpChatEmpty`, `MvpChatMuted`, `MvpChatOffline`, `MvpChatFailed`, `MvpChatAfter` and `MvpChatReported`, with Motion 21 (`MotionChat`). It covers the tab bar, and the message box sits above the keyboard.
  - **The top bar:** back, the event's title over "Chat", and the mute bell. Muting shows the bell-off icon and the "Muted" pill.
  - **The notice:** "Chat clears 7 days after the event", read from `app_config`. Once the event is over it counts down on the sunny ground ("Chat clears in 5 days", then "Chat clears today"). A poll keeps the plain notice until it has a day.
  - **The thread** runs oldest first and opens on the newest.
    - Friends' messages sit on the left, with avatar, "{name} · {time}" and a bubble; yours sit on the right in plum, with the time under the last of a run.
    - Day marks read Today, Yesterday, a weekday or a date. A coral "New" line marks where unread starts.
    - Grey lines mark plan changes: the time or place moved, the event cancelled, a day picked.
    - A message you reported reads "You reported this message". A blocked person's messages never reach the blocker; the server hides them.
    - Someone who left reads "Someone who left".
  - **Sending, Motion 21.**
    - Send fills plum once something is typed, and your bubble rises out of the box as the thread slides up, with a light haptic.
    - A friend's message rises in the same way.
    - "Waiting to send" or "Not sent. Tap to retry." fades in underneath. Under Reduce Motion everything is the fast crossfade.
  - **Offline.** A message typed offline is saved on the phone and survives the app closing. It shows "Waiting to send", and the one-line banner reads "You're offline · Messages send later".
    - An app-wide sender in the tab shell sends waiting messages once the phone is back. Each one keeps its client id, so it never posts twice.
    - A failed send shows "Not sent. Tap to retry." in red, and the tap resends with the same id.
  - **Live:** Realtime on `event_messages` while the screen shows (`WhileShown`). Each change reads the thread again, and the view stays put while you read further up.
  - **Other states:** empty (with the group's name), a skeleton, couldn't load with Try again, and too long (Send off and the field error).
  - **A cancelled event:** the chat reads, with its one grey line, and has no message box (decision 1 below).
- **The message menu** (`MvpChatMenu`, `MvpChatMenuOwn`) is the phone's own small menu above the bubble, through `ContextMenuController`.
  - It offers Copy, then Report on a friend's message or Delete on your own.
  - Copy confirms with a toast. The tapped bubble takes the boards' tint: `fill` for a friend's, `lavender` for yours.
- **Delete** (`MvpChatDelete`) and **Report** (`MvpChatReport`) both ask first in a sheet, then make the call.
  - Delete removes the message for everyone.
  - Report hides it for the reporter and copies its text to `reports`. The sender isn't told.
- **The event page's Chat card** (`MvpEvent`) shows "Chat", the coral unread count and the last line ("Priya: anyone doing green beans?"), or "No messages yet". It opens the chat in the same tab.
  - It is on upcoming, cancelled and poll pages, and comes back fresh from the chat and on a pull down.
- **The past event page** (`MvpEventPast`): before the clear, "Chat clears in N days" and the Chat card. After it, "The chat was cleared on Oct 24, 7 days after the event."
- **The bell:**
  - **Its row** (`MvpInbox`), one per chat: "Priya and 2 others wrote in the Friendsgiving chat." Its tap and the push open the chat.
  - **The bell itself:** a chat push pops its dot but doesn't ring it (MotionNav: "Chat messages just get the dot").
- **Words put back:**
  - the cancel sheet: "The chat goes with it.";
  - Remove and Leave: "events and chats".

  The bring list (Sprint 12) and money (Sprint 10) still wait.

## What was left out, and why

- **The entry's "Not yet":** the switch for all chats in Settings (Sprint 11). `send-push` already honours `notification_prefs.chat_messages`.
- **Motion 21's avatar pop:** scaling it would scale the initial, and text never changes size. The avatar fades and rises with its row instead.
- **The board's 96-point empty picture:** the picture-size tokens are still an open question (Sprint 0). The shared empty state's mark is used.
- **The offline banner's 2-second wait and its "Back online" state** (Loading README): no chat board draws either.
- **A screen-reader label on the chat's skeleton:** no string for it was in the contract.
- **A "remove message" action on a report:** a reported message is deleted from the Supabase dashboard, as members are (Sprint 8, decision 15).

## Schema changes

**`20261202003445_create_event_chat.sql`** adds 208 new database tests in five files, for 2,348 in all across 56 files. It has been on live since Dec 2.

- **New tables,** each with row-level security, policies and tests:
  - `event_messages` (`id, event_id, user_id?, kind` text or system, `body, client_id, data, created_at`).
    - It is readable by active members of the event's group. The policy hides a sender from anyone who blocked them, so Realtime obeys it too.
    - Nobody writes to it directly.
    - It is unique on (`user_id`, `client_id`), and the body is capped by `enforce_max_length('body', 'chat_message_max_length')`.
    - It is in the Realtime publication.
    - **`data` (jsonb) is beyond the spec:** a grey line's snapshot. That is the change, the actor's id and name, the exact start and `time_zone`, and the place.
  - `event_chat_state` (`event_id, user_id, muted, last_read_at?`): a person reads only their own rows, and changes them only through functions.
- **`reports`:**
  - `message_id` now references `event_messages` and is set null when the message is deleted; the copy in `message_body` stays;
  - a new unique index, `reports_one_per_message`;
  - the reporter reads `message_id`, but still not `message_body`.
- **`app_config`:** `chat_message_max_length` 1000 (counted in code points) and `chat_keep_days` 7.
- **Functions the app calls:**
  - `send_message(event_id, client_id, body)` returns the row. A repeated `client_id` returns the first row and writes nothing. It is refused on a cancelled event (RD015), and allowed after the event and on a poll.
  - `delete_message(message_id)`: your own text only.
  - `report_message(message_id)` returns the report's id, and the same id the second time. It is refused for your own message or a grey line (RD029).
  - `set_chat_muted(event_id, muted)`.
  - `mark_chat_read(event_id)` returns the **previous** read time, for the New line.
  - `chat_summary(event_id)` runs as the caller. It returns the last message you can see and the unread count, leaving out your own messages, your own changes' grey lines and what you reported.
- **Server-side only:**
  - `chat_follows_event` (a trigger on `events`) writes the grey lines. A cancel deletes every message first, then writes its line.
  - `clear_old_chats(at)` runs on `pg_cron` every 15 minutes, owner only. It deletes an event's messages once `ends_at` plus 7 days has passed, or `cancelled_at` plus 7 days for a cancelled poll. An open poll is never cleared.
  - `claim_chat_pushes` is a trigger on `notifications`, so each message pushes once.
  - `notify_people` now merges `chat_message` rows into one per chat until it is read, and skips anyone who blocked the sender.
- **`send-push`:**
  - the `chat_message` kind, in a new `chat.ts`;
  - the push titled with the event and reading "{name}: {message}", cut to 200 characters with "…" (decision 7);
  - each message's text is read as it sends, so a deleted message is never pushed;
  - a muted chat gets no push.
- **New errors:** RD027 `message_not_found`, RD028 `not_your_message`, RD029 `not_reportable` and RD030 `client_id_taken`. The next free code is RD031.

## Decisions made along the way

**Before the build** (Caleb, Dec 2, approved as proposed):

1. **Cancel:** cancelling deletes every message and leaves one grey "cancelled" line. The chat reads, but posting is refused (RD015).
2. **The bell:** one row per chat, as `MvpInbox` draws it ("Priya and 2 others wrote in the Friendsgiving chat."), and a push for every message.
3. **Offline:** the new package `connectivity_plus` tells the phone it is offline. Waiting messages are saved on the phone with `shared_preferences`.
4. **Polls have chat.** The countdown starts once there is a day.
5. **Smaller defaults:**
   - the clear runs every 15 minutes, not nightly as the spec has it;
   - no push from someone you blocked;
   - messages are capped at 1,000 characters in `app_config`.

**While building, each for Caleb to keep or change:**

6. **`event_messages.data`**, beyond the spec, holds a grey line's snapshot: exact moments and the zone, never written-out times.
7. **A push carries the first 200 characters** of the message. FCM refuses a push over 4 KB, and `send-push` reads that refusal as a dead token and deletes the phone's token. A 1,000-character message of emoji could have cut a friend off.
8. **A muted chat still gets its bell row.** Only the push is silenced.
9. **The reporter can still read a reported message's row.** The phone draws "You reported this message" in its place.
10. **Deleting a message doesn't lower the bell row's count.**
11. **A chat push opens the chat on Home,** as every other event push opens on Home.
12. **The grey lines' words.** Only "Jordan moved the time to 5 PM" is drawn. A line keeps only the new start and can't tell whether the day changed, so it reads "moved the time to Sat, Nov 28 at 5 PM", as the bell words a changed event. Your own change reads "You". The rest have no board:
    - "moved it to {place}";
    - time and place together;
    - a place cleared;
    - "cancelled the event";
    - "picked {day}".
13. **Words no board draws:**
    - the countdown's "today" and "1 day" forms;
    - the too-long field error;
    - every problem toast;
    - "Message copied", after "Address copied";
    - the Chat card's "No messages yet";
    - "That message was already deleted."
14. **A waiting message records who typed it.** Only that person's messages are sent, so switching people on "Sign in as" never sends one person's message as another's.
15. **A cancelled chat has no message box and no notice.** No board draws it. A send refused as cancelled drops the message, shows a toast and turns the screen read-only.
16. **Runs:** messages from one person join when nothing sits between them and they are at most 5 minutes apart (`ChatTiming.runBreak`).
17. **The countdown** counts whole days on this phone to the last day the chat can still be read. The chat screen and the past event page share one count (`ChatClearing.daysLeftOf`), so they never disagree.
18. **The New line** sits above the first unread message, skipping your own messages and grey lines about your own changes, as the unread count does. It is set once when the chat opens. If the read can't be saved, there is no New line.
19. **Sending while online,** the bubble shows its time, not "Waiting to send", as Motion 21 does.
20. **Coming back online sends only waiting messages.** Failed ones wait for a tap.
21. **The thread scrolls in reverse.** New messages don't move you while you read further up, and sending takes you back to the newest.
22. **The message box** grows to 5 lines and never past a third of the screen, so the thread keeps room at the largest text.
23. **Back from a chat opened by a push** goes to the event page in its tab. When the top bar's title won't fit, the back button shows the chevron alone (TopBar README).
24. **The phone's own menu:** Delete isn't red, and its arrow is the phone's own.
    - Its words stop growing at iPhone's xxxLarge (`phoneMenuTextScaleMax`, the wheels' limit). At larger text it pages one choice at a time.
    - Tapping the same bubble again closes it; tapping another bubble moves it there.
25. **The past event page before the clear** shows "Chat clears in N days" with the Chat card under it. No board draws it. The cleared date is the event's day plus 7, as `MvpEventPast` counts it.
26. **The Chat card:**
    - it sits last on a poll's page, since no board places it there;
    - it stays on a cancelled event's page;
    - if it can't load, it keeps its heading and still opens the chat;
    - the unread count is the plain number, with no "99+".
27. **Fades run on Settle** where Motion 21 draws a plain ease, which has no token.
28. **The Delete and Report sheets have the house close button,** which their boards leave off. This is the third copy of the ask-first sheet, after the cancel sheet and the member sheet, and could become one shared sheet.

## Names added or changed

Every one is in `docs/names.json`.

- **Tables:** `event_messages`, `event_chat_state`.
- **Server functions:** `send_message`, `delete_message`, `report_message`, `set_chat_muted`, `mark_chat_read`, `chat_summary`, `chat_follows_event`, `claim_chat_pushes`, `clear_old_chats`.
- **Notification kind:** `chat_message`.
- **Route:** `/home/chat/<id>` and `/events/chat/<id>` (`AppRoutes.chatOn`), on the root navigator over the tab bar (`AppTab.coveringRoutes`).
- **New shared pieces:**
  - `OnlineStatus`, `ConnectivityPlusOnlineStatus`, `onlineStatusProvider` and `isOnlineProvider` (`lib/core/connectivity/`);
  - `ChatLimits` and `LimitsRepository.chatLimits()`;
  - `ChatRepository` and its Supabase versions, `ChatMessage`, `ChatLine`, `ChatSummary`, `ChatFailure`, `ChatOutbox` (on `shared_preferences`, key `chat_outbox`) and `chatSummaryProvider`;
  - `chatLineText` and `ChatClearing`;
  - `ChatMessageMenu` and `isShownOf`;
  - `PushKind.chatMessage` and `InboxItem.senderCount`;
  - `OfflineBanner.offline(oneLine:)`, the back button's optional name style, and `BellMotion.ring(swing:)`;
  - `AppIcons.clock`, `bellOff` and `send`, from the boards' SVGs.
- **Package** (approved Dec 2): `connectivity_plus`.

## Known bugs and rough edges

**Found on the real-phone run, Dec 2, and all eight fixed the same day** on `sprint-9/phone-fixes`, each with a test that fails on the old code, and each checked again on Caleb's iPhone:

1. **Yellow debug underlines on the in-app notification banner.** The text has no text style above it, most likely because the banner shows over the chat, which sits outside the tabs.
2. **The in-app banner shows inside the chat it's about.** A message for the chat you're reading should only appear in the thread.
3. **The event page's Chat card doesn't update live.** It reads only when the page opens, comes back from the chat, or is pulled down. A new message while the page shows should update its count and last line.
4. **No "New" line when opening a chat with an unread message.** The server returned the earlier read time, so the app had what it needed. Something on the phone, perhaps a second "mark read" before the line is placed, loses it.
5. **Going offline replaces the chat with "Couldn't load this chat",** whether it was opened online or offline, so offline sending can't happen at all.
   - The likely cause: losing the connection makes the screen read the thread again, and the failed read replaces what was showing.
   - The fix: keep the thread when a re-read fails, and keep a copy on the phone so an offline open still shows the messages and the box.
   - The server's side, a resend posting once, is proven.
6. **Drop "Chat clears in N days" from the past event page** (Caleb, Dec 2). Done. The chat's own notice already says it. This reverses decision 25.
7. **"See all" on Home's Coming up switches to Events with no motion.** Motion 9 has a tab switch crossfade the screen with the rows rising (`TabCrossfade`). See all must look like tapping Events in the tab bar.
8. **Birthdays within a month** (Caleb, Dec 2), a change to Sprint 8's plan:
   - the Events tab's Upcoming shows birthdays in the next 30 days, by date, with the sunny birthday tile and no RSVP;
   - Home's Coming up shows its birthday row only when a birthday is within 30 days. It showed "in 103 days" before;
   - Crew's Birthdays still shows the next three, however far.

- **A chat push reached a real iPhone on Dec 2,** the app's first real push. Jordan posted in Miners' Game night on live, and the push landed on Caleb's locked iPhone, signed in as Sam:
  - `send-push` claimed the row 0.2 seconds after the post and answered 200;
  - the push read "Game night" and "Jordan: I can bring the cards. Who is in?".

  A second push, tapped on the lock screen, opened the app on Game night's chat. A muted chat sent nothing while still updating the bell (step 5 passes on iPhone). Not yet tried: Android, which needs `FIREBASE_APP_ID_ANDROID`.
- **`send-push`'s tests have never run under Deno,** and Sprint 9's changes to them weren't run at all. Deno isn't installed here.
- **Realtime's join signal comes slightly before inserts are delivered.** A message sent in that first moment is caught on the next signal. The first channel after a reset needed about 4 seconds locally. Phone step 1 checks the real feel.
- **The fake chat repository keeps no per-person reports or blocks,** and never deletes on a cancel or the clear. Those are proved by the database and local-stack tests, not the phone tests.
- **Not tested:** two sends to one chat at once, and a send racing a cancel. The locks were reasoned through, not stress-tested.
- **The local data:** Sprint 9's local-stack test leaves two chat events, one cancelled. Reset before running it again.
- **Still broken from before:** `cold_start_local_stack_test.dart` fails, as on `main` (Sprint 8's note).
- **The access audit's warning:** the seven test people on live share a weak, guessable password. Change it before friends use the live build.

**How each was fixed:**

| # | Cause found in the code | Fix |
| --- | --- | --- |
| 1 | The banner's host sits above every screen with only Flutter's debug text style, so it happened over the tabs too | `AppPushBanner` brings its own `Material` |
| 2 | Nothing told the banner which chat was on screen | `chatOnScreen` (`lib/core/pushes/chat_on_screen.dart`), set inside `WhileShown`; `AppPushes` skips that chat's pushes |
| 3 | The card read only on open, return and pull down | `liveChatCardProvider`, listening to the chat while the page shows |
| 4 | Realtime's join signal re-read the thread and called `mark_chat_read` a second time, whose answer (this visit's own time) replaced the first | One opening mark per visit, which every read waits on |
| 5 | Opening offline had nothing to show; a remade thread state was lost | A failed read never removes a thread on screen. Each chat's last 200 messages are kept on the phone (`ChatThreadCopies`, key `chat_copy:<person>:<event>`), replaced on every online read |
| 6 | Decision 25 | Before the clear, the past page shows only the Chat card |
| 7 | See all used `go`, which could land on an event page left open on Events | `TabSwitch`, the tab bar's own path |
| 8 | Caleb's change | `birthdaysSoon()` with `birthdaySoonDays = 30`: on Events' Upcoming (reusing Home's birthday row) and on Home. Crew keeps the next three |

**Decisions in the fixes, for Caleb:**
- **The phone keeps a copy of each chat** (last 200 messages, per person), so a chat opened offline shows. Sprint 11's sign out should clear the copies and the outbox.
- **No New line from a copy:** offline, a chat can't be marked read.
- **Motion 9's rising rows on a tab switch aren't built**, for any tab switch. The TabBar README says "Nothing slides" where Motion 9 draws rows rising. Which should win?
- **Events now imports Home's birthday row;** it could move to a shared place later.

## Done-when checks

| Line | Checked by | Result |
| --- | --- | --- |
| A message sent on one phone shows on another within a couple of seconds, with no pull down. | `test/features/chat/chat_done_when_test.dart` line 1; `chat_live_test.dart` (two phones through `FriendPhones`); `test/local_stack/event_chat_local_stack_test.dart` line 1 (Jordan's stream fires under 2 seconds after Sam's send) | Passes. **On live, Dec 2 (Caleb's iPhone as Sam, Jordan played from the server): passes** (step 1). Jordan's messages showed at once with no pull down, and Sam's reached Jordan. Bug 4 below: no New line |
| A message typed offline goes out once when the phone is back online, never twice. | `chat_done_when_test.dart` line 2 (offline, the app closed and reopened twice, flickering back online: one message); `chat_send_test.dart`, `chat_outbox_controller_test.dart`; local-stack line 2 (the same id three times posts once); `event_chat_flow_test.sql` | Passes. **On a real iPhone, Dec 2: failed, then passed after fix 5** (step 2). Airplane mode inside the open chat kept the thread and the box. "Save me a seat" showed "Waiting to send", survived leaving and coming back, and reached the server exactly once on reconnecting. Step 2.3, a full close while offline, can't reach the chat: Home and the event page aren't kept on the phone, only the chat. The waiting message is still saved and goes once |
| A reported message is hidden for the reporter only, and a blocked person's messages for the blocker only. | `chat_done_when_test.dart` line 3; `chat_menu_test.dart`; local-stack line 3 (only Sam's reported ids list it; Taylor's block hides Jordan from her only); `event_chat_flow_test.sql`, `chat_pushes_test.sql` | Passes. **On live, Dec 2: passes** (step 4). The report hid the message for Caleb only, kept its words, and Jordan saw no sign. Deletes from either side reached the other live. A block hid Jordan's messages and pushes from Caleb only, and Jordan read no block. Unblocking brought them back |
| Seven days after the event ends the messages are gone from the server. Cancelling removes them at once. | `chat_lines_and_clear_test.sql` (a second before 7 days, kept; at 7 days, cleared; cancel deletes at once); local-stack line 4 (after Sam cancels, Jordan and Taylor read only the grey line, and a send is refused); `chat_done_when_test.dart` line 4 (the countdown and the cancelled chat) | Passes. **On live, Dec 2: passes** (step 3). A cancel left only the grey line, Caleb's, and a send was refused with RD015. With Clear Test moved 3 days back, the notice read "Chat clears in 5 days". `clear_old_chats` a second before 7 days cleared 0, and at 7 days it cleared the chat, leaving the other events' chats alone |
| A muted chat sends no push. | `chat_pushes_test.sql` (Casey muted: a bell row, no push); local-stack line 5 (the mute is saved for its person only); `chat_done_when_test.dart` line 5 | Passes in the database. **On a real iPhone, Dec 2: passes** (step 5). Muted, Jordan's message wrote the bell row with nothing to send: no push arrived, and Home's bell dot and the Chat card showed it. Unmuted, pushes arrived, and a tap opened the chat. Android: not run |
| Someone outside the group can't read or post. | `event_chat_access_test.sql` (Riley, Taylor, Morgan after leaving, signed out); local-stack line 6 (Alex reads nothing, is refused everything and hears nothing live); `chat_done_when_test.dart` line 6 | Passes. **On live, Dec 2: passes** (step 6). Removed, Jordan read 0 events and 0 messages, a post was refused, and his messages read "Someone who left". Back with a new code, he read the whole history under his name. Riley, in no group, saw nothing |

Also on the simulator (iPhone 17, Dec 2, against the local stack, signed in as Sam). Two messages were sent as Jordan through `send_message` in the database. Seen:
- the bell's dot on Home;
- Game night's Chat card with "1" and "Jordan: Who is bringing the board games?";
- the chat as `MvpChat` draws it;
- Sam's message going out;
- Jordan's second message arriving live with no pull down;
- the phone's own Copy and Report menu over a friend's message, with the bubble tinted.

### Steps on real phones

`docs/sprints/sprint-9-phone-steps.md` has a before-you-start list and six steps. The migration they need is on live.

## Checks, Dec 2

- `supabase test db` on a fresh reset: 2,348 passed, 208 new. `db lint` and the security advisors are clean.
- `/rls-audit` passes.
- `flutter test`, without the per-time-zone tests: 3,914 passed, 19 skipped. The skips are the 11 local-stack files plus Sprint 8's 8.
- Sprint 9's local-stack test passed 6 of 6 on a fresh reset.
- `flutter analyze` and `scripts/check_all.py` are clean.
- `/design-check` on the chat screen found no must-fix.
- `/design-check` on the menu, the sheets, the Chat card, the past event's chat and the bell found one must-fix: a chat push rang the bell. It is fixed and checked again. Also fixed:
  - the past page's gap while loading;
  - the Report button's string description;
  - a ring already under way now finishes.
- **Live:** the migration pushed after a dry run. Both tables have row-level security, `event_messages` is in Realtime, `clear_old_chats` runs every 15 minutes, and the functions and both `app_config` values are there. The security advisor shows only the known kinds: signed-in people can run the app's definer functions, now including the five chat calls, and leaked-password protection is off.
- **Not run:** real phones, a real push, `send-push` under Deno.

## Where the next sprint picks up

Sprint 10 · Money:

1. **The schema:** `expenses` and `expense_shares`, with their access rules and tests.
   - Splits are in integer cents, with the leftover cent on the payer.
   - Mark paid and Undo, and Nudge on `nudges` with the `balance` kind, are server functions.
   - An event with unpaid shares can't be deleted.
   - Put the money sentences back in Remove and Leave (`MvpManageRemove`, `MvpManageLeave`).
2. **The Money tab joins the tab bar,** with Add expense (Motion 16), Expense, Owed to you with Nudge, Settle up (Motion 6) and Pay links.
   - Venmo and Cash App open through `LinkOpener`; Zelle copies.
   - Pay and Nudge are off offline, through Sprint 9's `isOnlineProvider`.
3. **The other screens gain their money parts:**
   - Home's Balances;
   - a member's pay links and the balance between you;
   - the event page's Costs card, kept on a past event.
