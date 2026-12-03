# Sprint 11 · You

Dates: Dec 2 to Dec 2. Status: in progress, finished in code and waiting on Caleb's phone steps. Branch `sprint-11/you`, [PR 17](https://github.com/CalebTB/Rounds/pull/17).

## What was built

- **Your profile** (`MvpYou`): your face (photo or initial), name and "In The Usuals" or "Owner of The Usuals"; the birthday card with its weekday and "in 89 days"; How friends pay you, with Add on a missing link; the group card, which opens Group settings over your profile; and the Settings row. Your initial in every tab's top bar opens it inside that tab, and so does your own row on Crew (`lib/features/you/`).
- **Edit profile** (`MvpYouEdit`): full screen with Cancel and Save, rising over your profile. The photo opens the phone's own action sheet (Take photo, Choose photo, Remove photo), then its camera or picker; first name; birthday on the wheel with "No year", your year read through `my_birth_year()`; the Birthday reminders switch with "Your group gets a heads-up a week before."; and the three pay link fields (`PayLinksFields`). While saving the top bar reads "Saving".
- **Settings** (`MvpSettings`, `MvpSettingsEnd`, `MvpSettingsOff`): the four switches (Event reminders, RSVP nudges, Chat messages, Balance reminders), the 1 week, 1 day and 2 hours tiles (Motion 19), the "Pushes are off for Rounds" banner with Turn on, Calendar feed, Sign out, Delete account, and the footer "Rounds 1.0 · signed in as …". Help and contact and Terms and privacy are hidden until there is an address and a domain.
- **Sign out** (`MvpSettingsSignOut`): asks first, then forgets this phone's push token, the person's waiting messages, saved chats and the pay links ask, and signs out. In development builds it lands on Welcome, from which "Sign in as" still opens.
- **Delete account** (`MvpSettingsDelete`): asks first, deletes the photo, then calls `delete_account`, then signs out. An owner gets "Give The Usuals to someone else first" (no board) with a way to Group settings.
- **Calendar feed** (`MvpCalFeed`, `MvpCalFeedNew`): your private link with Copy, Add to Apple Calendar (`webcal://`), Add to Google Calendar, the Friends' birthdays switch, and Make a new link, which asks first.
- **Profile photos** on every face: `AppAvatar(personId:)` looks a person's photo up itself, from the private `profile-photos` bucket through a signed link, about 25 places in all.
- **The `ics` edge function** serves the feed as an iCalendar file by the token in the link, with no sign-in.
- **`send-push`:** Balance reminders also stops "paid you back"; the birthday push words say "a week from today".
- **Drafts in `web/`:** the Terms and privacy page and the page for asking to delete an account without the app, to host when the domain comes.
- **Shared from this sprint:** `showAppConfirmSheet` (an ask-first sheet whose working button can't be closed away), `PayLinkRow`, `tabOfPage`, `QuietTabReset`, `CalendarSubscriber`, the icons `help`, `document` and `trash`.
- **Fixed after trying it in the simulator (Dec 2, 4df815e):** the Events tab never had Your profile's pages, so its initial opened a missing page; Group settings now opens over Your profile or Settings with back to them; and a tab left on Your profile comes back on its root screen with no slide (decisions 17 and 38).

## What was left out, and why

- **Help and contact** stays hidden: Caleb left the help address empty for now (decision 8). It shows once `AppConfig.helpEmail` is filled.
- **Terms and privacy** stays hidden, and the two `web/` pages aren't hosted: there is no domain yet (decision 1). Their `HELP_EMAIL` and `DATE` are placeholders.
- **"or with Apple"** in the Sign out sheet waits for Apple sign-in (decision 23).
- **The member, manage, chat and cancel sheets** aren't moved onto the new `showAppConfirmSheet` (decision 29): not this sprint's job.
- **The Santa reveal's popping face** keeps its initials: it is its own drawing, not on the list of faces (decision 37).

## Schema changes

`20261203005248_finish_you.sql`:

- **`profiles`** gains `avatar_url` (a path in `profile-photos`), `ics_token` (48 lowercase hex, unique, checked), `ics_birthdays` and `deleted_at`. Its foreign key to `auth.users` is dropped, so a deleted person's scrubbed row stays.
- **The `profile-photos` bucket**, private: the owner writes their own folder; group-mates read through `profile_photo_user_id`.
- **Server functions:** `my_birth_year`, `set_profile_photo`, `my_notification_prefs`, `set_notification_prefs`, `my_calendar_feed`, `set_calendar_birthdays`, `replace_calendar_link`, `calendar_feed` (the service role only, for `ics`), `delete_account` (refuses an owner with RD022).
- **Trigger** `refuse_deleted_account`: no write to a deleted profile, and no join or return to a group, for the minutes an old sign-in stays valid.
- **The birthday push** moves to 7 days before, only for someone with Birthday reminders on, and its `notifications.data` gains `days_before: 7`.
- **Tests:** `settings_test.sql`, `calendar_feed_test.sql`, `delete_account_test.sql`, `profile_photos_test.sql`, with the seven test people, a non-member and the signed-out caller.
- **On live since Dec 2:** Caleb pushed it, and deployed `ics` (version 1, no sign-in) and `send-push` (version 3).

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

- **Server functions** (in `docs/names.json`): `profile_photo_user_id`, `refuse_deleted_account`, `my_birth_year`, `set_profile_photo`, `my_notification_prefs`, `set_notification_prefs`, `my_calendar_feed`, `set_calendar_birthdays`, `replace_calendar_link`, `calendar_feed`, `delete_account`.
- **Edge function:** `ics`.
- **Routes:** `AppRoutes.youOn`, `settingsOn`, `calendarFeedOn`, `groupSettingsOn`, `groupSettingsOverSettingsOn`, `editProfile`.
- **No renames.** The development sign-out sheet is gone; its five strings are unused (below).

## Known bugs and rough edges

- **A group's only member can't delete their account.** `delete_account` refuses any owner, an owner can't leave, and with nobody else in the group there's nobody to transfer to. The plan says "An owner has to transfer the group first", which didn't think of this, and Apple's rule needs deletion to be possible from inside the app. Caleb's call (open question): for example, a solo owner's delete also deletes the group.
- **The Deno tests never ran:** 34 for `ics` and `send-push`'s. Deno isn't installed here or in CI. `ics` does answer on live (a made-up link gets its own empty 404), but a real feed and the changed `send-push` haven't run there yet.
- **A changed event is slow to show in a calendar:** events have no `updated_at`, so the feed's "last changed" is when the event was made (decision 11). Calendars refresh hourly anyway, Google's up to a day.
- **On Android, `webcal://` opens only if some app handles it** (decision 36); otherwise the "couldn't open" toast shows.
- **Fixed during the sprint:**
  - two sign-out tests hung on an unmocked phone store, and Sign out now gives up on a stuck clean-up step after the usual wait;
  - a working sheet could be dragged away, losing the new calendar link (55059be);
  - the Events tab's initial opened a missing page, Group settings moved to Crew, and a tab left on Your profile kept it, slid away on return (4df815e).
- **`/prune` candidates:** the strings `accountSheetTitle`, `accountSheetNote`, `accountSignOut`, `accountCancel` and `accountSignOutFailed`, unused since the development sign-out sheet went.
- **The local data:** the local-stack test deletes Taylor, so reset after it. On Dec 2 the simulator was left with Jordan owning The Usuals alone.

## Done-when checks

| Done when | How it was checked | Result |
| --- | --- | --- |
| Turning one switch off stops that kind of push and no other | `settings_test.sql`; `settings_prefs_test.dart`; `you_local_stack_test.dart` line 1 (each choice saves and reads back alone). The gate itself is `send-push/prefs_test.ts` | Database and app passed. **The Deno gate and a real push not run** (phone steps part 1) |
| The feed in Apple Calendar shows every event you haven't said no to, plus birthdays when on; after Make a new link the old link returns nothing | `calendar_feed_test.sql`; `test/features/calendar_feed/`; local-stack line 2 (the feed over HTTP, the old token 404 after a new link) | Passed. **Apple Calendar not run** (part 8). The `ics` Deno tests not run |
| Sign out goes to Welcome, and signing in again brings everything back | `settings_account_test.dart`; `account_path_test.dart`; local-stack line 3 | Passed. **Phones not run** (part 9) |
| After Delete account, friends still read "You owe Sam $12", and the old sign-in no longer works | `delete_account_test.sql`; local-stack line 4 (with Taylor) | Passed. **Phones not run** (part 6) |
| An owner who taps Delete account is told to transfer first | `delete_account_test.sql`; `settings_account_test.dart`; local-stack line 5; seen in the simulator | Passed. A solo owner can't delete at all (known bugs) |
| Deleting can be started from inside the app | `account_path_test.dart` (Home, your initial, Settings, Delete account) | Passed, except for a group's only member. **Phones not run** (part 6) |
| A profile photo set on one phone shows on another | `profile_photos_test.sql`; `avatar_photo_test.dart`; `crew_member_photo_test.dart`; local-stack line 7 | Passed. **The phone's picker and camera not run** (part 7) |

## Checks, Dec 2

- **Database:** `supabase test db` after a reset: 2,772 tests pass. `db lint` and the local security advisors clean. `/rls-audit`: all six checks pass.
- **Local stack:** `you_local_stack_test.dart`: 6 passed, with `ics` served by `supabase functions serve`.
- **Flutter:** the whole suite but `system_tz`, after the simulator fixes: 4,577 passed, 22 skipped.
- **Checks:** `flutter analyze` and `scripts/check_all.py` clean.
- **Design checks:** a reviewer per screen. No must-fix; two should-fixes applied (55059be).
- **The simulator (Dec 2):** setup as Jordan, Your profile, Settings, Group settings and the tab switches tried by hand; the three fixes above came from it. The tab return was recorded and checked frame by frame.
- **Live (Dec 2):** `supabase migration list --linked` shows this sprint's migration applied; `ics` is version 1 with no sign-in, `send-push` version 3; a made-up feed link answers an empty 404. The live security advisor shows nothing new: the usual "signed-in users can call this function" warnings and leaked-password protection off. `calendar_feed` isn't callable by signed-in people.
- **Not run:** real phones, the Deno tests, a real push.

## Where the next sprint picks up

Sprint 12 · Bring list (`slots`, Motion 20):

1. **Schema first:** `slots` with its row-level security and tests, claims through server functions (one claim per person per event, a race won by one), and the cancel deleting the list beside the chat (Sprint 9's `chat_follows_event` shape). Add `slots` to `docs/names.json`.
2. **The Bring list switch** on the create and edit form, and the card on the event page; the cancel sheet's words gain the bring list.
3. **The Bring list screen** from its board, with Motion 20's claim, the Add tile, Undo, and the host's remove with its push (a new notification kind: the four steps in Sprint 6's list).
