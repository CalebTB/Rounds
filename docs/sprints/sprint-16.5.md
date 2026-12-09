# Sprint 16.5 · Circles

Dates: Dec 7 to Dec 8. Status: built, waiting on Caleb's phone steps. In progress until he marks it done.

Branch `sprint-16.5/circles`, cut from `dev`; its pull request goes into `dev`. Built from the 16.5 entry in `docs/sprints/v1.5-entries-draft.md` until the Sprint Plan copy has it (Caleb, Dec 7).

## What was built

On `sprint-16.5/circles`, from the five circle boards of set 8 (`design/INDEX.md`, under Sprint 24). The server came first, then two builders worked in parallel from the contract commit (`2f1965f`), and their work was merged (`b0cd35d`).

**The server** (`f517418`, `4a65b11`)
- Circles and who's in them, with one event access check: `can_see_event`. Every event policy and every server function that checked the event's group now calls it, so a circle's event, chat, bring list, costs, Secret Santa, date polls, reminders, bell rows and calendar feed reach only its people.
- `notify_people` cuts who's told to `event_audience`.
- `send-push` checks again at send time, so a push queued before someone was taken out of a circle doesn't reach them.
- Taking someone out of a circle deletes their RSVPs, slot claims and reminders on its upcoming events. Leaving the group, being removed, or deleting the account takes them out of all its circles. When the creator goes, the person in it longest takes over; a circle left empty is marked deleted.
- Costs on a circle event split only among its people.
- The test people's cases: Sam started Climbers with Alex and Priya in The Usuals, with its event Climbing gym. Jordan is in no circle.

**The Crew side** (`cdf13c0`)
- **Crew tab, with circles** (`V2CircleCrew`): a Circles section between Birthdays and Members, two tiles per row, each with its name, how many people and their faces, then the New circle tile. You see only your circles.
- **A circle** (`V2Circle`), pushed inside the Crew tab with Crew as its back: "A circle in The Usuals. Only the 3 people in it can see it.", In this circle as two-per-row tiles with "Started it" under its creator, Coming up, and New event for the circle. Edit shows for its creator only. Its events open inside the Crew tab.
- **New circle and Edit circle** (`V2CircleNew`): full screen, Cancel and the action, as Create event is. A name, Who's in from the group's other members as white cards, two per row, and the line saying the rest of the group isn't told. Edit opens filled in and ends with Delete circle.
- **Delete circle**: a confirm sheet, then back to Crew.

**The event side** (`c0f1dba`)
- **Who's it for, with circles** (`V2CircleWho`): a row at the top of New event, opening a sheet with the group (the default) and each of your circles, each with its round mark. The guest rows wait for Sprint 17.
- **New event, for a circle** (`V2CircleCreate`): picking a circle, or tapping New event for one, sets the row and makes the button "Send to Climbers".
- **Costs:** on a circle's event, the split lists only the circle's people.

**On Dec 8, after the review:** New circle's people were plain rows with no card. They are now white cards as the board draws them, with a plum edge and a tick once picked (`0175da3`; Caleb asked, on the simulator).

## What was left out, and why

- Carpools (Sprint 24), the guest rows of Who's it for (Sprint 17), a circle that spans groups, a date poll for a circle, and changing who an event is for after it's sent: the entry's "Not yet" line.
- The circle boards' fifth Settings tab: there is no Settings tab (Sprint 16, decision 5).

## Schema changes

**`20261208055636_circles`**
- **New tables:** `circles` and `circle_members`. Each has row-level security, policies and its tests in `supabase/tests/circles_test.sql` (91 tests).
- **`events` gains `circle_id`:** null for the whole group, set only at creation. The `events_keep_circle` trigger refuses a change.
- **New functions:**
  - `is_circle_member` and `can_see_event`, the access helpers;
  - `event_audience`;
  - `check_event_circle`;
  - `create_circle`, `update_circle`, `delete_circle` and `group_circles`;
  - the triggers `follow_circle_members` and `leave_circles`.
