### Steps on real phones

Sprint 8's migration is on live (Dec 1). Edit profile and the Birthdays switch come with Sprint 11, so a birthday, a birth year or the switch is set in the dashboard's SQL editor, as each step says. Steps 2, 7 and 8 need two real phones; step 7 also needs Firebase, the Apple key and `send-push` deployed (Sprint 6's B steps), and the birthday job running (`queue_birthday_pushes` on `pg_cron`). The test people are Sam, Jordan, Alex, Riley, Casey, Morgan and Taylor; Sam owns The Usuals. Use two phones, Sam's and a second, as each friend. The word "Settings" below is the sliders button in Crew's top bar, which opens Group settings.

**1. An owner can't leave until ownership is transferred.**
1. As Sam, open Crew, tap the sliders button, and look at the rows. Expect "Leave group" turned off, with "Transfer ownership first."
2. Tap it. Expect nothing to happen.
3. Tap Transfer ownership. Expect a sheet of people, you not among them. Tap Jordan. Expect his tile marked and the button to read "Make Jordan the owner". Tap it.
4. Expect a toast, and the page to read "Jordan owns this group". Expect no photo row, no Transfer, no Remove, and Leave group turned on.
5. On Jordan's phone, pull Crew down and open Settings. Expect "You own this group", Transfer ownership, and a Remove button beside Sam.
6. As Sam, tap Leave group. Expect to be asked first, with "Leave The Usuals?" and Leave group in red over Cancel. Tap Cancel, and expect to stay.
7. Tap Leave group again, then Leave group. Expect Join or start a group. Expect no tab bar.
8. Join again with the code on Jordan's Invite screen, then have Jordan transfer the group back to Sam, so the next steps start as they were.

**2. A removed member loses the group's events at once.**
1. As Sam, make Game night. As Taylor, on a second phone, open Events. Expect Game night. Leave Taylor's phone open on Events, screen on.
2. As Sam, open Settings, and tap Remove beside Taylor. Expect to be asked first, "Remove Taylor?", with Remove Taylor in red over Cancel. Tap Remove Taylor.
3. Watch Taylor's phone, without touching it. Expect Join or start a group within a second or two: no tab bar, no message, and Game night gone.
4. Do it again with Taylor's phone open on Home, then on Crew. Expect the same.
5. Do it once with Taylor's phone in airplane mode, then switch it off. Expect Join or start a group once the phone is back online, and its first pull down or open.
6. On Sam's Invite, make a new code (removing her already ended the old ones). On Taylor's phone, type the new code and tap Join. Expect Home, with Game night back on Events.

**3. After Make a new code, the old code is refused.**
1. As Sam, open Invite to group and note the code. Send it to Taylor, who must not be in the group (step 2.6 leaves her in, so remove her again first).
2. As Sam, tap Make a new code. Expect to be asked first, "Make a new code?", with "The old code stops working right away." Tap Cancel and expect the same code. Tap Make a new code again, then confirm.
3. Expect a different code, and a toast "New code made. The old one no longer works."
4. On Taylor's phone, on Join or start a group, type the old code and tap Join. Expect "That code has expired. Ask for a new one." under the field, and the code left to fix.
5. Type the new code. Expect Home.

**4. Only the person who blocked can read the block, and the blocked person can't tell.**
1. As Alex, open Crew, then Jordan's row, then More at the top right. Expect "Block Jordan" and "Report Jordan".
2. Tap Block Jordan. Expect to be asked, with "Jordan isn't told". Tap Block Jordan. Expect a banner "You blocked Jordan" with Unblock, and no toast.
3. On Jordan's phone, open Crew, then Alex's row, then More. Expect "Block Alex" and "Report Alex" both offered, and no banner anywhere. Expect Crew, Home and Events exactly as before, with Alex still in the list.
4. Close the app on Alex's phone and open it again. Expect Jordan's profile still to show the banner.
5. Tap Unblock. Expect the banner gone.

**5. A group photo set on one phone shows on another.**
1. As Jordan, on a second phone, open Crew, and Home too if the group has no events yet. Expect the letter tile on each. (Home's card shows only until the group's first event.)
2. As Sam, open Settings, tap Group photo. Expect the phone's own action sheet with Take photo and Choose photo, and no Remove photo. Tap Choose photo and pick a wide picture.
3. Expect the picture centred and cropped into the rounded square on the group's row, and the row to say Change.
4. On Jordan's phone, pull Crew down. Expect the picture on the group card where the letter tile was. Pull Home down, if the group has no events yet. Expect it there too. Open Settings. Expect it in the header.
5. As Sam, tap Group photo, then Remove photo. On Jordan's phone, pull Crew down. Expect the letter tile back.
6. Turn Jordan's phone to airplane mode, close and reopen the app. Expect the letter tile, not a broken picture.

**6. A birth year is never sent to another phone.**
1. Give Jordan a birth year in the dashboard's SQL editor: `update profiles set birth_year = 1994 where id = '00000000-0000-4000-8000-000000000002';`. As Alex, open Home, Crew with its Birthdays, Jordan's profile and Group settings, with text at its largest too. Expect Jordan's birthday as a month and day, with its weekday and "in N days", and no year, age or "turns" anywhere.
2. As Sam, open Settings. Expect "Birthday Feb 11" style lines on Members, with no year.
3. On Jordan's own phone, expect no year either: his own row and card open nothing until Your profile (Sprint 11).

**7. The birthday push at 09:00.** Needs Firebase.
1. Pick a friend whose birthday is tomorrow, or set Jordan's in the SQL editor: `update profiles set birth_month = <month>, birth_day = <day> where id = '00000000-0000-4000-8000-000000000002';`. Turn notifications on for Sam, lock his phone, and put his phone on a zone different from Jordan's if you can.
2. At 09:00 on the day, in Sam's zone, expect a push on Sam's phone by 09:15, "Jordan's birthday", "It's Jordan's birthday today. Wish them a happy one!" Expect none on Jordan's own.
3. Tap it. Expect the app to open on Crew.
4. Open the bell. Expect a birthday row for Jordan, with no year.
5. Open and close the app on Sam's phone before 09:15. Expect still just the one push, never two for the same birthday.
6. Turn Sam's birthday reminders off in the SQL editor (`update profiles set birthday_reminders = false where id = '00000000-0000-4000-8000-000000000001';`), and make a second friend's birthday the same day. Turn them back on after. Expect nothing on Sam's phone for it.
7. Home: expect the birthday row, "Jordan's birthday", "Tuesday · in 19 days" style, with no button, and "Your birthday" on your own day.

**8. Live removal while the app is open, on two phones.**
1. Do step 2 with Taylor's phone on Home, on Events, on an event's page, on Crew, and on a profile. Expect Join or start a group each time, within a second or two, with no flash of an error.
2. Remove someone who is not Taylor. Expect Taylor's phone to stay where it is.
3. Remove Taylor and add her back within a moment, with a new code. Expect her phone to land on Join or start a group, and then on Home after she types the code.
