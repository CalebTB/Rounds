# Sprint 16 · Multiple groups

Dates: Dec 6 to Dec 7. Status: built and merged into `dev` (PR 46, Dec 8), waiting on Caleb's phone steps. Caleb marks it done, then tags `sprint-16` with the "Tag a sprint" workflow.

Branch `sprint-16/multiple-groups`, cut from `dev`. Its pull request went into `dev`, and all 12 CI checks passed. The hand-off is on `sprint-16/handoff`.

## What was built

From set 1 of `docs/plan/v2-screen-build-notes.md` and the Sprint 16 boards in `design/INDEX.md`, with Caleb's changes in the decisions below.

- **Several groups for one person.** Starting or joining adds a group and keeps the others. The selected group is kept on the phone (`last_group:<person>`) and comes back when the app reopens. Switching sends every tab back to its root for the new group (`GroupSwitchReset`), so nothing of the old group stays on any stack. Core: `lib/core/setup/`, `lib/core/navigation/group_landing.dart`, `group_switch_reset.dart`, `group_switch_motion.dart`, and `lib/features/groups/`.
- **The group selector** (`V2SelectorHome`, `V2SelectorOpen`). The pill sits in the top bar on every tab when someone has two or more groups; one group keeps the wordmark. The menu shows each group's tile, what's next and a waiting count, ticks the current one, and ends with Start or join a group. In `lib/features/groups/selector/`.
- **Motion 18 · Group switcher** (`design/motion/MotionGroupsV2.dc.html`). It plays on every switch: from the selector, Your groups, the bell or a push. A switch that lands on a page shows the tab first, then slides the page in. Reduce Motion gets the crossfade.
- **Home's loading, offline and couldn't-load states** with the selector (`V2HomeLoading`, `V2HomeOffline`, `V2HomeError`). Offline, the menu opens with the last saved list.
- **Events, Crew and Money** with the selector above their titles (`V2TabEvents`, `V2TabCrew`, `V2TabMoney`). Money and Home's balances are per group, and so are new date polls.
- **Notifications across groups** (`V2Inbox`). One list, each row naming its group. Tapping a row, or a push, switches to that group and opens what it is about.
- **Start or join another group** (`V2GroupAdd`), from the bottom of the selector, with Cancel. You land in the new group.
- **An invite link opened while in a group** (`V2InviteJoin`): "Join {group}?" adds it and keeps the others.
- **8-character invite codes**, shown as two groups of four. A 6-character code still joins until it expires.
- **Mute this group**, in Manage group above Leave (decision 5), for owners and members.
- **Your profile** reads "In N groups" and has a Your groups row (`V2You`). **Your groups** (`V2YouGroups`) lists each group, and tapping one pushes its Manage group without switching.
- **One avatar colour per person**, out of fifteen, and **one tint per group tile** (decisions 5 and 6).
- **The test people's cases** in `supabase/seeds/cases.sql`, loaded by `scripts/seed_cases.sh`: Casey brand new, Riley a profile and no group, Taylor alone in a group, Jordan one group, Alex two, Morgan an unused invite, Sam three busy groups. Five crew-only people (Priya, Marcus, Dana, Leo, Nina) fill the groups.

## What was left out, and why

- One-offs in the selector (Sprint 17) and the Events tab's Traditions choice (Sprint 19): the entry's "Not yet" line.

## Schema changes

- **`20261207053516_multiple_groups.sql`**
  - drops `memberships_one_active_group_per_person`;
  - adds `memberships.muted` and `notifications.group_id` (with its backfill and index), and changes the notification read policy to the owner while a member of its group;
  - adds `my_groups()` and `set_group_muted(target_group_id, mute)`;
  - adds group overloads of `money_balances`, `money_activity`, `balance_items`, `mark_paid`, `undo_mark_paid`, `send_balance_nudge` and `create_poll`, each taking `target_group_id`, with the v1 versions kept;
  - replaces `start_group`, `join_group`, `new_invite_code` (8 characters) and `notify_people` (gains `target_group_id`);
  - lets the invite code check accept 6 or 8 characters.
- **`20261207060311_private_group_mute.sql`**: other members can't read `memberships.muted`. Realtime on `memberships` still delivers, checked on the local stack.
- **`send-push`**: skips muted groups (a birthday only when every shared group is muted), and the payload carries `group_id`.
- **Where they are:** on the local stack, and on staging (`staging-dev`), which the merge into `dev` applied (its migration list, Dec 7). Not on live. Whether `send-push`'s new version reached staging wasn't checked.

## The contract

Set before the builders start, so the schema, the app and the tests use the same names.

### Server

The v1 app on the live project keeps working when this migration is pushed: every v1 function keeps its signature and behaviour, and the group-scoped ones are new overloads beside them. A v1 app that joins a second group shows the first, as it always has.

