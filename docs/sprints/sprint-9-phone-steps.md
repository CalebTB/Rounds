### Steps on real phones

Sprint 9 adds one migration, `20261202003445_create_event_chat.sql`. It has been on live since Dec 2. Steps 1 to 6 need two real phones, Sam's and a second, as each friend. Steps 3 (the clear) and 5 (the push) need more, as each says.

**Before you start**

1. The migration is on live (Dec 2). To check it in the dashboard's SQL editor: `select count(*) from public.event_messages;` answers 0, and `select jobname from cron.job where jobname = 'clear_old_chats';` answers one row. The same migration puts `event_messages` into Realtime; without it, steps 1 and 2 show nothing until a pull down.
2. Install the build of the `sprint-9/event-chat` branch on both phones, pointed at live, in **profile** mode: `flutter run --profile --dart-define-from-file=.env.live.json` with the phone plugged in. A release build hides "Sign in as" (it is behind `kReleaseMode`), so the test people can't sign in on it. (Or the simulator build with `.env.json` for a local-stack try, which needs `supabase db reset` first).
3. The test people are Sam, Jordan, Alex, Riley, Casey, Morgan and Taylor; Sam owns The Usuals, and Riley is in no group with them unless you put her there. Sign phone 1 in as Sam and phone 2 as Jordan. Sam makes an event, "Game night", for tomorrow evening; both open it and tap its Chat card. Expect "No messages yet" and the box above the keyboard, with no tab bar.
4. Steps marked **waiting on Firebase** need the Firebase project, the Apple key, `send-push` redeployed (it learned chat pushes this sprint) and the `send-push` secrets (Sprint 6's Part B). They can't pass until then.

**1. A message sent on one phone shows on another within a couple of seconds, with no pull down.**
1. Phones 1 and 2 are both open on Game night's chat. Leave phone 2 alone, screen on.
2. On phone 1 (Sam) type "On my way. Need anything?" and tap Send. Expect the message at once on the right, and its time, with no "Waiting to send".
3. Watch phone 2 without touching it. Expect the message on the left with Sam's avatar, "Sam" and the time, inside about two seconds. Count it. If it takes a pull down, it fails.
4. Reply from phone 2. Expect the same on phone 1, and the thread at its newest message on both.
5. Scroll phone 2 up to older messages and send from phone 1. Expect phone 2 to stay where it is, not jump.
6. Close the chat on phone 2 with its back button, send from phone 1, and open the chat card on phone 2. Expect the message, and "New" above it.

**2. A message typed offline goes out once when the phone is back online, never twice.**
1. On phone 1, turn on airplane mode. Open Game night's chat. Expect the "You're offline" banner.
2. Type "Save me a seat" and tap Send. Expect it on the right with "Waiting to send" under it.
3. Fully close the app (swipe it away), open it, and open the chat again. Expect "Save me a seat" still there, still "Waiting to send". Do this twice.
4. On phone 2, expect nothing from it.
5. Turn airplane mode off on phone 1, and turn it on and off once more quickly. Expect "Waiting to send" to give way to the time, and the message once.
6. On phone 2, expect exactly one "Save me a seat". Close and open both apps. Expect still one, on both.
7. Do it once more with the message typed, airplane mode, then closing the app **before** reconnecting, and reconnecting with the app closed, then opening it. Expect one.
8. Make a send fail with the phone online if you can (a very weak connection). Expect "Not sent. Tap to retry.", and one message after tapping it, never two.

**3. Seven days after the event ends the messages are gone from the server. Cancelling removes them at once.**
Cancelling:
1. As Sam, make "Cancel test" for tomorrow. On both phones, open its chat and send a few messages each way.
2. As Sam, open the event and cancel it. On phone 2, leave the chat open and watch. Expect the messages gone within a moment or a pull down, a grey line "Sam cancelled the event" in their place, and no message box.
3. Open the chat on phone 1. Expect the same. Open the event page. Expect its Chat card still there, and it still opens the grey line.

The clear (7 days), without waiting a week:
4. As Sam, make "Clear test" for tomorrow, and send two messages from each phone. Expect the notice "Chat clears 7 days after the event".
5. In the dashboard's SQL editor, make the event already over, two days ago: `update public.events set starts_at = starts_at - interval '3 days' where title = 'Clear test';` (the server recomputes `ends_at` from it, and writes a grey "moved the time" line, which is cleared with the rest). Pull both phones down on the event and open the chat. Expect the notice to count down in days ("Chat clears in 5 days" or so: 7 days from the end of its day, less the days since) and the messages still there.
6. Check the server's side with the clear itself, as if 7 days had passed. The first answers 0 (a second early), the second answers the number of messages and grey lines in the chat:
   `select public.clear_old_chats((select ends_at from public.events where title = 'Clear test') + interval '7 days' - interval '1 second');`
   `select public.clear_old_chats((select ends_at from public.events where title = 'Clear test') + interval '7 days');`
   Other events that ended before then clear too, which is what the job does anyway.
7. On both phones, pull the event page down and open the chat, if the card is still there. Expect no messages, and the board's note on the event page that the chat was cleared, with no Chat card.
8. pg_cron runs `clear_old_chats()` every 15 minutes with no one doing anything. Note one real event that ended, and check on the day the notice says "Chat clears today" that its chat is empty a few hours later.

**4. A reported message is hidden for the reporter only, and a blocked person's messages for the blocker only.**
Report:
1. On phone 2 (Jordan) send "Something rude". On phone 1 (Sam), tap the message. Expect the phone's own small menu with Copy and Report, and no Delete.
2. Tap Report. Expect to be asked first: "Report this message?" with "Report message" over Cancel. Tap Cancel, expect nothing to change. Tap it again, and Report message.
3. Expect, on phone 1, "You reported this message" where it was. Close and open the app and the chat. Expect the same.
4. On phone 2, expect Jordan's message as it was, and no sign it was reported. On a third phone or Riley's second sign-in, if she is in the group, expect the message too.
5. On phone 2, tap Jordan's own message. Expect Copy and Delete, and no Report.
6. In the dashboard: `select message_body, reporter_id from public.reports order by created_at desc limit 1;` expect the report with the words kept.
Delete:
7. On phone 2, tap Delete, expect to be asked first, "Delete this message?", and then "Delete message". Expect it gone on both phones.
Block:
8. As Alex (phone 1), block Jordan from Crew (Sprint 8's step 4), then open the chat. Expect Jordan's messages gone from Alex's thread, the rest as they were.
9. On Jordan's phone, expect Alex's messages and his own, nothing different, and no word of the block.
10. Unblock on Alex's phone, pull or reopen the chat. Expect Jordan's messages back.
11. The Chat card on the event page: expect its last message and count to leave out a reported message and a blocked person's.

**5. A muted chat sends no push.** Waiting on Firebase.
1. On phone 1 (Sam), turn notifications on, and lock it. On phone 2, send "Anyone there?". Expect a push on phone 1 within a few seconds, with the event's name and the message, and none on phone 2.
2. Tap it. Expect the app to open on Game night's chat, over the Home tab, with no tab bar.
3. Open the bell in Home's top bar. Expect one row, "Jordan wrote in the Game night chat." Send three more from phone 2: expect one row still, "Jordan and N others", one push per message.
4. On phone 1, open the chat and tap the bell in the chat's top bar. Expect "Muted" to appear. Lock the phone. Send from phone 2. Expect **no push** on phone 1. Expect the message in the chat when it opens, and still a row in the bell.
5. Close and open the app, open the chat. Expect "Muted" still on. Tap the bell again. Expect it gone, and a push for the next message.
6. Mute on phone 1 only: phone 2 (Jordan) still gets a push for a message from Sam.

**6. Someone outside the group can't read or post.**
1. Sign phone 2 in as Riley, who is in no group with Sam, or in Book Club if you made one. Open Home and Events. Expect nothing of Game night, and no way to the chat.
2. If Sam's phone has a push or bell row for Game night's chat, nothing like it appears for Riley.
3. As Sam, remove Taylor from the group (Settings, Remove beside Taylor, Remove Taylor), after she has written in the chat. On Taylor's phone, with Game night's chat open, expect Join or start a group, as Sprint 8's step 2, and no flash of the chat. Her old messages stay in the chat for the group, shown as "Someone who left".
4. Taylor can't open the chat again without a new code. Join again with a new code and expect to read the chat, from before she left.
5. This is what a phone sees. What the server refuses to each of the seven people and a signed-out caller is `supabase test db` (`event_chat_access_test.sql`) and `test/local_stack/event_chat_local_stack_test.dart`, which sign in as them.
