# Sprint 12 · Bring list

Dates: Dec 3 to Dec 4. Status: in progress, finished in code and waiting on Caleb's phone steps. Branch `sprint-12/bring-list`, [PR 18](https://github.com/CalebTB/Rounds/pull/18).

## What was built

- **The Bring list switch** on Create and Edit event, above Secret Santa, with "Friends claim what they're bringing." under it. Switched off, the list's things are kept, hidden, and come back when it is switched on again. The form's skeleton holds its row.
- **The Bring list card** on the event page (`MvpEvent`), after the RSVP and before the Secret Santa card: "3 of 6 claimed" (or "Nothing yet"), the first two tiles in the screen's order, and Claim and Undo working right on the card. Tapping the header opens the list. A cancelled event and the past-event page don't show it (`lib/features/event/bring_event_card.dart`).
- **The Bring list screen** (`MvpBring`, `MvpBringEmpty`, `MvpBringHost`, `MvpBringMine`), in `lib/features/bring/`:
  - tiles two per row, ordered yours, then open, then claimed, the same for everyone, the host included. Tiles keep their places until a pull down puts them back in order;
  - each tile's look: claimable, "Still open" once you hold one, a friend's with their face and name, and yours in mint with "You" and Undo;
  - the header line ("3 of 6 claimed. You're bringing Cranberry sauce.") and the foot under the tiles, for each state;
  - the Add tile at the end, which turns into the field in place. Return adds and the field stays open; an empty return closes it. Add hides at 30 things;
  - the × on every tile for the host, and on your own open things for whoever added them. Removing a friend's claim asks first (`showAppConfirmSheet`); every other removal happens at once;
  - toasts for "claimed it first" and the other list-changed problems, with Retry only on refused or unreachable;
  - the empty state, the skeleton, the load error, and way-back pages for a list that's off, an event that's cancelled or not found;
  - pull down to refresh.
