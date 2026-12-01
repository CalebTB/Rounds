# Sprint 5 · Events and Home, finished

Dates: Nov 29 to Nov 30. Status: finished in code, waiting on Caleb's phone steps.

Branch `sprint-5/events`, cut from `main` at c92418d (Sprint 4 merged, plan revision 48).

## What was built

- **Repeats on Create and Edit** (`MvpCreateRepeats`, `MvpCreateRepeatsCustom`, Motion 19). Tapping the Repeats row opens a sheet of six tiles, two per row. Each tile's second line is worked out from the event's day: "On Thursdays", "Every other Thursday", "First Thursday" ("Last Thursday" for a fifth weekday), "On Dec 3". Custom folds open a Days / Weeks / Months switch and an Every stepper, from 1 to 12. The form always sends the repeat, so an edit never drops it. New shared pieces: `AppStepper`, `AppViewSwitch`, `Unfold`, `AppListRowRun`, and a Past tone on `DateTile`.
- **Cancel event** (`MvpEditCancel`, `MvpEventMenu`). It sits last in the host's More menu and at the bottom of Edit, and both open the same question (decisions 5 and 9). Afterwards a toast says "{event} cancelled". A refusal after the draw, a non-host and no connection each get their own toast.
- **Event detail · Cancelled** (`MvpEventCancelled`). The page shows a struck-through title, the "{host} cancelled this event" banner, and "Who was coming". It has no RSVP and no More. On the Events tab and on Home's Coming up, a cancelled card keeps the Past-tone tile with a struck-through title, "Cancelled by {host}" and a Cancelled chip.
- **Bringing anyone?** (`MvpEvent`, Motion 5). It folds open under Going and runs from 0 to 5 guests, saved in the same write as the answer. Every count includes guests (going with 2 counts as 3), and so do the faces' "+N".
- **Guest list** (`MvpGuests`). It opens from See all, in the order No reply yet, Going, Maybe, Can't go, with "Host", "You", "+1 guest" and "Invited N days ago". There is no Nudge (Sprint 6).
- **Directions** (decision 7). On iPhone, tapping the address or Directions opens the phone's action sheet with the maps apps found, then Copy address. On Android it opens the phone's own chooser. A long press on the address copies it on both.
- **Add to calendar** (decision 10) in the host's and the member's More menu. It opens the phone's own add-event screen, filled in, through `CalendarAdder`.
- **Live counts.** Realtime on `rsvps` updates Who's coming, the guest list, the Events cards and Home, without a pull down. A screen listens only while it is shown and the app is in front.
- **Events tab · Past** (`MvpEventsPast`). The Upcoming | Past switch is pinned under the top bar. Past is newest first under month headings, with "N went", and shows the 50 events that ended last.
- **Past event** (`MvpEventPast`). The Past chip, "day · place", the "N went" stat, Who came and Do it again. Do it again opens Create filled in except the day and time, with Repeats on Never and Secret Santa off.
- **Home in full** (`MvpHome`, `MvpHomeLoading`, `MvpHomeError`, Motion 5). Up next, then 2 events under Coming up with See all. An event waiting on you shows its three choices in the card. A pick saves at once and folds into your answer's chip: its pill pops while the words fade in at full size, and the date tile eases its colours. Tapping the chip opens the choices again.
- **Native:** `flutter_timezone` and `add_2_calendar` (approved); `LSApplicationQueriesSchemes` and the calendar usage strings in `Info.plist`; `<queries>` in `AndroidManifest.xml`.

## What was left out, and why

The entry's "Not yet" line: Copy invite link (Sprint 13); Nudge on the guest list, and telling people about an edit or a cancel (Sprint 6); the birthday row (Sprint 8); balances and a past event's costs (Sprint 10). Also everything that belongs to a later sprint even where a board draws it: the Bring list switch and list (Sprint 12), the chat and its "cleared" note (Sprint 9), and the bell (Sprint 6).

