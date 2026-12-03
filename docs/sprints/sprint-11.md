# Sprint 11 · You

Dates: Dec 2 to . Status: in progress.

## What was built

## What was left out, and why

## Schema changes

## Decisions made along the way

Approved by Caleb before the build (Dec 2):

1. **No domain yet.** The domain is one value in the app config. Until it exists, the calendar feed link is the Supabase function's own address, so the feed can be tried in Apple Calendar now. Terms, privacy and the delete-account page are drafted as static pages in `web/`, to host when the domain comes.
2. **The `ics` function** is deployed to live by Caleb (deploying functions stays on the deny list). It takes calls without a sign-in; the token in the link is the key.
3. **Delete account is one server function.** It refuses an owner, scrubs the profile to the first name and `deleted_at`, removes the rest, and deletes the sign-in account itself. `profiles` no longer cascades from `auth.users`, so the scrubbed row stays and old balances still read. Signing in again with the same email makes a new person who starts at setup.
4. **Balance reminders** stops the balance nudge and "paid you back" (`balance_nudge`, `balance_paid`), as the board's "When you owe, or someone pays you." says. A new cost (`expense_new`) always goes.
5. **Birthday reminders follows `MvpYouEdit`:** the switch decides whether your group is told about your birthday, and the push moves to a week before ("Your group gets a heads-up a week before."). Sprint 8 had it as whether you are told about others', on the day.
6. **A profile photo shows wherever a face does,** through the shared Avatar (the Avatar README), from a private `profile-photos` bucket that group-mates read through signed links, as Sprint 8's group photos do.
7. **The development sign-out behind the top bar's avatar goes.** The avatar opens your profile; Settings' Sign out replaces it. In development builds Sign out returns to "Sign in as".
8. **Help and contact** has no address yet. The app config holds none and the row is hidden until it is filled.
9. **Turn on** in the pushes-off banner asks the phone first if it has never been asked (someone tapped Not now), and otherwise opens the phone's Settings for Rounds.

Made while building, each for Caleb to keep or change:

Server:

10. **The calendar link's token** is 48 lowercase hex characters (192 random bits), checked by a constraint.
11. **The feed** holds the group's dated, not-cancelled events you haven't said no to, that ended less than 90 days ago. Open polls are left out (they have no day). A timed event lasts two hours in the calendar (Rounds has no end time). A birthday is a yearly all-day entry, Feb 29 falling on Feb 28 in other years. Events have no `updated_at`, so an event's "last changed" is its `created_at`: a calendar may be slow to pick up an edit (it refreshes hourly anyway).
12. **Delete account keeps** the reports the person made, their Secret Santa places and the events they host. It removes their chat read and mute state as well as the brief's list. Calling it twice does nothing. A person with an account and no profile loses only the account.
13. **A stale sign-in can't change anything after a delete:** a trigger refuses any write to a deleted profile, and any join or return to a group, for the minutes the old token stays valid.
14. **Lead times are stored tidy:** once each, in the order week, day, hours.
15. **The birthday push's `notifications.data`** gains `days_before: 7`.
16. **The birthday words** (no board): the push "Priya’s birthday is a week from today." under "Priya’s birthday", and the bell's row "Priya’s birthday is in a week."

Your profile and Edit:

17. **The group card opens Group settings over Your profile, in the same tab** (`AppRoutes.groupSettingsOn`), its back reading "Profile" (Caleb, Dec 2, after trying it in the simulator; it first moved to the Crew tab). The owner's "Open group settings" opens it over Settings the same way, its back reading "Settings". The same try found the Events tab's initial opening a missing page: Your profile was on every tab but Events. Fixed, with a test for each tab.
18. **Edit saves in this order:** a new photo is uploaded, then the profile row, the pay links, the photo's path, and the old photo is deleted last. A photo already uploaded isn't sent again on Retry. While saving, the top bar reads "Saving".
19. **The top bar's avatar** shows your colour from the join order, as Crew does (the board draws plum). If the group can't be read it shows the first colour with no initial, and still opens Your profile. It no longer falls back to the test people's list, so that list stays out of release builds.
20. **Edit's first load** reuses the member profile's skeleton.
21. **A setting row's second line shrinks a too-wide word** rather than break it (`AppListRow`), as its title already did: "Notifications," broke at the largest text on the smallest phone.
22. **Pay link rows** moved out of `PayLinksCard` into `PayLinkRow`, used by both profiles.

Settings:

23. **The Sign out sheet** reads "Nothing is deleted. You’ll sign back in with your email." while Apple sign-in is off; the board's "or with Apple" comes back with it.
24. **An owner's Delete account** opens a sheet with no board: "Give The Usuals to someone else first" / "You own The Usuals. Transfer it in the group's settings, then you can delete your account." / "Open group settings" (to Group settings) / Cancel. A server refusal (RD022, a race) opens the same sheet.
25. **Delete account stops before anything is removed** if the photo can't be deleted or read: "nothing removed" toast, and Retry opens the sheet again. In the RD022 race the photo is already gone (photo first, as the brief set).
26. **When the choices can't be loaded**, an error with Retry stands in for the switches and tiles, and the rest of Settings still works. Offline, the switches and tiles are off under the one-line offline banner; Sign out still works offline.
27. **A long email in the footer shrinks** rather than break inside the address.
28. **An unpicked reminder tile keeps room for its tick**, so "1 week" sits a little right of the board's centre, as every pick tile does (picking never moves the words).
29. **A shared ask-first sheet,** `showAppConfirmSheet` (`lib/core/widgets/sheet/app_confirm_sheet.dart`), with a working button that can't be closed while it works. The member, manage, chat and cancel sheets aren't moved onto it yet (Sprint 9's open question).
30. **New icons** `help`, `document` and `trash`, from the board.

Calendar feed:

31. **"Google Calendar can take up to a day to show changes."** sits under the two buttons in the board's caption style (the build notes ask for it; no board draws it).
32. **The link shrinks to fit at large text** rather than end in "…": it is one long word. Copy goes under it when needed.
33. **"Make a new link" stays inline at the end of the caption,** as the board draws it, so its tap area is the words alone, as iOS footer links are. The other choice is its own line with a full-size target, as Invite's "Make a new code".
34. **After a new link,** the toast says "New link made. The old one no longer works.", as Invite's does; while working the button reads "Making a new link".
35. **Problem toasts** for a failed Apple or Google open and a failed birthdays save, each with Retry (no board).
36. **Android:** `webcal://` opens only if some app on the phone handles it; otherwise the "couldn't open" toast shows.

Photos:

37. **A face with a known person** looks their photo up itself (`AppAvatar(personId:)`): the initial shows while it loads or if it fails. Photos also show in Secret Santa's pair and Transfer sheets; the Santa reveal's popping face keeps its initials (its own drawing, not on the list).

After trying it in the simulator:

38. **A tab left on Your profile comes back on its root screen** (Caleb, Dec 2): leave Home with Your profile, Settings, Calendar feed or Group settings open, and Home shows Home when you come back, crossfading in like any tab switch, with no slide (the dropped pages go at once: `QuietTabReset`). Every other page still waits in its tab when you leave it, as iOS keeps them (Caleb chose this over resetting every tab).

## Names added or changed

## Known bugs and rough edges

## Done-when checks

## Where the next sprint picks up
