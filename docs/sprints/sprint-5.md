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

From `docs/plan/sprint-plan.md`. Checked in tests on Nov 30, on fakes and against the local stack. Not run on real phones, which is Caleb's.

| Done when | How it is checked | Phones |
| --- | --- | --- |
| An event set to repeat every week has its next one a week later, made after the first ends, at the same clock time across a daylight-saving change | The server: `supabase/tests/make_next_repeats_test.sql`, `repeat_series_test.sql` and `event_ends_test.sql` (including Chicago's spring change on Mar 14, 2027, and the fall one). The app's real repository against the real function, across the spring change: `test/local_stack/weekly_repeat_local_stack_test.dart` (1). It makes a weekly event for Mar 11, 2027 at 7 PM Chicago, runs `make_next_repeats(at => ...)` as postgres in the local database container (the one thing no phone can do; no key is read or sent), and reads 00:00 UTC on Mar 19 for the next at 7 PM, not 01:00. It makes nothing while the day is still going, and nothing the second time, and does not copy replies or Secret Santa. The screens: `test/features/events/sprint5_walk_test.dart` line 1, on both platforms (Sam sets Every week on the form; Jordan's Eastern phone shows the next at 9 PM after a pull down; the fake clock stands in for pg_cron). Tiles and Custom: `event_form/repeats_sheet_test.dart`, `repeat_words_test.dart` | Steps 2 and 3. The wait for pg_cron and a real daylight-saving change |
| Going with 2 guests counts as 3, and shows on a second phone without a pull down | `test/features/events/sprint5_walk_test.dart` line 2 (Jordan goes with 2 on his phone; Riley's phone, already open, reads 3 going without a pull down; it fails with the live signal taken out). Realtime itself, on the real `SupabaseClient`: `test/local_stack/live_answers_local_stack_test.dart` (2; a member hears it and reads 3, an outsider hears nothing). Server: `plus_ones_test.sql`. Screens: `event/bringing_anyone_test.dart`, `event/live_answers_test.dart` | Step 4 |
| A cancelled event reads struck through with its chip for every member, and can't be answered | `sprint5_walk_test.dart` line 3 (Sam cancels from More after being asked; Riley's Events card and Jordan's open page read struck through, Cancelled, no choices; the answer is refused; Home has no Up next). Server: `cancel_event_test.sql`, `events_finish_access_test.sql` (RD015). Screens: `event/event_cancel_test.dart`, `events/events_cancelled_test.dart`, `home/home_coming_up_test.dart` | Step 5 |
| An event that has ended moves to Past, and Do it again opens the form filled in | `sprint5_walk_test.dart` line 4 (the clock passes the event's day; Jordan's pull down moves it to Past; Do it again opens Create with its name, place and note and no day). Server: `event_ends_test.sql`. Screens: `events/past_events_test.dart`, `event/past_event_test.dart` | Step 6 |
| The address opens the maps chooser on an iPhone and on an Android phone | Through the real app with a fake maps opener: `event/directions_test.dart` (iPhone's action sheet of the apps found, plus Copy address; Android's own chooser called with the address; Directions; a long press copies; no maps app; no address). The opener itself: `core/maps/phone_maps_opener_test.dart` | Step 7 (what only the phone shows: the apps installed, the system chooser) |
| Answering from the Home card saves at once and turns into a chip | Through the real app: `home/home_coming_up_test.dart` (the three choices in the card, a pick saved before anything settles and turned into a chip, a failed save put back with Retry, the chip reopening the choices) and `home/home_up_next_test.dart` | Step 8 |

Also run in tests on Nov 30: every `test/` file on fakes, and `flutter test --tags local_stack --run-skipped` on the two local-stack files above.

### Steps on real phones

Caleb runs these on the release build, with two phones: Phone A an iPhone, Phone B an Android phone if you have one. Two of the seven test people's accounts are enough, one on each phone; use the live project's "Sign in as" only on a development build. Say which phone each result is from.

**Before the phones:** push this sprint's migration to live on Caleb's word (`supabase db push --remote --dry-run`, then without `--dry-run`); `pg_cron` must be on there for step 2. Put both phones in the same group, Phone A as the person who makes the events (the host) and Phone B as a member. Both phones' clocks and time zones on automatic.

1. **Setup.** On Phone A, check Events and Home load. On Phone B, the same. Note each phone's time zone (A: ____, B: ____). They may differ: step 3 uses that.
2. **Repeat every week (Phone A).**
   1. Tap + on Events. Name it "Weekly walk", pick a day and time two or three minutes before midnight tonight (so its day ends soon), and a place. Open Repeats: six tiles, two per row, ending in Custom, each second line worked out from the day ("On Thursdays"). Tap Every week; the row behind reads Every week. Close the sheet and Send.
   2. Open Custom once to see the Days, Weeks, Months switch and the stepper, then go back to Every week.
   3. Before midnight, pull down on Events: still one "Weekly walk". After its day ends, wait up to 15 minutes (the server checks every quarter hour), then pull down on both phones: the next "Weekly walk" is there, exactly a week later, at the same clock time as the first (on Phone B too, in its own zone). It has no replies and no Secret Santa, and the first is now under Past.
   4. Edit the new one (change the place) and, a week later, the one after copies it. Setting Repeats to Never on the latest ends the series. This takes weeks, so note it as seen later.
3. **Daylight saving (the weeks the clocks change).** The test run covers it on the server. On the Sunday the clocks change, an event in the series still starts at the same clock time on a phone in that zone (7 PM stays 7 PM). Note it when the next change falls, or skip it and say so.
4. **Going with 2 guests (both phones).**
   1. Phone B is open on the event page, on Who's coming. Phone A opens the same event, taps Going, and "Bringing anyone?" folds open under it. Tap + twice: "You and 2 guests." Each step shows at once.
   2. Phone B, without touching it or pulling down: within a few seconds Who's coming counts 3 going, and the faces show "+2". Turn Phone B's Wi-Fi off and on and check it still follows.
   3. Phone A taps Maybe: the guests fold away, and Phone B drops to 1 maybe, 0 going. Tap Going again: it starts from just you.
   4. Open See all on Phone B (the guest list: No reply yet, Going, Maybe, Can't go) and answer on Phone A: the list follows live.
5. **Cancel (Phone A cancels, Phone B reads).**
   1. Phone B has the event open before the cancel, and the Events tab behind it. Phone A: open an event it made, tap More, Cancel event. A sheet asks "Cancel <name>?" with "This can't be undone." and Keep event under it. Tap Keep event: nothing happens. Do it again and confirm: "<name> cancelled".
   2. Also try Edit event: a Cancel event sits at the bottom of the form and opens the same question.
   3. Phone B: pull down. The card is struck through with a Cancelled chip and "Cancelled by <host>". Open the page: "<host> cancelled this event", Who was coming, no RSVP choices. On Home, it is no longer Up next.
   4. If Secret Santa names were drawn for an event, Cancel is refused with a toast saying why.
6. **Past and Do it again (Phone B).**
   1. After an event's day is over (the one from step 2 will do), pull down on Events: it leaves Upcoming. Tap Past on the switch: it is there, with "N went", under its month. A cancelled one is there too, struck through.
   2. Open it: the Past chip, who came, no RSVP and no More. Tap Do it again: Create event opens with its name, place and note filled in, and no day or time. Pick a day, and Send. Cancel from the form with no change closes with no question.
7. **The address opens the maps chooser.**
   1. **iPhone (Phone A).** Open an event that has an address. Tap the address: an action sheet shows the address, the maps apps installed (Apple Maps, plus Google Maps and Waze if you have them) and Copy address. Pick one: it opens there at that address. Tap Directions: the same sheet, and the app opens with directions. Copy address: a toast says so, and pasting anywhere shows it. Long-press the address: it copies.
   2. **Android (Phone B).** Tap the address and Directions: the phone's own chooser opens (no sheet of ours). Pick an app and it opens at that address.
   3. An event with a place and no address: nothing to tap and no Directions.
   4. More, Add to calendar: the phone's own add-event screen opens filled in (name, time, place, note). Save it and look in the calendar.
8. **Answering from Home (Phone B).**
   1. On Home, an event waiting on you shows Going, Maybe and Can't in its card, with a Reply chip. Tap one: it saves at once and the choices fold into a chip with your answer, with no spinner and no leaving Home. Check on Phone A that the answer is there.
   2. Tap the chip: the three choices come back on your answer. Change it, and it saves again.
   3. Turn on Airplane mode, tap a choice: the choices come back, and a message says it didn't save, with Retry. Turn it off and tap Retry.
   4. Up next waiting on you does the same in its own card.
9. **Sizes (both phones).** Set the largest text size in Settings. Create event with its Repeats sheet, an event page with Bringing anyone, the guest list and the Past page read fully, with nothing cut off, on the smaller phone too.

## Where the next sprint picks up