Also left off, as a later sprint's: `MvpHomeOffline`'s banner and "sends later" (no offline queue; Sprint 1's decision 12 still holds, so a failed answer goes back with Retry); a past event's spent and Settled stats and the Past cards' "all settled" (Sprint 10).

## Schema changes

**`20261130050119_finish_events.sql`** (no new tables, no policy changes; 312 new database tests, 1,386 in all):

- `events` gains `status` (scheduled or cancelled), `cancelled_at`, `ends_at` (set by the server only, as midnight after the event's local day in its zone), `time_zone` (an IANA name; existing rows got `UTC`), `repeat_unit` (day, week, month or year), `repeat_every` (1 to `repeat_every_max`) and `series_id` (set by a trigger).
- `rsvps` gains `plus_ones` (0 to `plus_ones_max`), which resets to 0 when the answer isn't Going.
- The phone can write `time_zone`, the repeat and `plus_ones`, and nothing else new.
- `create_event` and `update_event` were replaced with the zone and repeat parameters. `update_event` replaces everything, so a missing repeat means Never.
- `cancel_event(target_event_id)`: host only; a second call changes nothing; refused with RD009 once names are drawn.
- `make_next_repeats(at)`: run by `pg_cron` every 15 minutes (job `make_next_repeats`), and by nobody else. It makes the next event once the last one's day is over, at the same wall-clock time. A month keeps its nth weekday (fifth → last), a year keeps its date (Feb 29 comes back in leap years), missed periods are skipped, and a host who has left pauses the series.
- Triggers `set_ends_at`, `set_series_id`, `refuse_change_after_cancel`, `refuse_answer_after_cancel` and `reset_plus_ones`, and the helper `repeat_day`.
- `lock_secret_santa` now refuses a cancelled event, so names can't be drawn on one.
- New error RD015 `event_cancelled`. The next free code is RD016.
- `app_config` gains `repeat_every_max` (12) and `plus_ones_max` (5).
- `rsvps` is in the `supabase_realtime` publication, and `realtime` is back on in `supabase/config.toml`.

`/rls-audit` (Nov 30): pass on all six checks. A member hearing another member's answer, and an outsider hearing nothing, was then shown on the local stack by `test/local_stack/live_answers_local_stack_test.dart`.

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

Made while building, within the rules. **Waiting on Caleb**, each to keep or change:

12. **A plus-one count resets to 0** when the answer changes from Going, rather than the change being refused.
13. **The repeat limit is 12** for every unit (`repeat_every_max`), and Custom's stepper runs from 1, where Motion 19's preview starts at 2. Custom opens on Weeks · 3, as the board draws it.
14. **Repeats words with no day yet:** "Same day each week", "Every other week", "Once a month", "Once a year". The sheet stays open after a pick (the board has no Done) and closes with ×, the scrim or a drag.
15. **The cancelled banner leaves off "Everyone who replied has been told."** until Sprint 6's pushes, as decision 5 does for the sheet. Its string is marked "Sprint 6: cancel told".
16. **The cancel sheet has a close button,** as every sheet does (Sprint 0). `MvpEditCancel` draws none.
17. **Words with no board:** "Cancelled by you", "You cancelled this event", "This event was cancelled" (once the host has left), "Invited today", "Invited yesterday", Past's empty state ("Nothing past yet" / "Events show up here once their day is over."), "Nobody said they were going.", Who came's "You, Jordan, Casey and 1 guest" when every friend who went is named and only guests are left (the simulator walk found "and 1 more" reading like a missing friend), and the problem toasts.
18. **Up next skips a cancelled event,** since no board draws a cancelled Up next. A cancelled event later than Up next shows in Coming up, struck through. One earlier than Up next is left off Home and stays on the Events tab.
19. **Cancelled past events show under Past,** struck through with their chip. No board draws one.
20. **Coming up shows 2 events**, so Home shows 3 with Up next, as the board does and as set 2 says ("Next 3 events"). The loading skeleton holds room for the choices and for See all, which `MvpHomeLoading` doesn't draw.
21. **"Invited N days ago"** counts calendar days from when the event was made, or from when the person joined if that was later. In each part of the guest list the host comes first, then you, then the rest in the order they answered.
22. **The faces' "+N" counts guests**, so the faces and "+N" add up to the going count, as `MvpEvent` implies. The five faces in Who's coming once you're going are Sprint 2's.
23. **Add to calendar:** a timed event runs 3 hours, and a day-only event is all day. Members now get a More button with Add to calendar alone (no board draws a member's menu).
24. **Copy address on Android** is a long press on the address, because Android's chooser can't hold an extra item. On Android, Directions and the address open the same `geo:` link.
25. **The answered chip can be tapped,** to open the choices again, as the build notes and Motion 5 have it. The Chip README says only Reply can be tapped. **Caleb:** let the README follow?
26. **Do it again leaves Repeats on Never**, so a repeating event doesn't start a second series.
27. **Past shows the 50 events that ended last,** with no paging.
28. **The Repeats tiles keep `icon-sm` of room at the title's end** for the tick, at the board's padding.
29. **Motion 5's chip pop scales the pill, not the words,** as Sprint 2's Motion 14 does. Text never changes size in a motion.
30. **The calendar's iOS usage strings** include `NSContactsUsageDescription`, which `add_2_calendar`'s README asks for. The design check found that the plugin's code never touches Contacts. **Caleb:** remove it, so App Review doesn't ask about a permission the app never uses?
31. **When the phone can't name its zone,** a new event is stored in UTC and an edit keeps the event's zone.

## Names added or changed

In `docs/names.json` under `server_functions`, **waiting on Caleb's approval:**
- `cancel_event`
- `make_next_repeats`
- `repeat_day`
- `set_ends_at`
- `set_series_id`
- `refuse_change_after_cancel`
- `refuse_answer_after_cancel`
- `reset_plus_ones`

Also new: the `app_config` keys `repeat_every_max` and `plus_ones_max`, and the `pg_cron` job `make_next_repeats`. No tables, tabs or screens were renamed.

## Known bugs and rough edges

- **A cancelled event can't be edited,** so a host can't set Repeats to Never on a cancelled last event. The series ends only once the next event is made and edited.
- **"I'm in" and wish lists on a cancelled event's Secret Santa are still accepted.** The host's setup steps and the draw are refused.
- **Home doesn't refresh on a tab switch.** After a cancel, Up next is stale until a pull down, as Sprint 2's rule has it.
- **An event page that is open as its day ends** turns into the past page only on its next rebuild.
- **The chip's 44 pt reach** (`lib/core/widgets/layout/tap_slop.dart`) wins over any other tappable thing inside that square in the same card. Nothing on Home sits that close today, but a later card could. The reach also isn't in the chip's screen-reader bounds.
- **Realtime's first connection** after the local stack starts can miss a change for a few seconds. On a phone the join signal's re-read covers it. Realtime on real networks, and the cron job firing by itself, are only seen on phones and on live.
- **Existing live events get `time_zone` UTC** when the migration is pushed. That only moves when their day ends.
- **Pressing a chip** scales it to 0.95, words included: Motion 11's shared press, as before.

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

## Checks, Nov 30

- `python3 scripts/check_all.py` and `flutter analyze`: clean.
- `flutter test` in parts: `test/features` 2,041 passed, 8 skipped; `test/core` 792; the rest 46. The `system_tz` tests run per zone in CI.
- Local-stack Flutter tests: the live-answers and weekly-repeat tests pass. Realtime's first connect after a fresh start can time out once, then passes.
- `supabase test db`: 1,386 passed. `db lint` and `db advisors --type security`: no issues.
- Native: `flutter build apk --debug` and `flutter build ios --simulator --debug` build.
- Not run: real phones, and live.

## Where work resumes

On `sprint-5/events`, in its pull request:

1. Caleb answers decisions 12 to 31 (25 and 30 are questions) and approves the eight new names.
2. Push the migration to live on Caleb's word (`supabase db push --remote --dry-run`, then without it). `pg_cron` must be enabled on live, and Realtime on for the project.
3. Caleb runs "Steps on real phones", merges, and marks the sprint done if they pass.

## Where the next sprint picks up

Sprint 6 · Pushes and the bell (week of Dec 7):

1. Check the start-early errands first: Apple enrolment with a push key, and a Firebase project. Without them, Sprint 7 swaps places with Sprint 6.
2. Restate Sprint 6's entry (`/sprint 6`). Before splitting the screens across builders, set their names and interfaces first.
3. Bring back the words Sprint 5 marked "Sprint 6: cancel told", and the guest list's Nudge.
