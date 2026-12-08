# Sprint 16.5 · Circles

Dates: Dec 7 to . Status: in progress.

Branch `sprint-16.5/circles`, cut from `dev`; its pull request goes into `dev`. Built from the 16.5 entry in `docs/sprints/v1.5-entries-draft.md` until the Sprint Plan copy has it (Caleb, Dec 7).

## What was built

To be written at hand-off.

## What was left out, and why

- Carpools (Sprint 24), the guest rows of Who's it for (Sprint 17), a circle that spans groups, a date poll for a circle, and changing who an event is for after it's sent: the entry's "Not yet" line.
- The circle boards' fifth Settings tab: there is no Settings tab (Sprint 16, decision 5).

## Schema changes

To be written at hand-off.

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

## Names added or changed

## Known bugs and rough edges

## Done-when checks

## Where the next sprint picks up
