# Nudges piece 1 · Nudges · the plan

**Approved by Caleb on Dec 14, 2026** ("Approve both as written" on the thread's card, 8:39 AM Central), together with its Decided list.

Written on Dec 13, 2026 (evening, Central), in the thread "Plan money and nudges sprints", from Sprint 22's entry in `docs/plan/sprint-plan.md`, set 6 in `docs/plan/v2-screen-build-notes.md` (approved Dec 6), the boards on the Events and RSVP canvas and in `design/`, and the repo on `dev` at `9f5a1fe` (Chat piece 1 merged, Chat piece 2 open as PR 93). Changes Caleb asked for:

- Dec 13: Nudges moves ahead of Sprints 18 to 20, because Chat piece 6 (suggestions, "3 haven't answered" with the host's Nudge) needs it, and Chat is finished all the way through before the website resumes.
- Dec 12: features ship in pieces with names instead of numbered sprints. Sprint 22 becomes the feature **Nudges**, and this is its only piece so far, `nudges-1`.

**Order (default, see Decided 1):** after `money-1` merges, beside Chat piece 4. Nothing in it needs Money, but both change the host's event page and the `events` table, and Chat piece 6 is the first thing that needs Nudges.

## The piece

**Goal:** the app does the awkward asking. The host sees one view of who hasn't answered, paid or claimed something, with one Nudge for all of them, and can let Rounds ask by itself. Anyone can turn nudges down for a group.

**Needs first:**

1. **Chat piece 2 (PR 93) merged into `dev`.** It adds the phone's app version to `device_tokens` (so new push kinds skip phones on 1.5), changes `send-push` and the notification kinds, and adds migrations up to `20261213230058`. This piece builds on all three.
2. **`money-1` merged into `dev`** (recommended, not required): its host Costs row and pay sheet sit on the same event page, and "Haven't paid" is most useful once splits come from the event. If Caleb wants speed instead, this piece can start right after PR 93; the file split below keeps the two apart.
3. The boards are already in `design/` (light and dark, approved Dec 6) and listed in `design/INDEX.md` under "Sprint 22 · Nudges". No Design commit is needed. The first part checks that the Events and RSVP canvas copies match `design/`; if one differs, it stops and says which.

**Screens** (Events and RSVP canvas; each with a `DarkV2…` twin):

- Event page, as the host: `V2NudgeEvent` (the "Waiting on 4" button; the Costs row on it is `money-1`'s)
- Who hasn't: `V2NudgeWho`
- Who hasn't, nudged today: `V2NudgeSent`
- Automatic nudges, turned on: `V2NudgeAuto`
- What a nudge says: `V2NudgePush` (push words, not a screen)
- Group Settings, nudges turned down: `V2NudgeDown`

The event page and Manage group have shipped, so their goldens win for everything these boards don't change (build rule 7). Every golden that changes is listed under "Look changes".

**Builds**

1. **The way in.** On the host's event page, in Who's coming, a "Waiting on 4" button, only for the host and only while someone is waiting. It opens Who hasn't (Motion 10).
2. **Who hasn't.** "Still waiting on 4 people. One push each, even for someone on two lists." Three lists of two-per-row tiles, each with its count: No answer yet ("Asked 5 days ago"), Haven't paid (the amount, shown only to the host on this screen), Bringing nothing yet ("Nothing claimed"). A list with nobody on it is left out. Web guests aren't listed: there is nowhere to send a push.
3. **Nudge all.** One button, "Nudge all 4", sends each person one push that covers every list they're on (Motion 32). It then reads "Nudged today" with "4 people got one push each. You can nudge again tomorrow." A second tap inside 24 hours sends nothing and says why. The single Nudge on the guest list and on Owed to you keep working as today.
4. **Automatic nudges.** A row on Who hasn't, "Automatic nudges · Off. Rounds can ask for you.", opens a sheet: switches for Answers, Payments and The bring list, and How often at most: Once a day, Every 2 days, Once a week. It is off until the host turns it on, for this event only. With it on the row reads "On. Answers and payments, every 2 days at most."
5. **How Rounds asks by itself.** Once an hour the server looks for automatic nudges due: at most at the host's pace, three times at most for each thing per person, answers and the bring list only until the event starts, payments until paid. They go out at 9 AM in the event's time zone. One push per person, even when several things are due.
6. **What a nudge says.** Polite, names the event, never an amount on the lock screen, as `V2NudgePush`: "Caleb is checking who's in. Are you going?", "Caleb sent a reminder about the groceries. Open Rounds to see your share.", "Cranberry sauce and rolls still need someone. Can you bring one?", "Caleb is checking in about your share and the bring list.", and an automatic one names nobody: "Friendsgiving is in 3 days. You haven't answered yet. Are you going?" Tapping one opens the event.
7. **Turning nudges down.** In the group's Settings tab, under Mute this group: "Nudges · Asks to answer, pay or bring something. Event reminders still come." Off means no nudges from that group, by hand or automatic; reminders, chat and everything else still come. A muted group sends none already. The host is never told who turned them down: their button still reads Nudged.
8. **Today's limit stays:** one nudge of a kind, for the same two people and event, every 24 hours at most.

**Tables:** no new ones. `nudges` gains the kind `bring` and an `automatic` mark. `events` gains its automatic-nudge choices (`auto_nudge_answers`, `auto_nudge_payments`, `auto_nudge_bring`, `auto_nudge_every_days`). `memberships` gains `nudges_off`, private like `muted`. New server functions `event_waiting`, `nudge_all`, `set_auto_nudges`, `set_group_nudges_off` and `send_auto_nudges` (pg_cron, hourly), and a push kind `event_nudge`, all added to `docs/names.json`. `app_config` gains `auto_nudge_max_count` (3) and `auto_nudge_hour` (9).

**Motions:** Motion 32 · Nudge all (new to the app, approved Dec 6, already in `design/motion/MotionNudge.dc.html`). Reused as built: Motion 10 (opening Who hasn't, the automatic nudges sheet), Motion 11 (the switches and the pace choice), Motion 12 tile 2 (the Nudged check, as the single Nudge does today), Motion 13 tile 6 (the "Waiting on" count). Under Reduce Motion, Motion 32 crossfades.

**Not yet:** nudges by text or email, nudging a web guest, a nudges switch in a one-off's Settings (muting the one-off covers it), choosing who to leave out of Nudge all, and the waiting count on chat cards (Chat piece 6).

**Done when**

1. The host's Who hasn't lists exactly the people who haven't answered, haven't paid for this event, and haven't claimed anything while the list still has open items, and nobody else sees the button or the screen.
2. One tap nudges all of them, and each person gets exactly one push, even when on two lists.
3. A second tap inside 24 hours sends nothing and says when it comes back.
4. With automatic nudges on, a push goes out by itself at 9 AM in the event's zone, never more often than the host's pace, never more than three times for one thing, and never for answers or the bring list after the event starts.
5. Someone who turned nudges down for the group gets none from it, by hand or automatic, still gets event reminders, and the host's screen looks the same as for anyone else.
6. No nudge push shows an amount on the lock screen.
7. The access tests prove only the host reads Who hasn't and sets automatic nudges, nobody reads anyone else's `nudges_off`, and nobody writes any of it from the table.
8. A phone still on 1.5 gets an answer-only nudge as today's `rsvp_nudge` push, and nothing it can't open.
9. Each screen matches its light and dark board, at the smallest phone and the largest text size, with goldens for each new state.

## Decided

Defaults I picked so the plan is complete. Caleb's yes to the plan says yes to these; any can be changed.

1. **Its own plan, not combined with Money.** The two share no tables and no screens except the host's event page. Combined, Chat piece 4 would wait on Nudges too, and the pull request would be about twice the size of PR 93. Separate, Chat piece 4 starts as soon as `money-1` merges, and this piece runs beside it.
2. **Naming:** the feature is Nudges, this piece `nudges-1`, its plan `docs/sprints/nudges-1-plan.md`, its branch `nudges-1/who-hasnt`, its pull request "Nudges piece 1 · Nudges". No sprint tag.
3. **One branch for the whole piece,** as Chat pieces 1 and 2 were: Parts A to C in order on `nudges-1/who-hasnt`, one pull request into `dev`. The Close goes on `nudges-1/close`.
4. **Haven't paid** means an unpaid share on any cost of this event, owed to anyone, as the push says "your share" without naming who. The amount shows to the host on Who hasn't only (the host can already read the event's costs), never in a push or the bell.
5. **Bringing nothing yet** lists people who are Going or Maybe and have claimed nothing, only while the bring list has an unclaimed item.
6. **Nudge all's 24 hours** count per host per event. The per-kind rule (one of a kind for the same two people and event in 24 hours) still holds underneath, so someone the host nudged alone this morning is skipped and counted as nudged.
7. **One push kind for the new nudges,** `event_nudge`, carrying what it asks (answer, pay, bring) and whether it was automatic, with one bell row like `rsvp_nudge`'s. It goes only to phones on a version that has it (Chat piece 2's app-version gate). A phone on 1.5 gets an answer-only nudge as `rsvp_nudge`, which it knows, and nothing else.
8. **The pace** is per person per event: Once a day means at most one automatic nudge a day to that person about that event. The default pace when the host first turns it on is Every 2 days, as the board shows.
9. **9 AM in the event's time zone** for automatic nudges, so nobody is woken. The cron runs hourly and sends to events whose zone is at 9 AM.
10. **Nudges off covers Owed to you** too: a balance nudge has no event, so it is held back when the person has nudges off in every group they share with the sender, as a birthday push follows mutes.
11. **Error codes** take the next free ones when Part A is built; migrations take timestamps after the last merged piece's.
12. **PR 90 (held):** before it merges, its migrations take timestamps after this piece's too, and its `rate_counts_kind_known` list keeps any kind this piece adds.
13. **Testing,** as Caleb set on Dec 13: the full suites run on GitHub; the thread runs the tests for what it changed, `flutter analyze` and `scripts/check_all.py`, and makes goldens locally.

## Parts

| Part | What it builds | Branch | Starts after | Done when lines |
| --- | --- | --- | --- | --- |
| A | Schema and server: the columns, the five functions, the hourly job, the push kind and its words, access tests, names | `nudges-1/who-hasnt` | PR 93 merged (and `money-1` merged, recommended) and this plan approved | 4, 6, 7, 8 |
| B | Who hasn't: the host's button, the screen, Nudge all, Motion 32 | `nudges-1/who-hasnt` | A | 1, 2, 3 |
| C | Automatic nudges sheet and the group Settings switch | `nudges-1/who-hasnt` | B (its row lives on B's screen) | 5 |
| Close | Checks on everything together, phone steps, the note and the hand-off | `nudges-1/close` | the pull request merged into `dev` | 9, all on `dev` |

### Part A · Schema and server

- **Builds:** the server side of Builds 2 to 8.
- **Screens and boards:** `V2NudgePush` (the words).
- **Owns:** one new migration in `supabase/migrations/`, its tests in `supabase/tests/`, the `event_nudge` words and its version gate in `supabase/functions/send-push/`, `docs/names.json`, and the spec rows in `docs/spec/v1-feature-spec.md` as Caleb's edit (approving this plan says yes to that edit).
- **Leaves alone:** the money functions, `supabase/functions/guest/` (PR 90's).
- **Gives the other parts:** `event_waiting(event_id)` (the three lists with names, amounts and when last asked, and when Nudge all comes back), `nudge_all(event_id)` (how many were nudged, or the refusal and when it comes back), `set_auto_nudges(event_id, answers, payments, bring, every_days)`, `set_group_nudges_off(group_id, off)`, and `nudges_off` in `my_groups()`.
- **Done when:** 4, 6, 7 and 8.
- **Notes:** `send_auto_nudges` takes a moment to count from, like `make_next_repeats`, so a test can run it at any time. Its schedule goes in the migration. Nobody but pg_cron runs it.

### Part B · Who hasn't

- **Builds:** 1, 2 and 3.
- **Screens and boards:** `V2NudgeEvent` (the button), `V2NudgeWho`, `V2NudgeSent`, Motion 32 (`MotionNudge`), each with its dark twin.
- **Owns:** a new `lib/features/waiting/` (the screen, its controller and repository), the button in `lib/features/event/whos_coming_card.dart`, and the push tap's route to the event.
- **Leaves alone:** `event_costs_card.dart` and the host line (`money-1`'s), `lib/features/nudge/` except adding the `bring` kind to `nudge_kind.dart`.
- **Gives the other parts:** the waiting count and Nudge all as one widget, which Chat piece 6's card reuses.
- **Done when:** 1, 2 and 3.

### Part C · Automatic nudges and turning them down

- **Builds:** 4 and 7, and the app side of 5.
- **Screens and boards:** `V2NudgeAuto`, `V2NudgeDown`, each with its dark twin.
- **Owns:** the automatic nudges sheet in `lib/features/waiting/`, the Nudges row in `lib/features/manage/` (beside `manage_mute_row.dart`).
- **Leaves alone:** the Mute row itself.
- **Done when:** 5.

### Close

Starts once the pull request is merged into `dev`. One thread, `/sprint nudges-1 close`:

- the full checks on `dev` (GitHub CI);
- `/rls-audit` for the migration, and a `reviewer` pass over the whole piece against this plan;
- the phone steps, `docs/sprints/nudges-1-phone-steps.md`: Nudge all on two phones, an automatic nudge with the server's clock moved on staging, nudges turned down, and a phone still on 1.5;
- `/handoff`: the note `docs/sprints/nudges-1.md` and `docs/HANDOFF.md` rewritten, naming Chat piece 6 as unblocked once Chat piece 5 is in.