- **Motion 20 · Claim an item:** the tile's ground and outline crossfade to mint, Undo fades in where Claim was, your face opens in as a circle beside "You", the count line ticks, with a haptic. Reduce Motion gets the fast crossfade only.
- **The `slot_removed` push:** when the host removes a friend's claim, that friend is told "Jordan took Turkey off the bring list." Tapping it opens the bring list, and it shows as a bell row.
- **The cancel sheet** now reads "Everyone who was invited will be told. The chat and the bring list go with it. This can't be undone."
- **Shared from this sprint:** `BringFaces` (a group's faces and names by person), `BringTileLook`, `BringLimits` read from `app_config`, and the route `AppRoutes.bringOn` on the Home and Events tabs.
- **Tried in the simulator (Dec 4):** as Alex on the local stack, the card on Friendsgiving, the list, then Undo on Mashed potatoes and Claim on Cranberry sauce. Both saved to the server and the tiles kept their places. No fixes came of it.

## What was left out, and why

- **Nothing on the plan's list waits.** Its "Not yet" line is empty.
- **The host board's order** (claimed first) isn't followed: Caleb chose one order for everyone (decision 1).
- **The board's lowercase label in "You're bringing …"** and its named open thing in the foot aren't followed (decisions 21 and 22).

## Schema changes

`20261203052538_create_bring_list.sql`:

- **`events.bring_list_on`** (boolean, default false). `create_event` and `update_event` gain `bring_list_on`, default false. `make_next_repeats` copies the switch to the next repeat, but no things.
- **`slots`:** `id`, `event_id` (deleted with the event), `label` (trimmed, 1 to 40 characters), `added_by`, `created_at`, `claimed_by`, `claimed_at` (both or neither), and one claim per person per event as a partial unique index on (`event_id`, `claimed_by`).
- **Row-level security:** group members read an event's things through `is_group_member`. Nobody writes the table directly; every change goes through the functions.
- **Server functions** (security definer): `add_slot`, `claim_slot` (claiming the thing you already hold succeeds and changes nothing), `unclaim_slot`, `remove_slot` (the host removing a friend's claim queues `slot_removed` with the label).
- **Triggers:** `check_slot_count` (30 per event), `clear_slots_on_cancel` (cancelling deletes the list, beside the chat), `release_claims_on_leave` (on `memberships.left_at`: leaving, being removed or deleting your account frees your claim; the things you added stay).
- **`app_config`:** `slot_label_max_length` 40, `slots_max_per_event` 30.
- **Errors:** RD039 `bring_list_off`, RD040 `slot_not_found`, RD041 `slot_taken`, RD042 `already_claimed`, RD043 `not_your_slot`, RD044 `too_many_slots`. Next free: RD045. A cancelled event is RD015, as before.
- **Tests:** `bring_list_access_test.sql` (38) and `bring_list_flow_test.sql` (50), with the seven test people, a non-member and the signed-out caller. Four older tests follow the new signatures and names, with no assertion loosened: `crew_access_test`, `events_access_test`, `events_finish_access_test`, `update_event_test`.
- **`send-push`:** `words.ts` gains `slot_removed`, `push_words.json` is regenerated, and `words_test.ts` and `prefs_test.ts` gain one test each.
- **On live since Dec 4:** Caleb pushed the migration and redeployed `send-push` (version 4). The live migration list ends with `20261203052538_create_bring_list`.

## Decisions made along the way

Approved by Caleb before the build (Dec 3):

1. **The host claims like anyone else.** The order is the same for everyone: yours, then open, then claimed. The host board's order is a drawing slip.
2. **Add turns into the field in place.** Return adds and the field stays open; an empty return closes it.
3. **Your own open things get the ×.**
4. **Removing a friend's claim asks first** on `showAppConfirmSheet` (no board). Every other removal happens at once.
5. **Switching the list off keeps the things,** hidden.
6. **`slot_removed` always sends.** It has no switch in Settings.
7. **40 characters per thing, 30 per list.** Add hides at 30.
8. **Anyone in the group can claim, whatever their RSVP.** Changes are refused on a cancelled event.

Made while building, each for Caleb to keep or change:

9. **Claiming the thing you already hold succeeds and changes nothing,** so a retry after a lost answer is safe.
10. **"Too many" has its own code,** RD044.
11. **RD043 covers a refused Undo and a refused remove.** Undo on an open thing is refused.
12. **Claims are freed when someone leaves,** is removed or deletes their account, by one trigger on `memberships.left_at`. The things they added stay.
13. **With the list switched off, Undo and remove still work;** add and claim are refused.
14. **The next repeat copies the switch but no things.** `create_poll` leaves it off.
15. **The push words:** the title is the event's title, the body "Jordan took Turkey off the bring list." The bell row reads "{name} took {label} off the bring list for {title}." with no day, and a row missing its label is left out.
16. **The card shows the first two tiles in the screen's order.** `MvpEvent` draws claimed first, the same slip as decision 1. Claim and Undo work on the card; "Nothing yet" when empty.
17. **The card's bottom padding is `space4`,** from the shared section card; the board draws `space3`. Its header wraps under at large text.
18. **A tile is one screen-reader node,** "Turkey, Jordan", not a list item.
19. **The × is a copy of `AppLinkTile`'s private badge,** token for token.
20. **"Claimed it first" and the other list-changed problems are plain toasts;** only refused and unreachable get Retry, as on Santa.
21. **"You're bringing {label}." keeps the label as typed.** The board lowercases it.
22. **The foot under your claim says "Undo yours if you'd rather bring something else."** The board names one of the open things.
23. **On an empty list the field shows without taking focus.**
24. **The remove sheet says "Whoever claimed it will be told."** when the claimer has left the group.
25. **A list that's off, a cancelled event or one not found shows a way-back page** (six new strings).
26. **The empty state is built in the feature,** not the shared `EmptyState`: the board puts its foot outside it, in footnote.
27. **The Add field wraps** rather than staying one line.
28. **Your face "pops" as a circle opening around a full-size face,** so an initial never changes size (rule 6, against the board's scale).
29. **Claim and Undo keep a `tapMin` target,** so a tile can be taller than `date-tile-lg`.
30. **The card sits before the Secret Santa card,** and the past-event page doesn't show it.
31. **The form's skeleton holds a Bring list row.**
32. **The cancel sheet mentions the bring list** even when the event's list is off.
33. **`Event.bringListOn` defaults to false** when a row doesn't carry it.

## Names added or changed

- **Table** (in `docs/names.json`): `slots`.
- **Server functions:** `add_slot`, `claim_slot`, `unclaim_slot`, `remove_slot`, `check_slot_count`, `clear_slots_on_cancel`, `release_claims_on_leave`.
- **Notification kind:** `slot_removed` (`PushKind.slotRemoved`).
- **Column:** `events.bring_list_on`.
- **Routes:** `AppRoutes.bringOn`, `bringSegment`, `bringPattern`.
- **No renames.**

## Known bugs and rough edges

- **The Deno tests never ran,** now including `slot_removed`'s two. Deno isn't installed here or in CI.
- **A real push hasn't been sent** for `slot_removed`, though `send-push` version 4 on live has its words.
- **The remove sheet's "claimer left" words hardly ever show:** claims are freed when someone leaves (decision 12), so it needs a list that's out of date on screen.
- **The × is a copy** of `AppLinkTile`'s private badge (decision 19). A `/prune` candidate: make one shared badge.
- **Fixed during the sprint:**
  - two builders both added four bring strings, and git merged them into duplicate keys without a conflict (563d377);
  - the face pop scaled the initial; it now opens as a circle (5d97393).
- **The local data:** the database tests need a `supabase db reset --local` after the local-stack tests, which leave test people behind. On Dec 4 the local database was seeded by hand for the simulator: the seven people in The Usuals, Jordan owning it, and Friendsgiving with six things, Cranberry sauce held by Alex.

## Done-when checks

| Done when | How it was checked | Result |
| --- | --- | --- |
| Two phones claim the same thing at the same moment: one gets it, and the other is told it's taken | `bring_list_flow_test.sql`; `bring_controller_test.dart`; local-stack line 1 (two signed-in clients claim at once, six rounds, always one winner and one RD041) | Passed. **Phones not run** (phone steps part 1) |
| A second claim by the same person on the same event is refused by the server | `bring_list_flow_test.sql` (RD042 and the unique index); local-stack line 2 | Passed. **Phones not run** (part 2) |
| The person who added an unclaimed thing can remove it. Only the host can remove a claimed one, and that friend gets the push | `bring_list_access_test.sql`, `bring_list_flow_test.sql`; `bring_screen_test.dart`; local-stack line 3 (the remove rules and the `slot_removed` row) | Passed. **A real push and the Deno tests not run** (part 3) |
| A claim made on one phone shows on another after a pull down | local-stack line 4 (a claim seen by a second client after a reload); `bring_screen_test.dart` (the pull down) | Passed. **Phones not run** (part 4) |

## Checks, Dec 3 and 4

- **Database:** `supabase test db` after a reset: 67 files, 2,860 tests pass. `db lint` clean. `/rls-audit`: all six checks pass.
- **Local stack:** `bring_list_local_stack_test.dart`: 6 passed (the race, the second claim, remove rules with the push row, a claim seen after a reload, a cancel empties the list, an off list refuses add).
- **Flutter:** 4,749 passed, 22 skipped.
- **Checks:** `flutter analyze` and `scripts/check_all.py` clean.
- **Design checks:** a reviewer per screen. No must-fix; the should-fixes applied (5d97393), and the rest recorded as decisions 17, 21 and 22.
- **The simulator (Dec 4):** the card, the list, Undo and Claim as Alex, saved to the server.
- **Live (Dec 4):** the migration applied and `send-push` version 4, checked through the Supabase connector.
- **Not run:** real phones, a real push, the Deno tests. The steps are in `docs/sprints/sprint-12-phone-steps.md`.

## Where the next sprint picks up

Sprint 13 · Getting in, finished (no new tables, Motions 1 and 2). It needs the domain first.

1. **The domain and its two files,** so a link opens the app on iPhone and Android, and Invite to group gains the link and the QR beside the code.
2. **Opening an invite link:** Join with the app installed, a new friend making an account on the way, the expired and already-a-member states, and the web invite page for a phone without the app.
3. **Sign in with Apple** as Welcome's third button, the email's link beside the code, and Copy invite link in an event's More menu.
