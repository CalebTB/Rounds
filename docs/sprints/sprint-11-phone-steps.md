### Steps on real phones

Sprint 11 adds one migration, `20261203005248_finish_you.sql`, one new edge function, `ics`, and changes `send-push` (the balance_paid push now follows the Balance reminders switch). Most steps need two real phones, Sam's and a second. Steps with a real push need the pushes working. The rest of the Done when list is proved by tests (the table at the end says which).

**Before you start (all Caleb's)**

1. Push the migration: `supabase db push --remote --dry-run`, read it, then `supabase db push --remote`. To check in the dashboard's SQL editor: `select count(*) from public.profiles where ics_token is not null;` answers the number of people, not an error.
2. Redeploy `send-push` (the balance_paid gate changed): `supabase functions deploy send-push`.
3. Deploy the feed: `supabase functions deploy ics --no-verify-jwt`. Check it: `curl -i https://<project>.supabase.co/functions/v1/ics/0000.ics` answers 404 with an empty body (the function's own answer), not a "Function not found" message.
4. Install the build of the `sprint-11/you` branch on both phones, pointed at live, in **profile** mode: `flutter run --profile --dart-define-from-file=.env.live.json`. A release build hides "Sign in as".
5. Sign phone 1 in as Sam and phone 2 as Jordan. Sam owns The Usuals with Jordan and Taylor in it. Make sure Sam has one event "Pizza night" tomorrow evening that Jordan has answered Going to, one "Bowling" next week that Jordan has not answered, and one "Karaoke" next week that Jordan answered Can't go.
6. Deleting is permanent. For part 6 make a spare account (a new email, joined to The Usuals through an invite). Never use a test person you need later. Part 5 uses Sam, who owns the group, and deletes nothing.

**1. Turning one switch off stops that kind of push and no other.**
1. On phone 2 (Jordan), tap your initial on Home, then Settings. Expect four switches on: Event reminders, RSVP nudges, Chat messages, Balance reminders, and the reminder times 1 week, 1 day, 2 hours.
2. Turn **Chat messages** off. Leave the app. As Sam, send a chat message on Pizza night. Expect no push on Jordan's phone and the message in the chat when he opens it. Then as Sam nudge Jordan on Bowling (RSVP nudge). Expect that push to arrive. Turn Chat messages back on and send another message: expect its push.
3. Turn **RSVP nudges** off. As Sam, nudge Jordan again from Bowling's guest list. Expect no push (Sam may be told the nudge went; the nudge only shows in Jordan's bell). Chat pushes still arrive. Turn it back on.
4. Turn **Balance reminders** off. As Sam add a $20 cost with Jordan in, and expect no push for it on Jordan's phone, and the bell row still there. Then as Jordan mark a cost paid and, on Sam's phone, expect "paid" push still arriving, since it is Sam's switch that counts. Then have Sam turn his own Balance reminders off and Jordan mark another cost paid: expect no push on Sam's phone. Turn both back on.
5. Turn **Event reminders** off. Make an event two hours and ten minutes from now that Jordan answers Going. Expect no 2 hours reminder on Jordan's phone, and the same event's reminder on Sam's phone if his switch is on. Turn it back on.
6. Close and open the app. Expect each switch where you left it.

**2. The pushes-off banner and Turn on.**
1. On a phone where Rounds has never asked for notifications (a fresh install), open Settings. Expect a "Pushes are off for Rounds" banner with "Your choices below are kept for when you turn them on" and Turn on. Your four switches are still on and can be changed.
2. Tap Turn on. Expect the phone's own permission prompt. Choose Allow. Expect the banner to go.
3. On another fresh install, tap Turn on and choose Don't Allow. Expect the banner to stay. Tap Turn on again: expect the phone's Settings for Rounds to open (it was denied, so the app can't ask again). Turn notifications on there, come back, and expect the banner to go without restarting.
4. Switch notifications off for Rounds in the phone's Settings while the app is open in the background, then return. Expect the banner back.

**3. Reminder times.**
1. In Settings, turn off 1 week and 2 hours so only 1 day is on. Make an event 25 hours away that Jordan has answered Going to. After an hour expect the 1 day push, and no push 2 hours before the event.
2. Turn 1 week back on and check it stays after closing and opening the app.

**4. The birthday push a week ahead.**
1. As Taylor (or a spare), open Edit profile and set the birthday to exactly seven days from today. Make sure "Remind my group" (the birthday reminders switch) is on.
2. The group is told seven days ahead, at 09:00 in each friend's own time zone. If it is already past 09:00 today, set the birthday to eight days from today instead, and wait for tomorrow's 09:00. Expect Sam's and Jordan's phones each to get one push "Taylor's birthday is in a week" or its wording, once.
3. Turn that switch off in Edit profile and repeat with the date moved by a day. Expect no push, and Taylor still not told about her own birthday.

**5. An owner who taps Delete account is told to transfer the group first.**
1. As Sam on phone 1, Settings, Delete account. Expect a sheet "Give The Usuals to someone else first" with "You own The Usuals. Transfer it in the group's settings, then you can delete your account." and Open group settings. Tap it and expect the group's settings, its back reading Settings. Back returns to Settings. Nothing was deleted: back out and see your profile, group and events as before.
2. As the spare account, check Delete account does **not** show this sheet (step in part 6).

**6. Deleting can be started from inside the app (Apple's rule 5.1.1(v)). After Delete account, friends still read "You owe Sam $12", and Sam's old sign-in no longer works.**
1. Use the spare account (call it Spare), joined to The Usuals. As Spare add a $24 cost with Jordan in, so Jordan owes Spare $12. As Jordan add a $30 cost with Spare in, so Spare owes Jordan $10.
2. On Spare's phone: Home, your initial, Your profile, Settings, Delete account. Expect the sheet "Delete your account?" with what goes and what stays. Tap Cancel once and expect nothing changed.
3. Tap Delete account and Delete account again. Expect "Deleting account", then Welcome. You can't undo this.
4. On Jordan's phone, open Money. Expect "You owe Spare $12" still there with the same amount, and Spare's name, and "Spare owes you $10" in the same way. The cost "Tacos" and its event still show.
5. Try to sign in with Spare's email by code. Expect a **new** account asking for a name and birthday, not the old one; Jordan's balances stay with the old, deleted person.
6. Spare's photo (if set) is gone: nothing to see, and Jordan's crew list no longer lists Spare.

**7. A profile photo set on one phone shows on another.**
1. On phone 2 (Jordan), Your profile, Edit profile, tap the photo. Choose Photo library (the phone's own picker) and pick a picture. Expect it to crop to a circle in the edit screen. Tap Save. Expect it in Your profile, Home's top bar and your row in Crew.
2. On phone 1 (Sam), open Crew. Expect Jordan's photo in his row within a minute, on his chats and on his answers on an event. If it is still the initial, pull down to refresh.
3. As Jordan choose Take photo and use the camera, then Remove photo. Expect the initial back everywhere on phone 1.
4. Sign phone 1 in as someone in no group with Jordan (Alex) and check Alex can't see Jordan's photo anywhere (Alex doesn't see Jordan at all).
5. Edit profile on both phones: change Jordan's name and birthday on phone 2, tap Save. Expect Sam's phone to show the new name in Crew and the new birthday on Home. Sam's own Edit profile on phone 1 shows his pay links and birthday year, and Save is off until something changes.

**8. The feed link in Apple Calendar shows every event you haven't said no to, plus birthdays when that switch is on. After Make a new link, the old link returns nothing.**
1. On phone 2 (Jordan), Settings, Calendar feed. Expect "Your private link" as something like `…/ics/k7m2…x9.ics`, the Events row "Everything you haven't said no to" marked Always, and Friends' birthdays off.
2. Tap Copy. Expect a toast "Copied". Paste into Notes and expect the whole address ending `.ics`.
3. Tap Add to Apple Calendar on an iPhone. Expect the Calendar app's own subscribe sheet. Subscribe. Expect Pizza night and Bowling in Jordan's calendar (Bowling not yet answered still shows), and Karaoke (Can't go) **absent**. No birthdays yet.
4. Back in Rounds turn on Friends' birthdays. In Apple Calendar refresh (Calendars, pull down, or wait a few minutes). Expect an all-day "Sam's birthday" and each friend's birthday once a year. Turn it off and expect them gone after the next refresh.
5. On Jordan change his answer on Karaoke to Going. Refresh the calendar. Expect Karaoke to appear. Change Bowling to Can't go and expect it to go.
6. Tap Add to Google Calendar on an Android phone. Expect Google Calendar to open its "add by URL" screen with the link filled in. The line "Google Calendar can take up to a day to show changes" is shown. If Google Calendar isn't installed, expect "Couldn't open the calendar. Copy the link and add it there instead."
7. Tap Make a new link, then Cancel: nothing changes. Tap Make a new link, Make a new link. Expect a new address with a different middle. In Apple Calendar refresh the old subscription. Expect it to stop showing events (an empty calendar or a refresh error), and in a browser open the old address: expect a plain "not found" page, no event names. Open the new address in a browser: expect a calendar file to download or show as text with the events. Add the new link to Apple Calendar to continue.
8. The private line "Anyone with this link can see your plans, so keep it to yourself." is under the link.

**9. Sign out goes to Welcome, and signing in again brings everything back.**
1. As Jordan on phone 2, Settings, Sign out. Expect a sheet "Sign out?" saying nothing is deleted. Tap Cancel and expect to be still signed in. Tap Sign out and Sign out again. Expect Welcome.
2. On a profile build, sign in as Jordan again from "Sign in as". Expect Home with the same group, events, answers, balances and photo as before, and the Settings switches where you left them.
3. Check pushes stopped on the phone after sign out (send a chat message as Sam: expect no push on a signed-out Jordan phone), then back after signing in again.
4. A message waiting in the outbox (send in airplane mode, then sign out) is cleared for Jordan: after signing in as Sam on the same phone, Sam does not see it.

**What the tests prove, so you don't have to try it on a phone**

| Done when | Proved by |
| --- | --- |
| Turning one switch off stops that kind of push and no other | `supabase/tests/settings_test.sql`, `test/features/settings/settings_prefs_test.dart`, `test/local_stack/you_local_stack_test.dart` (line 1: the choice saves and reads back alone). The gate that decides each push: `supabase/functions/send-push/prefs_test.ts` (Deno, run it with `deno test` where Deno is installed). A real push: part 1 |
| The feed shows what you haven't said no to, plus birthdays when on; Make a new link | `supabase/tests/calendar_feed_test.sql`, `supabase/functions/ics/` tests, `test/features/calendar_feed/`, `test/local_stack/you_local_stack_test.dart` (line 2, over HTTP). Apple Calendar itself: part 8 |
| Sign out goes to Welcome, signing in again brings everything back | `test/features/settings/settings_account_test.dart`, `test/features/settings/account_path_test.dart`, `test/local_stack/you_local_stack_test.dart` (line 3). The real phone: part 9 |
| After Delete account, friends still read "You owe Sam $12", old sign-in dies | `supabase/tests/delete_account_test.sql`, `test/local_stack/you_local_stack_test.dart` (line 4, with Taylor). Part 6 for the real thing |
| An owner is told to transfer first | `supabase/tests/delete_account_test.sql`, `test/features/settings/settings_account_test.dart`, `test/local_stack/you_local_stack_test.dart` (line 5). Part 5 |
| Deleting can be started from inside the app | `test/features/settings/account_path_test.dart`. Part 6 on a real phone |
| A profile photo on one phone shows on another | `supabase/tests/profile_photos_test.sql`, `test/core/widgets/avatar_photo_test.dart`, `test/features/crew/crew_member_photo_test.dart`, `test/local_stack/you_local_stack_test.dart` (line 7). The phone's own picker and camera: part 7 |