- **Several groups.** The unique index `memberships_one_active_group_per_person` goes. `start_group` and `join_group` no longer raise RD003: starting or joining adds a group and keeps the others. `join_group` with a code for a group you're already in returns that group's id. Wrong codes count against everyone, not only people in no group.
- **`memberships.muted`** (boolean, not null, default false). `set_group_muted(target_group_id uuid, mute boolean)`: the caller's own active membership only.
- **`notifications.group_id`** (uuid, references `groups`). Set by `notify_people` and backfilled:
  - the event's group, for a row with an event;
  - the group passed in, for `balance_paid` and `balance_nudge`;
  - for `birthday`, the oldest active group the recipient shares with the birthday person, by the recipient's `joined_at` (Caleb, Dec 6). One row per person per birthday, as now.
- **Reading a notification:** its owner, while an active member of its group.
- **Muted pushes.** `send-push` skips a row whose group the recipient has muted. A `birthday` row is skipped only when the recipient has muted every group they share with the birthday person (Caleb, Dec 6). The bell still gets every row. The push payload gains `group_id`.
- **`my_groups()`**: one row per active group of the caller, oldest joined first: `group_id`, `name`, `photo_path`, `role`, `muted`, `joined_at`, `member_count`, `owner_name`, `next_event_id`, `next_event_title`, `next_event_starts_at`, `next_event_starts_on`, `waiting_count`. `waiting_count` is upcoming events with no answer from the caller plus open date polls the caller hasn't voted in, in that group.
- **Money, per group:** `money_balances(target_group_id)`, `money_activity(target_group_id)`, `balance_items(person_id, target_group_id)`, `mark_paid(person_id, direction, target_group_id)`, `undo_mark_paid(..., target_group_id)`, `send_balance_nudge(person_id, target_group_id)`. Each reads and settles only that group's costs. The no-group versions stay for v1.
- **`create_poll`** gains a `target_group_id` overload. The v1 one stays.
- **Invite codes:** `new_invite_code()` makes 8 characters from the same alphabet. The code check allows 6 or 8, so a 6-character code works until it expires. `join_group` already drops spaces and hyphens.
- **Unchanged:** `leave_group`, `delete_account` and `calendar_feed` already work across groups.

### Test people's cases

Loaded by `scripts/seed_cases.sh` after `supabase db reset --local`, from `supabase/seeds/cases.sql`. They are kept out of `seed.sql`, so `supabase test db` keeps running on the plain seed. Nothing is seeded on live.

| Person | Case |
| --- | --- |
| Casey | Brand new, no profile |
| Riley | A profile, no group |
| Taylor | Alone in a group |
| Jordan | One group, a few events |
| Alex | Two groups |
| Morgan | An unused invite link, no group |
| Sam | Three groups, owns one, a full crew and a long history |

## Decisions made along the way

1. **A birthday notification's group** is the oldest group the recipient shares with the birthday person. Its push stops only when every shared group is muted (Caleb, Dec 6).
2. **v1 keeps working on live.** The group-scoped functions are new overloads, and the v1 ones are kept, so pushing the migration to live doesn't break the App Store build.
3. **The test people's cases load from their own script.** `supabase test db` needs the plain seed, so `seed.sql` stays as it is.
4. **Nothing goes to the live Supabase project** (Caleb, Dec 6). No migration, edge function or secret goes to the live project until there is a dev Supabase project for v2. The live project is for App Store users only. Until then, this sprint's migration and the `send-push` change run on the local stack only. Staging (`staging-dev`, Supabase branch following `dev`) arrived on Dec 7 with PR 45, so merging PR 46 applied both migrations there. Live still has neither, and gets them only with a release into `main`.
5. **No Settings tab** (Caleb, Dec 7). The app keeps its four tabs and the profile circle, and settings stay in the profile. The set 1 boards still draw a fifth Settings tab with no profile circle; the plan wasn't updated, and the boards are wrong on this. So:
   - **Mute this group** goes in Manage group beside Leave, reached as today from Crew's settings button and from your profile;
   - **Your groups** is a row in your profile. It opens a list. Tapping a group pushes that group's Manage group over the list without switching groups (Caleb, Dec 7: switching first flashed Home), and Back returns to the list. Leaving a group from there also goes back to the list.
   - **Group tiles** take one tint everywhere: the group's place among your groups, oldest joined first, in lavender, sunny, mint and coral tints. That holds in the selector, Your groups, the Crew card, Home's group card and Manage group's header. Before, Manage and Crew always showed lavender.
6. **One avatar colour in every group** (Caleb, Dec 7). Until now an avatar's colour came from the person's place in their group's join order, so it changed from group to group. Now `AvatarColor.forPerson` picks it once from the account id, so the colour is the same everywhere. Two people in one group can now share a colour, since there are five. A profile photo was already the same in every group. Invite previews still give their unnamed faces colours in rotation.
   - **Fifteen colours** (Caleb, Dec 7, design commit cd7963c): sky, rose, lime, peach, berry, ocean, pine, cocoa, slate and butter joined the five. The theme was regenerated from `design/tokens.json`, `AvatarColor` has all fifteen, the contrast test checks the ten new pairs, and a test shows an id can reach each of the fifteen. Invite previews still rotate through the first five.
