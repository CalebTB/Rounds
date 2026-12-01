# Sprint 8 · Crew and birthdays, finished

Dates: Dec 1. Status: finished in code, waiting on Caleb: the steps on real phones, and the birthday push waits for Firebase (Sprint 6, decision 6).

Branch `sprint-8/crew-and-birthdays`, cut from `main` at d7991e0 (Sprint 7 merged, PR 12). Pull request [CalebTB/Rounds#13](https://github.com/CalebTB/Rounds/pull/13). The migration is on live (Dec 1).

## What was built

Built by three builders in parallel worktrees against a contract set first (commit 6129f88: the crew's new calls, blocks, reports, group photos, strings and routes), then merged here.

- **Member profile** (`MvpMember`, `MvpMemberMenu`, `MvpMemberBlock`, `MvpMemberBlocked`; `lib/features/member/`). A friend's row on Crew pushes it inside the Crew tab (`/crew/member/<id>`):
  - the header: their face, name, and "Owner of …" or "In …";
  - the birthday card: "Friday, Jan 22 · in N days", never a year or an age;
  - More, on a friend's profile only: Block and Report, with the app name from the app config;
  - **Block** asks first ("Jordan isn't told"), then shows the "You blocked Jordan" banner with Unblock. No toast;
  - **Report** asks first in the Block sheet's shape, then a toast;
  - **Unblock** in the banner, with no asking and no toast; the banner folds away;
  - a skeleton, an error with Try again, pull to refresh, and "Not in your group anymore" for someone who has left.
- **Group settings** (`MvpManage`, `MvpManageMember`, `MvpManagePhoto`, `MvpManageRemove`, `MvpManageLeave`, `MvpManageTransfer`, Motion 19; `lib/features/manage/`), one screen at `/crew/manage`, opened from the sliders button in Crew's top bar:
  - **The owner:** the group's mark with the coral camera badge, the name and "You own this group"; rows for Group name (the rename sheet), Group photo, Transfer ownership, and Leave group turned off with "Transfer ownership first."; then Members, You first, each friend with a small Remove;
  - **A member:** Group name and Owner as read-only rows, the footnote, and Leave group in red;
  - **Rename:** a sheet with the field, Save off while empty or unchanged, Start a group's limits and errors;
  - **Group photo:** the phone's own action sheet (Take photo, Choose photo, and Remove photo once there is one), the phone's own camera or picker, resized and uploaded to the private bucket, centre-cropped into the rounded square wherever the letter tile showed (Crew's card, Home's card, this screen's header);
  - **Remove, Leave:** each asks first, in red over Cancel;
  - **Transfer ownership:** a sheet of person tiles (Motion 19), and the button names the pick ("Make Jordan the owner");
  - a skeleton, an error with Try again, and pull to refresh.
- **Crew tab** (`MvpCrew`, `MvpCrewSolo`):
  - the sliders button in the top bar opens Group settings;
  - the group card shows the photo when there is one;
  - **Birthdays:** the next three, each a card with its date tile, the name ("You" for yours) and "in N days" or "Tomorrow"; the soonest is sunny;
  - **Members:** "Owner" chip on the owner, and a friend's row opens their profile, with a chevron.
- **Home** (`MvpHome`, `MvpHomeLoading`, `MvpHomeNew`): the birthday row in Coming up, "Jordan's birthday" or "Your birthday", "Sunday · in 103 days", with no button.
- **Invite to group** (`MvpCrewInviteNew`): Make a new code under the footnote. It asks first ("The old code stops working right away."), then shows the new code and a toast.
- **Live removal:** a removed person's open app moves to Join or start a group, on any tab, with no message (Realtime on `memberships`, listened to in the tab shell).
- **The birthday push and its bell row** (`MvpInbox`): "It's Jordan's birthday today.", the name in bold. The row, a tapped push and the in-app banner open Crew.

## What was left out, and why

- **The entry's "Not yet":** pay links and the balance on a member's profile (Sprint 10, so `MvpMemberNoPay`'s pay section and "Between you two" are out); the invite link and QR (Sprint 13); profile photos (Sprint 11).
- **Where a board draws a later sprint's part, also left out:**
  - your own row and birthday card link to Your profile (Sprint 11), so they open nothing;
  - the Birthdays switch in Notifications (Sprint 11's Settings). Until then everyone has birthday reminders on; the column exists.
- **Reports' "way to remove a message"** waits for chat (Sprint 9): `reports.message_id` and `message_body` stay empty until then. Removing a member from a report is built, in the dashboard only (decision 15).
- **Blocking hides chat messages** once chat exists (Sprint 9). Today a block changes nothing anyone sees but the banner.

## Schema changes

**`20261201060013_finish_crew.sql`** (304 new database tests in six files; 2,140 in all, 51 files). On live since Dec 1.

- **New tables, each with row-level security, policies and tests:**
  - `blocks` (blocker_id, blocked_id, created_at): you add a block of someone who shares an active group with you, never yourself, and read and delete only your own. The blocked person can't read it, isn't told, and no error, count or function answers differently for them.
  - `reports` (id, reporter_id, reported_user_id, message_id, message_body, created_at, resolved_at, resolution): you add a report of someone in your group and read your own, without the resolution. Caleb reads them in the dashboard. `resolution` (`dismissed` or `member_removed`) is the one column beyond the spec.
- **New columns:**
  - `groups.photo_url`: a path in the bucket, not a URL, checked to sit under the group's own id;
  - `profiles.birthday_reminders` (default on): you update your own; nobody selects it; read it through `birthday_reminders_on()`.
- **Storage:** switched on (locally in `config.toml`). The private bucket `group-photos`, 5 MiB, JPEG, PNG, WebP or HEIC, one object per photo at `<group id>/<file>`. An active member reads; only the owner adds, replaces and deletes.
- **Memberships:** a person always reads their own rows, left ones too, so the update that removes them reaches their phone. `memberships` joins the Realtime publication (with `rsvps`).
- **Functions the app calls:**
  - `rename_group(group_id, new_name)`, `remove_member(group_id, member_id)`, `transfer_ownership(group_id, new_owner_id)`: the owner only;
  - `leave_group(group_id)`: any member but the owner;
  - `replace_group_invite(group_id)`: any member, returns the new code;
  - `set_group_photo(group_id, photo_path)`: the owner, after uploading; checks the object is there; null clears it;
  - `birthday_reminders_on()`: your own switch.
- **Helpers for the policies:** `is_group_owner`, `shares_group_with`, `group_photo_group_id`.
- **Only the database's owner runs** (the dashboard, `pg_cron`): `resolve_report(report_id, action)`, `queue_birthday_pushes(at)` on `pg_cron` every 15 minutes, and `remove_from_group`, which both remove paths use.
- **Removing and leaving set `left_at`** and take effect at once: every policy keys on `is_group_member`. Sprint 6's trigger deletes their reminders still to come, and nothing more is pushed to them about the group. Their past rows stay.
- **The birthday push** (kind `birthday`): at 09:00 on the day in each recipient's zone (their newest phone's, or UTC), to every other active member with reminders on, once a year. Feb 29 is told on Feb 28 in other years. Its data holds `actor_name` and the year it was sent for, never a birth year or an age. `send-push` maps it to the `pushBirthday*` words.
- **New errors:** RD021 `not_owner`, RD022 `owner_must_transfer`, RD023 `member_not_found`, RD024 `photo_not_found`, RD025 `report_not_found`, RD026 `report_resolved`. The next free code is RD027.
- **Tests changed with the new behaviour,** nothing weakened: `crew_access_test.sql` (two memberships policies, the longer definer list, a past member reads only their own old row) and `events_finish_access_test.sql` (Realtime now publishes `memberships` and `rsvps`).

`/rls-audit` (Dec 1) passes all six checks. Its notes: the storage policies were proven by `group_photos_test.sql` and then read by hand; `shares_group_with` and `is_group_member` can be called by any signed-in person, but answer only about the caller.

## Decisions made along the way

Approved by Caleb on Dec 1, before the build:

1. **Report** asks first in the Block sheet's shape, then shows a toast. No board draws its sheet.
2. **The birthday push** is at 09:00 on the day, in each friend's phone's zone, to everyone in the group but the birthday person.
3. **Removal is live while the app is open,** through Realtime on `memberships`.
4. **Photos:** `image_picker` for the phone's camera and picker, and a private bucket only the group's active members can read.

Made while building, each to keep or change:

5. **Removing someone also ends the group's live invite,** from `remove_member` and from a report alike, so they can't walk back in with the code they saw. They come back only with a code made after. Leaving doesn't end it.
6. **Remove and Leave's sheets drop the boards' sentence about chats and money,** which don't exist yet (Sprints 9 and 10).
7. **Your own row and birthday card on Crew open nothing,** with no chevron, until Your profile (Sprint 11).
8. **Words with no board:** the Report sheet, the rename sheet, the Transfer button before a pick ("Pick a member"), and the birthday push. Each follows the boards around it.
9. **The group photo** is resized to 1,024 points on its longest side and saved as JPEG at `<group>/<random id>.jpg`. It is centre-cropped when drawn, never when saved. Signed links last 7 days. The old file is deleted after the switch. If the switch fails, the new upload is deleted and the old photo kept; Retry resends the same picture without reopening the picker.
10. **Group settings opens from the sliders button in Crew's top bar,** as `MvpCrew` draws it. The group card itself opens nothing.
11. **Home's birthday row isn't one of Coming up's two events;** it's an extra row, after any polls and the events on or before its day. It shows only when the group has something coming up, so a new group and "No plans yet" don't show it.
12. **The birthday push and its bell row open Crew,** not the person's profile, which is safe once they've left. From Home the bell's row goes to Crew and leaves Home at Home behind it.
13. **A removed person lands on Join or start a group, with no message.** The same happens when a read of the group is refused on Crew or Home, for a phone that missed the live change.
14. **While someone is blocked, their More menu shows Report only;** they can still be reported. Unblock is in the banner, as `MvpMemberBlocked` draws it, and the Block sheet's last sentence points there: "You can unblock from Jordan's profile any time." where `MvpMemberBlock` says "from this menu" (Caleb, Dec 1). A block that works shows no toast; the banner is the confirmation. The banner opens and folds with the shared `Unfold`; no motion board covers it.
15. **`resolve_report` is for the dashboard only:** `dismiss`, or `remove_member`, which acts on the reported person's group if the reporter is or was in it. It can't remove the owner (RD022).
16. **`birthday_reminders_on()`** reads your own switch, as `inbox_seen_at()` does, since nobody can select the column.
17. **Birthdays on Crew:** the soonest is sunny, and a tie keeps both sunny. The strip is laid out as if "Tomorrow" always showed, so it doesn't change shape from day to day; at large text the cards stack one per row. The countdowns move when the phone's day turns.
18. **Make a new code sits on its own centred line** with a 44-point reach, under the footnote, where the board puts it inline at the footnote's end. Its type, colour and underline are the board's.
19. **Group settings shows a change's work on its row** (Caleb, Dec 1: "sure"). Remove, Transfer and Leave close their sheet, then send. While a change is on its way, that member's Remove reads "Removing" with the loader; Group name, Group photo and Transfer ownership show the loader in place of the chevron; a member's Leave group shows it at the row's end and ignores a tap. A toast's Retry shows it the same way. One change goes at a time; another tap meanwhile is ignored. No board draws it; the Loading README's in-place loader is the nearest.
20. **The photo mark's spoken label** says "Add a group photo" or "Change the group photo", as the two boards label it.
21. **Every sheet keeps its close button** (Sprint 0), including Block's and Make a new code's, which the boards draw without one.
22. **A birthday row stays in the bell** after its reader leaves the group. It has no event and shows only a first name.
23. **Someone removed after hosting, or after a Secret Santa draw,** stays that event's host or in their pair. Nothing changes that yet.
24. **Crew keeps the avatar button** beside the sliders, as Home and Events do. It's the development stand-in for sign-out and is gone in a release build.
25. **Make a new code that times out** keeps the old code on screen, with a toast whose Retry makes another; the server may already have made one.
26. **A member's profile waits for the group and the block check** before showing; your own skips the check.

Answered by Caleb on Dec 1, after the build:

- **The Block sheet's words** point at the banner (decision 14). **Removing someone ends the invite code** (decision 5): kept. **Make a new code on its own line** (decision 18): kept. **The working state** (decision 19): added. **The server function names:** all approved.
- **Long words in shared titles, fixed now:** a word wider than its line shrinks the title rather than break (`WidestWordFits`) in `EmptyState` and `ErrorState`'s headings, a setting row's `AppListRow` title, and `AppSheetPanel`'s title. A thing's row title still ends in "…". The size tests' exemptions for those words went stale and came out: "anymore" (member), "Transfer ownership" (Group settings' row and sheet), and the event titles in the cancel sheet and the host's and a member's More menus (Sprint 5's). The line under a sheet's title keeps its exemption.

## Names added or changed

- **Tables** (already in `docs/names.json`): `blocks`, `reports`. `groups` gains `photo_url`, `profiles` gains `birthday_reminders`, `reports` has `resolution`.
- **Server functions,** each in `docs/names.json`:
  - called by the app: `rename_group`, `remove_member`, `leave_group`, `transfer_ownership`, `replace_group_invite`, `set_group_photo`;
  - for Sprint 11's Settings: `birthday_reminders_on`;
  - helpers and owner-only: `is_group_owner`, `shares_group_with`, `group_photo_group_id`, `remove_from_group`, `resolve_report`, `queue_birthday_pushes`.
  - All thirteen **approved by Caleb on Dec 1.**
- **Notification kind:** `birthday`.
- **Storage bucket:** `group-photos`.
- **Routes:** `/crew/manage` (Group settings) and `/crew/member/<id>` (Member profile).
- **New shared pieces:**
  - `PhotoPicker` and `PhotoSource` (`lib/core/photos/`), on `image_picker`;
  - `GroupPhotoStore`, `GroupMark`, and `GroupCard`'s `mark`;
  - `BlocksRepository`, `ReportsRepository`, `isBlockedProvider`;
  - `NextBirthday` and `upcomingBirthdays`;
  - `DateTileState.birthday` (the sunny tile) and `AppTileGrid`'s `columns`;
  - `AppIcons.block`, `flag`, `camera`, `leave` and `settings`, from the boards' SVGs;
  - `ComponentAmounts.cameraBadgeIcon` (16) and `cameraBadgeRing` (3);
  - `SetupStatus.withoutGroup()` and `SetupGate.groupLeft()`;
  - the crew repository's new calls and `membershipChanges`; `PushKind.birthday`.
- **Package** (approved): `image_picker`, with the camera and photo library words in `Info.plist`.

## Known bugs and rough edges

- **No push of a birthday has reached a phone.** Firebase, the Apple key and `send-push`'s deploy are still Caleb's (Sprint 6). The job runs on live and writes the bell's rows.
- **`send-push`'s tests have never run under Deno;** they pass under node through a shim.
- **Group settings and Crew have no offline banner;** a change made offline comes back as a problem toast with Retry.
- **Crew's "just you" spacing** above the empty state wasn't compared with `MvpCrewSolo` on a render. Check by eye.
- **`crew_skeleton.dart` carries about 40 lines of point measurements** in its comments, which go stale when a token changes.
- **`cold_start_local_stack_test.dart` fails,** the same way on `main`: it was already broken, most likely since Sprint 6's Allow notifications step (ac42ee0). CI doesn't run local-stack tests.
- **The local-stack files disturb each other** when run together. Run Sprint 8's after a fresh reset; it leaves Sam owning The Usuals with Jordan and Taylor, and Alex in no group.
- **Not proven on a real phone:** a removal arriving over Realtime, an upload and a signed link through the storage API from the app (the local-stack test fetches the bytes, but no image widget loads them), and the phone's own picker and crop.
- **`set_group_photo` reads the storage tables directly,** relying on the database owner skipping row-level security. The migration applied on live; the function hasn't been called there yet.
- **Not tested:** two owners' actions at the same moment, such as a remove racing a transfer (the locks are read, not stress-tested).

## Done-when checks

| Line | Checked by | Result |
| --- | --- | --- |
| An owner can't leave until ownership is transferred, and is a member afterwards. | `test/features/crew/crew_done_when_test.dart` line 1 (Sam's Leave off and refused, the transfer on his phone, a member on his and Jordan's, then he leaves); `test/local_stack/crew_finish_local_stack_test.dart` line 1; `supabase/tests/crew_manage_test.sql` | Passes. On a phone: not run (step 1) |
| A removed member loses the group's events at once on their own phone, and can rejoin with a new code. | `crew_done_when_test.dart` line 2 (Taylor's phone on Events lands on Join or start, her reads show no events, a newer code brings her back); `test/features/crew/live_removal_test.dart` (Home and Crew); local-stack line 2 (refused on the next read); `crew_manage_test.sql` | Passes. "At once" over real Realtime: **not run**, needs two phones (steps 2 and 8) |
| After Make a new code, the old code is refused. | `crew_done_when_test.dart` line 3; `test/features/crew/invite_new_code_test.dart`; local-stack line 3 (Alex, never in, and Taylor, removed, refused the old code); `crew_manage_test.sql` | Passes. On a phone: not run (step 3) |
| Only the person who blocked can read that block, and the blocked person can't tell. | `crew_done_when_test.dart` line 4 (the banner on Alex's phone, nothing on Jordan's, kept after a restart); local-stack line 4 (Taylor, Sam, Alex and a signed-out caller read none); `blocks_reports_test.sql` | Passes. On a phone: not run (step 4) |
| A group photo set on one phone shows on another, everywhere the letter tile did. | `crew_done_when_test.dart` line 5 (Crew's card, Home's card and the Group settings header on Jordan's phone); local-stack line 5 (Jordan reads the bytes through a signed link, Alex gets none, Jordan can't upload); `group_photos_test.sql` | Passes. The phone's picker, the crop and the picture in the app: **not run** (step 5) |
| A birth year is never sent to another phone. | `crew_done_when_test.dart` line 6 (no year on any screen of Alex's or Sam's phone); local-stack line 6 (no `birth_year` through profiles, memberships, blocks or the group); `crew_finish_access_test.sql`, `birthday_pushes_test.sql` | Passes. On a phone: not run (step 6) |

Also on the simulator (iPhone 17, Dec 1, against the local stack): Sam's Home with the birthday row, and Crew with Birthdays, the Owner chip and the sliders button, as drawn.

### Steps on real phones

In `docs/sprints/sprint-8-phone-steps.md`: one step per line above, then the birthday push (step 7, needs Firebase) and live removal on two phones (step 8). The migration they need is on live.

## Checks, Dec 1

- `flutter test`, without the per-time-zone and local-stack tests: 3,711 passed, 8 skipped (after Caleb's answers; 3,706 before).
- Sprint 8's local-stack test: 6 passed on a fresh reset (and again on Dec 1 to rebuild the local data).
- `supabase test db`: 2,140 passed (304 new). `db lint` and the security advisors are clean.
- `/rls-audit` passes.
- `/design-check` on Member profile, Group settings, Crew and Invite, and Home and the bell: no must-fix. Fixed from its should-fixes: the bell's birthday row leaves Home at Home, and the photo mark says Add or Change. The rest are decisions 14, 18, 19, 21 and 24, and the rough edges above.
- `flutter analyze` and `scripts/check_all.py` are clean.
- **Live:** the migration pushed after a dry run; the bucket, the birthday job, Realtime on `memberships` and the new functions are there. The security advisor shows only the known kinds: signed-in people can run the app's definer functions, and leaked-password protection is off.
- **Not run:** real phones, a real push, `send-push` under Deno.

## Where the next sprint picks up

Sprint 9 · Event chat:

1. **The schema:** `event_messages` and `event_chat_state` with their access rules and tests. Fill `reports.message_id` and `message_body` from a reported message; hide a blocked person's messages from the blocker, with `blocks` (decision 14 of this sprint). Messages go in Realtime's publication.
2. **The chat screen** from the Chat card on the event page, with Motion 21, live messages and the "Waiting to send" and "Not sent" states.
3. **The message menu, Delete and Report** through the phone's own menu, and the `chat_message` push with mute.
