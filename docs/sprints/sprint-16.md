# Sprint 16 · Multiple groups

Dates: Dec 6 to . Status: in progress.

Branch `sprint-16/multiple-groups`, cut from `dev`; its pull request goes into `dev`.

## What was built

To be written at hand-off.

## What was left out, and why

- One-offs in the selector (Sprint 17) and the Events tab's Traditions choice (Sprint 19): the entry's "Not yet" line.

## Schema changes

To be written at hand-off.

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
4. **Nothing goes to the live Supabase project** (Caleb, Dec 6). No migration, edge function or secret goes to the live project until there is a dev Supabase project for v2. The live project is for App Store users only. Until then, this sprint's migration and the `send-push` change run on the local stack only.
5. **No Settings tab** (Caleb, Dec 7). The app keeps its four tabs and the profile circle, and settings stay in the profile. The set 1 boards still draw a fifth Settings tab with no profile circle; the plan wasn't updated, and the boards are wrong on this. So:
   - **Mute this group** goes in Manage group beside Leave, reached as today from Crew's settings button and from your profile;
   - **Your groups** is a row in your profile. It opens a list. Tapping a group pushes that group's Manage group over the list without switching groups (Caleb, Dec 7: switching first flashed Home), and Back returns to the list. Leaving a group from there also goes back to the list.
   - **Group tiles** take one tint everywhere: the group's place among your groups, oldest joined first, in lavender, sunny, mint and coral tints. That holds in the selector, Your groups, the Crew card, Home's group card and Manage group's header. Before, Manage and Crew always showed lavender.
6. **One avatar colour in every group** (Caleb, Dec 7). Until now an avatar's colour came from the person's place in their group's join order, so it changed from group to group. Now `AvatarColor.forPerson` picks it once from the account id, so the colour is the same everywhere. Two people in one group can now share a colour, since there are five. A profile photo was already the same in every group. Invite previews still give their unnamed faces colours in rotation.
   - **Fifteen colours** (Caleb, Dec 7, design commit cd7963c): sky, rose, lime, peach, berry, ocean, pine, cocoa, slate and butter joined the five. The theme was regenerated from `design/tokens.json`, `AvatarColor` has all fifteen, the contrast test checks the ten new pairs, and a test shows an id can reach each of the fifteen. Invite previews still rotate through the first five.
7. **Money is per group.** The Money tab and Home's balances show the selected group only, and settling up settles that group's costs, as the board and "every tab shows only that group" say.

## Names added or changed

To be written at hand-off.

## Known bugs and rough edges

## Done-when checks

## Where the next sprint picks up