7. **Money is per group.** The Money tab and Home's balances show the selected group only, and settling up settles that group's costs, as the board and "every tab shows only that group" say.
8. **Every switch plays Motion 18's arrival** (Caleb, Dec 7), not only the selector's. A switch that lands on a page shows the tab's root first, then slides the page in (`GroupSwitchReset`).
9. **The bell's Reply and Vote work for any group.** `InboxRepository.unanswered` stays across all groups, as the bell is one list.
10. **The waiting count leaves out what you host,** and mute is private: other members can't read who muted a group.
11. **CI starts only the Supabase services the database tests use** (Dec 7). Pulling every image hit the registry's rate limit on PR 46.
12. **Smaller fixes:** the selftest skips worktrees, since it had filled the disk; and `seed_cases.sh` reads only the local `project_id`, now that `config.toml` has a staging remote.

## Names added or changed

- **Server functions:** `my_groups` and `set_group_muted`, in `docs/names.json`. The money and poll functions gained overloads under their existing names.
- **Routes:** `AppRoutes.groupAdd` (Start or join another group) and `AppRoutes.youGroupsOn` / `youGroupManageOn` (Your groups and a group's settings over it).
- **No new table, tab or screen name.** A fifth tab was added and taken out again in this sprint (decision 5).

## Known bugs and rough edges

- **Two people in one group can share an avatar colour,** since a colour comes from the account id, out of fifteen (decision 6). Sam and Priya were both mint before the list grew to fifteen.
- **Most people's colour changed once,** when the list grew from five to fifteen, as the plan says.
- **In the profile, the selected group's row and Your groups share the crew icon.**
- **Text wraps rather than cutting off** in the selector's rows and Your groups at large sizes, where the boards cut to one line.
- **`supabase/seeds/cases_test.sql` isn't in CI.** It runs with `scripts/seed_cases.sh --check`, and passes only on a freshly reset database.
- **Dead code for `/prune`:** the RD003 paths (`CodeProblem.alreadyInGroup`, `GroupNameProblem.alreadyInGroup`, their strings and `_inAGroupAfterAll`), `CrewRepository.myGroupId`, and the v1 money and poll functions once v2 is the only app.
- **Bell rows from another group** may show an initial without the person's colour while that group's crew isn't loaded.
- **The phone steps say "local stack only"** (decision 4). Staging now has the migrations, but not the test people's cases.

## Done-when checks

Tests are in `test/done_when/sprint16_done_when_test.dart` (14, pass) and the server tests named below. The phone steps are in `docs/sprints/sprint-16-phone-steps.md`, and none has been run on a real phone yet.

| # | Done when | Checked by | Result |
| --- | --- | --- | --- |
| 1 | Two groups, switching, every tab shows only that group | Done-when test; simulator, Dec 7 (Home and Money for Roommates, The Usuals, Work Friends) | Passed in tests and simulator; phone not run |
| 2 | Reopening comes back to the last group | Done-when test; simulator relaunch, Dec 7 | Passed in tests and simulator; phone not run |
| 3 | One group: wordmark, no selector | Done-when test | Passed in tests; phone not run |
| 4 | Muting one group stops its pushes only | `notifications_group_test.sql`, send-push tests (99) | Passed in tests; phone not run |
| 5 | A push for another group opens it | Done-when test; bell row tap on the simulator, Dec 7 | Passed in tests; a real push not run |
| 6 | An invite link for a second group adds it | Done-when test | Passed in tests; phone not run |
| 7 | Leaving one group leaves the others | Done-when test, Your groups tests | Passed in tests; phone not run |
| 8 | A member reads nothing of another group | `group_isolation_test.sql`, `multiple_groups_test.sql`, the access audit (no must-fix) | Passed |
| 9 | 8-character codes; a 6-character one still joins | `invite_code_length_test.sql`, Done-when test | Passed in tests; phone not run |
| 10 | Each test person shows their case | `scripts/seed_cases.sh --check` (18); Sam on the simulator | Passed for the script and Sam; the other six not signed in on a phone |

Also at merge: `flutter analyze` clean; CI's 12 checks passed on PR 46 (the full Flutter suite in 8 parts, the database tests, the checks); locally 79 database files with 3,189 tests passed and `selftest.py` was 103 of 103.

## Where the next sprint picks up

1. **Caleb's phone steps** for Sprint 16 (`docs/sprints/sprint-16-phone-steps.md`), then marking it done and running "Tag a sprint" with `16`.
2. **Sprint 17 · One-off events and guests**, on `sprint-17/<topic>` cut from `dev`. First decide where a one-off's settings go (its boards draw a Settings tab, which decision 5 rules out), then the migration with the guest and link tables.
3. **The `/prune` list above**, when Caleb wants it.