- **Changed:**
  - `create_event` is re-made with `event_circle_id uuid default null` last.
  - `add_expense`, `update_expense` and `share_expense` refuse a split with someone outside the circle (RD048).
  - Every event-scoped policy and function now uses `can_see_event`.
  - `notify_people` reaches `event_audience` only.
- **`app_config`** gains `circle_name_max_length` = 40.
- **Error codes:** RD048 `not_in_circle`, RD049 `circle_not_found`, RD050 `circle_needs_people`, RD051 `not_circle_creator`. The next free code is RD052.
- **Tests updated to match:**
  - `bring_list_access_test`, `update_event_test`, `events_access_test`, `crew_access_test`, `date_polls_access_test` and `secret_santa_access_test`;
  - the cases in `supabase/seeds/cases.sql` and `cases_test.sql`.

The migration is not on staging or live. Merging into `dev` takes it to staging.

## The contract

Set before the builders start, so the schema, the app and the tests use the same names.

### Server

- **`circles`**: `id`, `group_id` (references `groups`, cascade on group delete), `name` (the same text rules as a group's name, its limit in `app_config`), `creator_id` (who edits it; references `profiles`), `created_at`, `deleted_at` (null while it exists). A circle is never hard-deleted while its group exists, so its events keep their audience.
- **`circle_members`**: `circle_id`, `user_id`, `added_at`; primary key on both. The creator is always a row.
- **`events.circle_id`**: null for the whole group. Set only when the event is made, never changed after.
- **`can_see_event(event_id uuid) returns boolean`**: the one event access check. An active member of the event's group, and, when the event has a circle, in `circle_members` for it. Every policy and server function that today checks the event's group uses it instead.
- **`event_audience(event_id uuid) returns setof uuid`**: who an event reaches, for pushes, the bell, reminders and the calendar feed. The group's active members, cut to the circle's people when it has one.
- **`create_circle(target_group_id uuid, circle_name text, people uuid[]) returns uuid`**: the caller is added and becomes the creator. Everyone in `people` must be an active member of the group.
- **`update_circle(target_circle_id uuid, circle_name text, people uuid[])`**: creator only. Replaces the name and who's in; the creator stays in.
- **`delete_circle(target_circle_id uuid)`**: creator only. Sets `deleted_at`. Its events stay, seen only by the people still in `circle_members`.
- **`group_circles(target_group_id uuid)`**: the caller's circles in that group that aren't deleted: `id`, `name`, `creator_id`, `member_count`, `member_ids` (oldest first), for the Crew tab's tiles and the Who's it for sheet.
- **`create_event`** gains `event_circle_id uuid default null`. The caller must be in that circle, and it must be in the event's group and not deleted.
- **Costs**: on a circle event, everyone in a split must be in the circle (`add_expense`, `update_expense`, `share_expense`). The money read functions stay as they are: they work on the caller's own shares, so someone taken out of a circle still sees and settles what they owe.
- **Leaving or being removed from a group**, and deleting an account, take the person out of that group's circles. When the creator goes, the person in the circle longest (earliest `added_at`) becomes its creator. A circle left with nobody is marked deleted.

### App

- **`lib/features/circles/`** (written first, shared by both builders): `Circle` (`id`, `name`, `creatorId`, `memberIds` oldest first, `memberCount`, `isCreator`), `CircleFailure` / `CircleProblem`, `CirclesRepository` (`groupCircles`, `create`, `update`, `delete`), `SupabaseCirclesRepository`, and `circlesRepositoryProvider` and `groupCirclesProvider(groupId)` in `circles_providers.dart`.
- **`Event.circleId`**: null for the whole group. Read from `events.circle_id`, kept in saved plans. `EventsRepository.create` takes `circleId`. A circle that's gone reads as `EventsProblem.notFound`.
- **Routes:**
  - `AppRoutes.crewCircle(circleId)`: a circle, pushed inside the Crew tab, back reads Crew.
  - `AppRoutes.newCircle` and `AppRoutes.editCircle(circleId)`: full screen, outside the tabs, Cancel and the action, as Create event is.
  - `AppRoutes.newEventFor(circleId)`: New event with the circle already picked, as `newEvent` with `?circle=`.
- **Strings:** the crew side's keys start `circle`, the form side's `whosItFor`.
- **Who builds what:** the Crew side (Circles on the Crew tab, a circle, New and Edit circle, deleting one) and the event side (Who's it for on New event, New event for a circle, the cost split cut to the circle) are built in parallel from this commit, then merged.

### Decisions (Caleb, Dec 7)

1. When whoever started a circle leaves the group, the person in it the longest takes over editing it.
2. Costs on a circle event stay inside the circle: only its people can be in the split, and only they read the cost.
3. Whoever started a circle can delete it. Its events stay, still seen only by the people who were in it.

## Decisions made along the way

1. **The spec's Data model gains two rows, and `events` gains `circle_id?`** (Caleb, Dec 8). Caleb added them to the copy in `docs/spec/` and to the source spec doc. The rows:

   | `circles` | `id`, `group_id`, `name`, `creator_id`, `created_at`, `deleted_at?` | A smaller set of people inside one group (Sprint 16.5). Read only by the people in it. Its creator edits or deletes it; deleting sets `deleted_at` and keeps its events, still seen only by its people. When the creator leaves the group, the person in it longest becomes creator. |
   | `circle_members` | `circle_id`, `user_id`, `added_at` | Who's in a circle; the creator always is. An event with `events.circle_id` set is seen only by these people, and its costs can only be split among them. Leaving the group removes the rows. |

2. **The `events` policies spell the check out on the row's own columns** rather than calling `can_see_event(id)`. An insert that returns the new row couldn't see it through the helper. The rule is the same.
3. **Who's it for shows only when you're in at least one circle, and not on Edit.** "Changing who an event is for after it's sent" is on the entry's "Not yet" line.
4. **Circle marks in Who's it for are tinted mint, sunny, coral and lavender in turn**, by the circle's place in your list, as group tiles are.
5. **A circle's events open inside the Crew tab**, so back returns to the circle. The Crew tab gained the event's sub-routes.
6. **The Crew tile has no round mark.** The entry says the tiles have one, but `V2CircleCrew` draws a name, a count and faces, and the board wins on look. The round mark is in the Who's it for sheet.
7. **Three states no board draws** were built in the style of their neighbours. Each waits on Caleb's yes:
   - the Delete circle row at the end of Edit, and its confirm sheet;
   - "Nothing planned for this circle yet." under Coming up;
   - a circle that's gone or was taken from you: a short screen with Back to Crew.
8. **New circle's people are white cards** (Caleb, Dec 8), as `V2CircleNew` draws them: `surface` with the `outline` edge, and a `plum` edge with a tick once picked. The shared person tile gained a `card` look for it. The Secret Santa pair picker and Transfer ownership keep their plum tiles, as their boards draw.
9. **A report of a message in a circle's chat still goes to the group's owner**, even one outside the circle (`resolve_report`). Recommended to keep, so someone always handles it. Caleb hasn't said.
## Names added or changed

All in `docs/names.json`:
- **Tables:** `circles`, `circle_members`.
- **Server functions:**
  - `is_circle_member`, `can_see_event`, `event_audience` and `check_event_circle`;
  - `create_circle`, `update_circle`, `delete_circle` and `group_circles`;
  - `follow_circle_members` and `leave_circles`.

**In the app:**
- the `lib/features/circles/` feature;
- the routes `AppRoutes.crewCircle`, `newCircle`, `editCircle` and `newEventFor` (New event with `?circle=`);
- `Event.circleId`;
- the `circle*` and `whosItFor*` strings;
- `card` on `AppPickTile` and `AppPersonTile`, with `TileInk.card`.

Nothing was renamed.

## Known bugs and rough edges

- **The migration leaves 4 lint warnings.** An unused `event_group_id` is left in `draw_secret_santa`, `add_ss_exclusion`, `claim_slot` and `unclaim_slot`. Clearing them takes a new migration.
- **The circle name field doesn't stop at 40 characters.** `circle_name_max_length` isn't in the app's name limits, so the field doesn't count down. The server refuses a longer name, with "That name won't work."
- **"Do it again" on a circle's event opens New event set to the group**, not the circle.
- **The Crew skeleton holds one row of circle tiles**, whatever the count.
- **The access audit noted** that the helpers tell a caller whether an event id exists, though never what's in it. This is low risk, and nothing was changed.
- **The spec copy's `events` row** reads "`circle_id?`,`creator_id`", with no space between the two.
- **`supabase/functions/send-push/postgrest_store_test.ts:12`** has an older type error. Its tests run with `--no-check` and pass. CI doesn't run them.

## Done-when checks

From the 16.5 entry in `docs/sprints/v1.5-entries-draft.md`. The phone steps are in `docs/sprints/sprint-16.5-phone-steps.md`; none of them have been run on a phone.

1. **Someone makes a circle of three, and only those three see it on the Crew tab.** Passed in tests: `circles_done_when_test.dart`, `crew_circles_test.dart` and `circles_test.sql`. On the simulator against the local stack (Dec 8), Sam saw Climbers, and Caleb made a circle and saw it on Crew. Phone: not run.
2. **An event made for a circle reaches the people in it and nobody else: no row, no push, no bell item and nothing in the calendar feed for the rest of the group.**
   - Passed in tests: the rows, bell and feed in `circles_test.sql`, and the push in `send-push`'s `membership_test.ts` and `send_pending_test.ts`.
   - Phone: not run. It needs a second phone.
3. **Whoever started a circle renames it and changes who's in. Nobody else sees Edit.** Passed in tests: `circle_screen_test.dart`, `circle_form_test.dart` and `circles_test.sql`. Phone: not run.
4. **Someone taken out of a circle stops seeing its events.** Passed in tests: `circles_test.sql` and `circles_done_when_test.dart`. Phone: not run.
5. **Leaving the group takes you out of all its circles.** Passed in tests: `circles_test.sql`. Phone: not run.
6. **The access tests prove someone outside the circle can't read that event, its chat, its bring list, its costs or its Secret Santa.** Passed: `circles_test.sql` and the six updated access test files, 3,280 database tests in all. `/rls-audit` was clean.
7. **A cost on a circle event can only be split among the circle's people. It shows in their balances and nobody else's.** Passed in tests: `circle_split_test.dart`, and the refused splits and balances in `circles_test.sql`. Phone: not run.
8. **Someone taken out of a circle still sees and can settle a share they owe on its event.** Passed in tests: `circles_test.sql`. Phone: not run.
9. **Signing in as Sam, Alex and Jordan on the local stack shows their circle cases.**
   - Passed: `scripts/seed_cases.sh --check`.
   - On the simulator (Dec 8): Sam, seen. Alex and Jordan: not run.

**The checks** (Dec 8):
- `check_all` clean;
- `flutter analyze` clean;
- the full Flutter suite, 5,351 passed, before the white-card change;
- after it, the tile, circle, Santa host, manage, crew and settings tests, 369 passed;
- `supabase test db`, 3,280 passed;
- `send-push`, 103 passed.

`/design-check` found nothing that must be fixed. Its three "should fix" items are decision 7, plus the person-card style, fixed in decision 8.

## Where the next sprint picks up

1. **Caleb's phone steps** for 16.5, then the pull request into `dev`. Merging it takes the migration to staging.
2. **Sprint 16.6:** the Secret Santa question, coming back to the app after 30 minutes, the dark pass for what 1.5 ships, the push icon check, and the 1.5.0 release prep. Its entry is in `docs/sprints/v1.5-entries-draft.md`, until the Sprint Plan has it.
3. **Release 1.5.0:**
   - staging set up for phone steps;
   - the 16, 16.5 and 16.6 phone steps;
   - `/ship-check` and `/rls-audit`;
   - then "Release v1.5.0" from `dev` into `main`.
