# Sprint 5 · Events and Home, finished

Dates: Nov 29 to (in progress). Status: in progress.

Branch `sprint-5/events`, cut from `main` at c92418d (Sprint 4 merged, plan revision 48).

## What was built

(Filled in as each screen lands.)

## What was left out, and why

The entry's "Not yet" line: Copy invite link (Sprint 13); Nudge on the guest list, and telling people about an edit or a cancel (Sprint 6); the birthday row (Sprint 8); balances and a past event's costs (Sprint 10). Also everything that belongs to a later sprint even where a board draws it: the Bring list switch and list (Sprint 12), the chat and its "cleared" note (Sprint 9), and the bell (Sprint 6).

## Schema changes

(Filled in when the migration lands.)

## Decisions made along the way

Approved by Caleb on Nov 29, before the build started:

1. **How a series works.** The next event copies the one that just ended: name, time of day, where and note. Secret Santa is never copied. Editing an event carries forward to the ones after it, and setting Repeats to Never ends the series.
2. **Cancelling one event in a series** skips that one; the series goes on.
3. **Cancel after names are drawn is refused,** as everything else is after the draw (RD009).
4. **`flutter_timezone` is approved,** to record the phone's time-zone name in `events.time_zone`. The server uses it to end the event's day and to keep a repeat at the same clock time across daylight saving.
5. **The cancel words drop what doesn't exist yet.** "Everyone who was invited will be told. The chat and the bring list go with it." promise pushes (Sprint 6), chat (Sprint 9) and a bring list (Sprint 12). Those parts come back with their sprints; "This can't be undone." stays.
6. **Edit keeps a start time only,** not `MvpEditCancel`'s "5:00 – 10:00 PM", as Sprint 2's decision 1 has it.
7. **The maps chooser.** iPhone has no system chooser, so it gets an action sheet of the maps apps it finds installed (Apple Maps, Google Maps, Waze) plus Copy address. Android uses its own chooser.
8. **An event is past once its day is over** (`ends_at`), not when it starts.
9. **Cancel sits in both places:** the More menu, as the plan says, and the bottom of the Edit form, as `MvpEditCancel` draws it. Both open the same confirmation.
10. **Add to calendar** opens the phone's own add-event screen, filled in, through `add_2_calendar` (approved). The calendar feed waits for Sprint 11.
11. **Do it again** fills in everything but the day and the time, which are picked fresh.

## Names added or changed

(Filled in when the migration lands. Each is Caleb's to approve.)

## Known bugs and rough edges

## Done-when checks

From `docs/plan/sprint-plan.md`:

- [ ] An event set to repeat every week has its next one a week later, made after the first ends, at the same clock time across a daylight-saving change.
- [ ] Going with 2 guests counts as 3, and shows on a second phone without a pull down.
- [ ] A cancelled event reads struck through with its chip for every member, and can't be answered.
- [ ] An event that has ended moves to Past, and Do it again opens the form filled in.
- [ ] The address opens the maps chooser on an iPhone and on an Android phone.
- [ ] Answering from the Home card saves at once and turns into a chip.

## Where the next sprint picks up
