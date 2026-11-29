# Sprint 2 · Events and RSVP

Dates: Nov 28 to Dec 5, 2026. Status: in progress. The code, tests and checks were finished on Nov 29 and are on `sprint-2/events-rsvp`, in a draft pull request (CalebTB/Rounds#4) for Caleb to mark ready and merge. Marking the sprint done is Caleb's, after the phone steps in "Done-when checks".

## What was built

Every screen was built by its own builder, design-checked twice against its boards by a reviewer who didn't write it, fixed, and walked on the iPhone 17 simulator.

- **Database:** see "Schema changes".
- **Groundwork:**
  - **Data:** `EventsRepository` and `SupabaseEventsRepository` (`lib/features/events/`): upcoming events from the start of the phone's today, whether a group has any event, one event with every answer, create and update through the two server functions, and answering by upsert. Failures by SQLSTATE alone (`EventsProblem`: `notFound`, `notAMember`, `refused`, `idTaken`, `unreachable`).
  - **Time:** `PhoneTimeZone` behind an interface (`lib/core/clock/`), with `CalendarDay`, `ClockTime` and `PhoneToday`; `SystemTimeZone` in the app, `FakeTimeZone` in tests. Times are stored as exact moments and shown in the phone's zone; a day-only event is a date.
  - **Ids:** `IdMaker` (`lib/core/ids/`), so the phone picks a new event's id (decision 23).
  - **Freshness:** Events and Home reload when the app comes back to the front and at the phone's midnight (`freshnessProvider`).
  - **Limits:** `EventLimits` from `app_config`, read through Sprint 1's `LimitsRepository`.
- **Shared components:** iPhone's date and time wheels (`lib/core/widgets/wheels/`, decision 31 of Sprint 1, with `WheelRoom` making room like the keyboard), Android's capped pickers (decisions 17, 21), `DateTile`, `AppChoice` (the RSVP, Motion 5), the skeleton's pulse (`MvpHomeLoading`), `CardOpenRoute` and `CardOpener` (Motion 14), `TickIn`, `OneLineText`, `OneWordFits`, `AppSummaryField`, `AppRowClear`, `ErrorState.wayBack`, and Reduce Motion keeping its length app-wide (`ReduceMotion.behavior`, `KeepsMotionLength`, the `Kept*` animations; decision 24).
- **Your profile** (`MvpProfile`): on iPhone the birthday's Month, Day and Year fill from the date wheel, opened at the tapped column, with "No year" first (decision 31 of Sprint 1, decision 18). Android keeps the month menu and the number pad. The month-only wheel is pruned (decision 35).
- **Create event and Edit event** (`MvpCreate`, `MvpCreateEmpty`, `MvpCreateWhere`, `MvpEdit`): one form, risen over the screen it came from: name, the day and a start time on the wheels or Android's pickers, a clearable time, Where in its sheet, a note of several lines, the Secret Santa switch, and Send to {group} (disabled with its hint until there's a name and a day). Send opens the new event on the tab it came from. Edit is the form filled in, with Save changes once something changed. Cancel asks first when something would be lost (decision 22). No Repeats, Bring list switch or Cancel event.
- **Event detail** (`MvpEvent`, `MvpEventMenu`): the day and time, where, Hosted by or "You're hosting", the note, Who's coming with faces and counts, and the RSVP: nothing picked until you answer, saving at once, a failed save going back with a toast. The host's More holds Edit event. Loading, couldn't load, not found, pull to refresh. Motion 5 and Motion 14's opening side.
- **Events tab** (`MvpEvents`, `MvpEventsEmpty`): upcoming events under This week and each month, each card with its date tile, time · place · going, and your answer or Reply; "No plans yet" with Start an event; the "+"; skeleton, error, pull to refresh. No Upcoming | Past switch (decision 8).
- **Home** (`MvpHome`, `MvpHomeLoading`, `MvpHomeError`): Sprint 1's new-group steps until the group's first event, with Start now opening the form and a "+" in the top bar; then the Up next card (decisions 7, 34); "No plans yet" when every event is over (decision 9). Motion 14 from Up next and the Events cards, out and back, a swipe back included.
- **CI:** the Flutter tests in four parts, every run finishing, a 2-minute limit per test and a time cap per job, and the system time zone's own tests run once per zone (decisions 32, 33).
- **The wheels' lag on the simulator,** found and fixed with measurements (see "Decided while building the wheels").

## What was left out, and why

The sprint's "Not yet" line: Repeats, the Bring list switch, guest list, plus-ones, cancel, past events, directions, counts that update live, and the RSVP inside the Home card. Each board part that belongs to one of them is left off the screen, and so is its column.

Also left off, because their sprints haven't come: the event page's Bring list, Chat and Costs, and its Share invite button; Copy invite link and Add to calendar in the host's menu; Coming up, the birthday row, Balances and the bell on Home; Home's offline banner (decision 4).

## Schema changes

`20261129033235_create_events_and_rsvps.sql`:

- **Tables:** `events`, `rsvps` and `secret_santa`, with only Sprint 2's columns (decision 3), row-level security, policies and grants in the same file.
- **Server functions** (decision 15): `create_event(...)` returns the new event's id, and `update_event(...)` replaces every field and turns the Secret Santa row on or off to match. Both run as the caller and save all or nothing.
- **Trigger functions:** `set_updated_at` keeps `rsvps.updated_at` current, and `refuse_key_change` stops an update moving a reply to another event or person. PostgREST's upsert sends the key columns, so their update grant has to stay; the trigger is what holds them. Caleb approved both names (decision 20).
- **`app_config` rows** (decision 16): `event_title_max_length` 60, `place_name_max_length` 60, `address_max_length` 200, `event_note_max_length` 500.
- **A new error,** RD007 `event_not_found`: no such event you can change, whether you can't see it or aren't its host.
- **`create_event` takes the phone's id** (decision 23), as its last parameter, `new_event_id uuid default null`. Sending an id that is already the caller's own event in that group returns it unchanged; an id in use otherwise is RD008 `event_id_taken`, the same whether or not the caller can see that event. A direct insert may write `events.id` for the same reason (the function runs as the caller); `id` still can't be updated.
- **Stricter than asked:** the place name and address get all of Sprint 1's name rules; the note may hold line breaks and tabs but no other control characters.
- **Tests:** 354 new database tests in 8 files (656 with Sprint 1's). The access audit (`/rls-audit`) passed every check that applies; the Secret Santa draw checks wait for Sprint 3's tables.

**On the live project since Nov 29.** Caleb said to push it, and it went to Rounds (`jyjgugcyfsbuqwtfzuqo`) with `supabase db push --remote --yes`, after a `--dry-run` that listed only this file and no seed (the CLI asks for `--yes` to change production from an agent). A second dry run says live is up to date. All eight live tables have row-level security on, and `app_config` has the four new limits. Supabase's security advisor raises the same two kinds of warning as after Sprint 1 and nothing new: Sprint 1's four definer functions callable by signed-in people (meant to be), and leaked-password protection off (Sprint 4). Sprint 2's two functions run as the caller, so they aren't flagged.

For Sprint 3, from the audit:
- Saving an edit with Secret Santa off deletes the row, and so can the host directly. Harmless while the row holds nothing; once names are drawn it would undo the draw. Sprint 3's migration should refuse that delete once `drawn_at` is set.
- `budget_cents` and `drawn_at` have no write path yet. `drawn_at` should be written only by the draw.
- A host who leaves the group keeps their event readable, but nobody can edit it, and their crewmates can't read their profile any more.

## Decisions made along the way

Decided by Caleb on Nov 28, before building (each was put to him with a recommendation, and he took them all):

1. **An event has a start time only,** not the boards' "5:00 – 10:00 PM" range. The data model stores one moment (`starts_at`), and decision 31 of Sprint 1 draws one time wheel. The event page reads "Sat, Nov 28 · 5 PM".
2. **The Secret Santa switch is a row in `secret_santa`,** as the data model has it: Sprint 2's migration creates that table with its data-model columns, and `budget_cents` and `drawn_at` stay empty until Sprint 3. A row means the switch is on.
3. **Only Sprint 2's columns,** as Sprint 1 did for `profiles` (its decision 10). `events` gets its id, group, creator, title, note, `starts_at` or `starts_on`, place name and address. `rsvps` gets the event, the person, the response and `updated_at`. Status, repeats, the series, the bring list, cancel, plus-ones, `time_zone` and `ends_at` come with Sprint 5. Recording `time_zone` would need a native package for the phone's zone name; nothing in December reads it.
4. **No offline banner and no answers sent later** (Sprint 1's decision 12 holds). `MvpHomeOffline` waits. An RSVP that fails to save goes back to what it was, with a toast.
5. **Anyone in the group can create an event.** The spec left this open; the boards show members starting events.
6. **After Send,** the form closes and the new event's page opens.
7. **Home's Up next card shows your answer as a chip,** or Reply when you haven't answered, and tapping it opens the event, as the Events tab does. The three choices inside the card wait.
8. **The Events tab has no Upcoming | Past switch** until past events come in Sprint 5, so nobody taps a dead half.
9. **An event is upcoming until its day is over on your phone.** When every event is over, Home shows the Events tab's empty state: "No plans yet" and Start an event.
10. **A time, once set, can be cleared,** so an event can go back to a day only. The date wheel offers no past days.
11. **Only the host sees the More button,** and it holds Edit event alone.
12. **The Where sheet leaves out** "Friends tap the address to open it in their maps app." until directions come.
13. **`animations` is the one new package,** for Motion 14's container transform, as the plan names it.
14. **Motion 13's new-row rise and Motion 15's fix half still wait.** The plan lists Motions 5 and 14 only.

Decided by Caleb on Nov 28, before the database was written:

15. **Two server functions, `create_event` and `update_event`,** so an event and its Secret Santa row are saved together or not at all. They run as the caller (`security invoker`), so the access rules still decide what they may write. Added to `docs/names.json`.
16. **Length limits in `app_config`,** checked by Sprint 1's `enforce_max_length` trigger: `event_title_max_length` 60, `place_name_max_length` 60, `address_max_length` 200 and `event_note_max_length` 500.

Decided by Caleb on Nov 28, after the wheels' design check:

17. **Android's event pickers stop growing at the wheels' text cap.** Flutter's Material date and time pickers broke words and overflowed at 2x and 3.1x on the small phone. The fields around them still grow.
18. **Leaving the birthday wheel with ‹ or › without turning it leaves the birthday empty.** Only turning the wheel or tapping Done fills the fields, so the required check still catches a skipped birthday.
19. **The wheels don't loop** in December, unlike iPhone's own. Revisit after December.
20. **`set_updated_at` and `refuse_key_change` are approved** as names, beside the two server functions of decision 15.
21. **Android's date picker stops growing at about 1.1x,** lower than decision 17's cap, so its month label ("December 2026") fits between Material's arrows on the 320 pt phone. Android's time picker and iPhone's wheels keep the wheels' cap.
22. **Cancel asks before throwing away what was typed,** on Create and Edit, and so does Android's back: a short sheet, "Discard this event?" (Edit: discard the changes), with a danger Discard over a Keep editing. With nothing typed or changed it just closes.
23. **The phone picks the new event's id,** and `create_event` takes it, so a retried send can't make a second event. Sending the same id again returns the same event.
24. **Reduce Motion's crossfades keep their `duration-fast` length** with the phone's own Reduce Motion on, app-wide (Sprint 1's motions too). Flutter had been shortening them to a twentieth.
25. **The event page has no date tile at the top,** as `MvpEvent` and Motion 14 draw it. The DateTile README's "the top of an event" goes to the design docs as a question.
26. **The `animations` package is removed** through `/prune` (Caleb, Nov 29): Motion 14 is built from tokens, so nothing imports it. It can come back if a later motion needs it.
27. **The discard sheets' wording is approved as written** (Caleb, Nov 29): Create's "Discard this event?" with "Nothing has been sent yet.", and Edit's "Discard your changes?" with "Friends still see the event as it was.", each with Discard and Keep editing.
28. **Every other new line of wording is approved as written** (Caleb, Nov 29), as the builders wrote it:
    - **The wheels:** "No year", the screen-reader names for ‹ and › and for each column (the `wheel*` keys), and Done reused on every wheel.
    - **Event detail:** "You're hosting" in place of "Hosted by" for the host; "Couldn't save your RSVP. Check your connection and try again."; "Couldn't load this event" with "Check your connection and try again. Nothing has been lost."; "Couldn't find this event", "It may be for a group you're not in any more." and "Back to {screen}"; the times "5 PM", "5:30 PM" and "17:00".
    - **Events and Home:** "Couldn't load your events" with its line; "Loading your events" (screen reader); a later year's month heading, "January 2027"; the spoken card day, "Saturday, November 28"; the board's words now in `eventsEmptyTitle`, `eventsEmptyMessage` (with the group's name) and `homeLoadFailedTitle`.
    - **Create and Edit:** a day in another year, "Sun, Nov 28, 2027"; "Clear the time" (screen reader); "Send" while the group's name loads; "Sending" and "Saving"; "Add a name to save it."; the toasts "Couldn't send the event. Check your connection and try again.", "Couldn't save your changes. Check your connection and try again.", "Some of the text has characters that can't be shown. Take them out and try again." and "Couldn't save your changes. Only the person who made this event can edit it."; Edit's "Couldn't load this event" with its line; "Loading the event" (screen reader).
29. **Note to guests is several lines** (Caleb, Nov 29): Return starts a new line, as the server allows. `MvpCreate` and `MvpEdit` draw a one-line input and the TextField README says one line; a question for the design docs.
30. **Settings rows' words wrap in full** (Caleb, Nov 29), against the ListRow README's one- and two-line caps, which cut "Draw names and set a budget." at 2x. Rows that show someone's own words keep the caps. A question for the design docs.
31. **"Only the person who made this event can edit it." is approved** (Caleb, Nov 29), for Edit opened by someone who isn't the host.
32. **The full test suite runs on CI, not on this Mac** (Caleb, Nov 29). Builders run only the tests for the files they change, plus analyze and `check_all.py`. CI splits the Flutter tests four ways, one runner each, and a test that runs past 2 minutes fails instead of hanging (`dart_test.yaml`).
33. **Every CI run finishes** (Caleb, Nov 29): the workflow's concurrency group is gone. A newer push had cancelled the full run of Sprint 2's first commit, and the next run, comparing with that push, saw only a docs change and ran just the docs tests.
34. **Up next with nobody going puts your answer chip beside the title and time,** as the Events cards do (Caleb, Nov 29). The row with faces and "N going" comes back once someone is going.
35. **The month-only wheel is pruned** (Caleb, Nov 29): `month_wheel.dart` and `AppMonthField`'s iPhone branch are gone, with their iPhone tests. iPhone picks the whole birthday on the date wheel; `AppMonthField` is now Android's month menu only. Sprint 1's rough edge of the month wheel's squashed rows at the largest text went with it.

Decided while building the wheels, within the rules:

- **The wheels' text stops growing at 23/17 (about 1.35x),** iPhone's largest text size before the accessibility sizes (body 23 pt against the default 17). At that cap the three date columns fit side by side on the 320 pt phone, "September" and Bold Text included (`ComponentAmounts.wheelTextScaleMax`).
- **An event's day can be up to five years ahead** (`ComponentAmounts.eventYearsAhead`), on both platforms.
- **While the birthday wheel is open,** Month, Day and Year all carry the plum focus ring, as one entry.
- **The wheel's column order comes from intl's pattern for the phone's locale,** not a list of countries.
- **An open wheel takes the keyboard's place** (`WheelRoom`): the screen under it gets the wheel's height of room, and the fields it fills scroll `space-4` above it — the whole group when it fits, otherwise the tapped field. The wheel takes at most half the screen (`wheelMaxShare`) and shows fewer rows past that. A pinned button stays under the wheel, whose scrim blocks taps while it's open.
- **The wheel rises like a sheet:** `ease-settle` in `duration-base`, out in `duration-fast`, with the scrim; Reduce Motion fades. The band behind the picked rows is `fill`.
- **Android's date picker header uses `title-2`,** not Material's `headlineLarge` (the theme's `large-title`), which broke "Wed, Dec 30" at the cap.
- **CI's part 4 hung on an endless timer, now fixed** (Nov 29). The midnight refresh (`Freshness`) waited zero whenever the next day's start it worked out was already past, then asked again, forever, inside one frame. A Sprint 1 test that changed the process's time zone mid-run set it off, because each `DateTime` keeps the fields it first read. The timer now waits for the first day whose start is still ahead (a zone whose clocks jump over midnight would have hit it on a real phone too), with a test. Tests no longer change the process's zone: Invite to group's "Works until" reads the phone's zone through `PhoneTimeZone`, its tests use the fake zone, and the system zone's own tests (`system_tz` tag) run in CI's first part as one process per zone, started in that zone. Each CI job also has a time cap.
- **A turning wheel rebuilds only what changes** (Nov 29; Caleb saw the wheels lag on the simulator). Every row passed had rebuilt all three columns, their hidden width words (the birthday's 127 years) and the whole page under the wheel; on the simulator a row cost 10 to 34 ms against a 16.7 ms frame. Now each column keeps its rows and words until they change, the words are written once per language, the turning value passes through a `ValueNotifier`, and on Your profile and Create/Edit only the parts that read the form listen to it (the name row listens to `ProfileForm.nameChanges`). Create's day and time wheels went from 6 to 11 frames over 16 ms per swipe to none; widget builds per 20-row drag fell from about 40,000 to about 8,000. The fields still fill in on the same frame.

Decided while building Event detail, within the rules:

- **No date tile at the top of the event page.** The DateTile README puts the large tile at "the top of an event", but neither `MvpEvent` nor Motion 14's event page draws one. The board wins. A question for the design docs.
- **The time follows the phone's 12/24-hour setting:** "5 PM", "5:30 PM" or "17:00".
- **An address with no place name** shows as the main line.
- **A one-word title wider than the screen shrinks to fit** rather than break, as Sprint 1's decision 28 does for top-bar titles.
- **Answers save one after another,** so the last pick is the last saved; a save gives up after 10 seconds. The toast's Retry still works after you leave the page.
- **Your face joins Who's coming at the front** as Motion 5 draws it, the others staying put, so once you're going there can be five faces plus "+N" against the Avatar README's four.
- **The details' icons are `icon-sm` (18 pt);** the board draws 20, which isn't a token.
- **Avatar faces are hidden from screen readers;** the counts line says who's coming.
- **"Couldn't find this event"** has a "Back to {tab}" button instead of Try again (`ErrorState.wayBack`).
- **The shared sheet's header scrolls with its content** once it would be taller than the sheet may be (a long title at 3.1x on the smallest phone).
- **The event page's routes live in `app_tabs.dart`** under Home and Events, where each tab's pushed screens are (Invite to group is there too).

Decided while building Create and Edit, within the rules:

- **Both forms rise from the bottom** over the screen they were opened from (Motion 10's Sheet up: `ease-glide`, `duration-base`, the scrim fading in), full screen with no tab bar. There's no edge swipe; Android's back closes them. They're opened with a push, so Cancel returns where you were.
- **Send opens the new event on the tab the form was opened from:** the Events tab if it was Events, Home otherwise. The form slides down as the page opens.
- **‹ › go Name, Date, Time, Where, Note.** The name's next key opens the date picker; ›  from the time wheel opens the Where sheet on Place name; Address's next key closes the sheet onto the note.
- **A set time is cleared with an × in place of the Time row's chevron** (decision 10), the chevron's size and colour. The rest of the row still opens the picker.
- **A day in another year reads with its year:** "Sun, Nov 28, 2027".
- **Save changes is enabled once something changed** and there is still a name and a day; emptying the name says "Add a name to save it."
- **Create opens with the keyboard on the name,** as `MvpCreateEmpty` draws it focused. Edit opens with no keyboard.
- **The Where row cuts a long address to one line** with "…", as the board draws it; the sheet shows all of it.
- **Settings rows' words wrap in full** where the ListRow README caps them at one and two lines; the cap cut "Draw names and set a budget." at 2x. Rows showing someone's own words keep the cap.
- **At large text the form's title drops under Cancel** rather than break a word.
- **The discard sheet (decision 22) asks once something would be lost:** on Create, anything typed, a picked day or time, or Secret Santa on; on Edit, any change. Saving closes without asking.
- **The phone's id (decision 23)** is a version 4 UUID from `Random.secure()` (`lib/core/ids/random_uuid.dart`, no new package), picked once when a Create form opens and sent on every Send and Retry. The form makes it through `IdMaker` and `idMakerProvider` (`lib/core/ids/`), as it reads the time through `Clock`, so tests hand out known ids (`test/support/fake_id_maker.dart`): the walk's swap is `the-swap`, and the form tests' are `new-event-1` and `new-event-2`.
- **A taken id (RD008) is its own problem, `idTaken`,** no longer a connection error. When Send comes back with it, the form makes a fresh id and sends once more, with no toast: only another phone drawing the same random id could cause it, so the first id was never this person's event. The fresh id is kept for a Retry. Taken again, it shows the usual "Couldn't send" toast.
- **Every events request reads its error by the SQLSTATE alone, in every method.** The single-event read is a list of at most one (`.limit(1)`), not `.maybeSingle()`: on a `.maybeSingle()` read postgrest-dart 2.9.1 throws its own error from inside its parsing `try` and catches it again, so the code becomes the HTTP status (`401`) and the message the server's whole answer. The two list reads use the same mapping as the rest, where they had read every error as unreachable.
- **Signed out is `notFound` in every method,** written once on `EventsProblem`. Without a session the grants refuse all three tables and both server functions with 42501, the same code the access rules give someone outside the group (an answer to an event they can't see), and the code alone can't tell the two apart. RD001, not signed in, maps the same. The app never asks signed out. The local-stack test checks each of the six calls signed out, and the fake events repository does the same.
- **Cancel and back do nothing while Send or Save changes is running;** the form closes once it finishes.
- **The Time row's × takes the chevron's 18 pt box,** so the Time and Date values line up; its 44 pt tap area reaches toward the row's words.
- **Edit opened by someone who isn't the host says "Only the person who made this event can edit it."** (`eventFormOnlyHost`, approved by Caleb on Nov 29 as decision 31). A refused save keeps "Couldn't save your changes…".
- **A problem toast always has Retry,** as the toast component is built. When Edit closes because the event isn't yours to change, its Retry reloads the event page. A toast without Retry needs a change to the component and its README.

Decided while building the Events tab and Home, within the rules:

- **Motion 14 is built from tokens, not with `animations`' `OpenContainer`.** `OpenContainer` scales the card's and the page's words with the box (about 8%, and text never changes size in a motion), hard-codes its curve, and draws a black scrim instead of the board's sink. `CardOpenRoute` and `CardOpener` measure the card and hide it while its page is up: the box grows on `ease-glide` in `duration-base`, the card's words fade out and the page fades in over `duration-fast` at full size, and the screen behind sinks and dims (amounts in `motion_amounts.dart`). Reduce Motion: the page fades in. The `animations` package (decision 13) went unused, so it was removed (decision 26).
- **The opened page sits on the tab's navigator outside go_router,** as `OpenContainer`'s would: the iPhone edge swipe, Android back, Back and pull down all work, but the router's location stays the tab's. Events opened any other way (after Send) use the `eventOn` route.
- **"This week" is the calendar week,** from today to the week's last day, starting where the phone's region starts it (Sunday in the US, Monday in the UK). Next week's first days keep their weekday tiles under their month.
- **Home's skeleton:** Sprint 1's new-group skeleton when the group is known to have no event, otherwise `MvpHomeLoading`'s Up next card alone, holding its widest shapes.
- **A one-line "…" title is measured as text, not one long word** (`OneLineText`), so a long title no longer pushes the tile and chip off the row. Tests check a cut line with `expectNoBrokenWordsWithEllipses`.
- **With nobody going, a card leaves out the headcount and faces.** Going counts only current members, as on the event page.
- **The first heading sits `space-5` under the top bar,** the board's margin now that the Upcoming | Past switch is gone. The empty state uses `MvpEventsEmpty`'s spacing (nothing above, `space-8` below).
- **The Events chips have no check,** as the board draws them; Up next's Going has it, as `MvpHome` draws it. The Chip README asks for one on both.
- **A one-word title too wide for its line shrinks to fit** (`OneWordFits`), on Up next and the Events cards, as the event page and Sprint 1's decision 28 do; "Friendsgiving" at 3.1x needed it.
- **Up next shows at most three faces and no "+N",** as `MvpHome` draws eight going (`ComponentAmounts.upNextFaces`); the count beside them gives the total. The board wins over the Avatar README's four.
- **Back from an event shrinks into its card as it is then** (an answer given on the page shows during Back), and into the card's new place if the list moved. With the card gone, the page fades out where it is.
- **Events and Home reload when the app comes back to the front and at the phone's midnight** (`freshnessProvider`), so a day that ended leaves without a pull down (decision 9).
- **Tapping the current tab closes an event page opened from a card,** as it does for any pushed page.

How decision 24 was built, within the rules:

- **Every animation controller in shared code keeps its length under the phone's Reduce Motion** (`ReduceMotion.behavior`, Flutter's preserve setting): RiseIn, TickIn, the choice control, the switch, the tab bounce, the field shake, toasts (whose 3 s and 5 s lifetimes had shrunk to about 150 ms), pull to refresh, the loader, the tab bar's arrival and Home's arrival.
- **Routes keep theirs through `KeepsMotionLength`:** sheets, the wheels, Motion 14's card route, the form's rise and the setup fade. Motion 10's push came from go_router's stock page, which can't be told, so `pushPage` draws the same push on a length-keeping route (Join, Invite, the event page, Sign in as).
- **Flutter's implicit animations can't be told either,** so shared code uses `KeptTween`, `KeptSwitcher`, `KeptOpacity`, `KeptScale` and `KeptSlide` instead. Features should too.
- **The binding-wide switch is left alone,** so Flutter's own Android menus and dialogs still follow the phone's setting.

## Names added or changed

- **Tables:** `events`, `rsvps` and `secret_santa`, already in `docs/names.json`.
- **Server functions,** added to `docs/names.json`: `create_event` and `update_event` (decision 15), and the trigger functions `set_updated_at` and `refuse_key_change` (decision 20).
- **Errors:** RD007 `event_not_found` and RD008 `event_id_taken`, listed at the top of the migration.
- **`app_config` keys:** `event_title_max_length`, `place_name_max_length`, `address_max_length`, `event_note_max_length`.
- **Routes** (`lib/core/navigation/app_routes.dart`): `/new-event` (`newEvent`), `/edit-event/:eventId` (`editEvent`), and the event page inside a tab, `/home/event/:eventId` and `/events/event/:eventId` (`eventOn`).
- **Test tag:** `system_tz`, beside `local_stack` in `dart_test.yaml`.
- **Removed:** the `animations` package (decision 26), `month_wheel.dart` (decision 35), and the test helper `test/features/crew/time_zone.dart`.

## Known bugs and rough edges

- **On the 320 pt phone at 3.1x, Your profile's three birthday fields stack on three lines (436 pt) in 504 pt,** so they can't all sit above an open wheel. Only the tapped field does.
- **Send to a 40-character group name at 3.1x on the 320 pt phone** is about 490 pt tall against about 400 pt under the top bar, so it scrolls; both its ends can be scrolled to and it takes a tap.
- **Signed out reads as "not found" in every events call,** not "couldn't load": the code alone can't tell signed out from outside the group. Sprint 4 should decide what a lapsed session shows.
- **Sprint 1's profile and crew repositories still read single rows with `.maybeSingle()`** (`supabase_profile_repository.dart:27`, `supabase_crew_repository.dart:33`), so a refused read there loses its SQLSTATE, as events did before the fix. Nothing on screen shows it yet.
- **A problem toast always has Retry,** so the one Edit shows when the event isn't yours reloads the page. A toast without Retry needs the component and its README to change.
- **The wheels play iPhone's own tick and click on every row** (`CupertinoPicker`), as iPhone's wheels do.
- **Not checked on a real phone yet:** everything in "Steps on real phones", iPhone's own font (tests stand Roboto in for it), and Android on a device.

## Done-when checks

The phone on the iPhone 17 simulator was walked against the local stack on Nov 29, after a reset, with the phone on Central, the Mac's zone.

| Done when | Result | On the simulator | How it was checked |
| --- | --- | --- | --- |
| One test person creates the swap with Secret Santa on, and every other test person sees it after a pull down | Passed in tests and on the iPhone simulator; **not run on real phones** | Sam set up his profile on the date wheel, started The Usuals, tapped Start, and sent "Secret Santa swap", Sat Dec 19, 8 PM, Sam's Place, Secret Santa on. Send opened the event on Home. The database holds the event at 02:00 UTC with its `secret_santa` row. Jordan joined with the code typed in lower case and saw it as Up next, with Reply | `test/features/events/swap_walk_test.dart` (2, iPhone's wheels and Android's pickers): all seven on phones of their own (`test/support/friend_phones.dart`), each loaded before the swap exists. Sam taps Start on Home and sends the swap; Send opens it. The other five's Events tabs and Jordan's Home still show nothing until a pull down, then show the swap. `test/local_stack/events_flow_local_stack_test.dart` (13 in all), through the real repository and PostgREST: `create_event` keeps the phone's id, a retry with it returns the same event unchanged, and someone else's send with it is RD008; the other five read it in `upcoming` with Secret Santa on. Also `supabase/tests/events_flow_test.sql` (8), `create_event_test.sql` (75), and on fakes `new_event_screen_test.dart` "Done when: one test person creates the swap…" and `events_screen_test.dart` "every other test person sees an event after a pull down…". Phones: steps 1 to 3 |
| A phone set to Eastern shows 9 PM for an event made at 8 PM Central | Passed in tests and on the iPhone simulator; **not run on real phones** | The same app relaunched with `TZ=America/New_York` shows "9 PM · Sam's Place" on Up next | The walk: Sam's phone on Central stores 02:00 UTC; Jordan's on Eastern reads "9 PM · Sam's Place" on Up next and his Events card and "Sat, Dec 19 · 9 PM" on the page, while the five on Central read 8 PM. The local-stack test: `starts_at` is 02:00 UTC, read as 9 PM in Eastern and 8 PM in Central. Also `supabase/tests/event_times_test.sql` (16), `event_form_wheels_test.dart` "Done when: made at 8 PM Central…", and the "(Done when)" tests in `events_screen_test.dart` and `home_up_next_test.dart`. Phones: steps 2 and 3 |
| An RSVP saves at once, survives a restart, and can be changed | Passed in tests and on the iPhone simulator; **not run on real phones** | Jordan tapped Going: his face joined Who's coming and the counts ticked. After a restart Up next showed "1 going" and Going. Changed to Maybe, which a relaunch kept | The walk: nothing is picked until Jordan answers. Going is picked and saved one frame after the tap. His app is then opened from scratch (a new `ProviderScope`, nothing kept but the fake server), and Up next's chip and the page both have Going. He changes it to Can't go, and a second restart keeps that. The local-stack test: the answer is read back on a client signed in afresh, then changed, leaving one row (`answer`'s upsert); nobody answers for someone else. Also `supabase/tests/rsvps_test.sql` (47), `event_rsvp_test.dart` and `event_answer_controller_test.dart`. Phones: steps 4 and 5 |
| Only the person who made the event sees Edit | Passed in tests and on the iPhone simulator; **not run on real phones** | Sam's event page has More ("You're hosting"); Jordan's has none ("Hosted by Sam") | The walk: each of the six other phones opens the swap, reads "Hosted by Sam" and has no More. Sam's page has More; Edit event opens his form filled in at 8:00 PM with Secret Santa on. The local-stack test: `update_event` from each of the other five is refused (RD007) and changes nothing, and Sam's edit saves. Also `events_flow_test.sql` "only Sam, who made the event, can change it", `update_event_test.sql` (49), and `event_screen_test.dart` "More, for the host only". Phones: step 6 |
| A test person outside the group can't read the event or its replies | Passed | No phone step: the database tests (`events_access_test.sql`) and the access audit | `supabase/tests/events_access_test.sql` (110): Alex in no group, Riley in another group, Morgan who left, Taylor with no profile, and signed out. The local-stack test proves it again through PostgREST. Alex reads nothing of the swap, its replies or its Secret Santa row, through the repository or the tables, and can't answer it, edit it or make an event in the group. Signed out, all three tables and both server functions are refused. On fakes, `event_screen_test.dart` "an event in a group you're not in reads as not there". No phone step: nothing on a phone could show it |

The last run, on Nov 29:
- `supabase db reset`, then `supabase test db`: 656 passed.
- `flutter test --tags local_stack --run-skipped test/local_stack/events_flow_local_stack_test.dart`: 13 passed. Then Sprint 1's local-stack file passed (11), and Sprint 2's passed again without a reset. `flutter test -P local_stack test/local_stack/`: 24 passed. A plain `flutter test test/local_stack/` skips both files.
- `flutter test test/features/events/swap_walk_test.dart`: 2 passed. Three throwaway mutants each made it fail: Jordan's phone on Central, his answer changed on the server before a restart, and More expected on a member's page.
- `flutter test` over `test/features/events`, `event`, `event_form`, `home`, `test/core/setup` and `test/app_test.dart`: 864 passed, 4 skipped.
- `flutter analyze` on the new files: no issues. `check_all.py`: clean.

On CI, the full run of commit `ec6a32e` on Nov 29 (GitHub Actions, the pull request):
- Flutter, in four parts: 514, 501, 482 and 475 passed (1,972), 2 skipped in part 1 with their reasons, Sprint 1's "The Usuals" cases. Analyze clean.
- The system time zone's own tests, one process per zone: Central 3, Eastern 2, New Zealand 2.
- `supabase test db` after a reset: 656 passed.
- Names, references and the Dart rules: clean. The self-test: passed.

**Running the local-stack test.** As in Sprint 1: run `supabase db reset && supabase test db` first, then `flutter test --tags local_stack --run-skipped`. The swap's id comes from a seeded source, so a second run finds the swap already made and gets it back, as a retry does. Sam's edit is saved back as it was.

### Steps on real phones

**Before the phones:**
- Run the checks above in that order, then `supabase db reset` once more, so all seven test people start with no profile and no group.
- The data model stores one moment, so both phones show the same event in their own zones (decision 1 and "Times are stored as exact moments" in the plan).

**Setup:**
- Phone A is the iPhone and Phone B the Android phone, so iPhone's wheels and Android's own date and time pickers both get tried.
- **Against the local stack:** the same as Sprint 1's setup: both phones on the Mac's Wi-Fi, a git-ignored `.env.json` with `SUPABASE_URL` (`http://<the Mac's address>:54321`), `SUPABASE_PUBLISHABLE_KEY` (from `supabase status`) and `TEST_PEOPLE_PASSWORD` (`test-person-local`), and Local Network allowed on the iPhone.
- **Against the live project:** Sprint 2's migration is on it since Nov 29. Use `--dart-define-from-file=.env.live.json`. The live project can't be reset: once Sprint 1's walk has used Sam, Jordan and Riley there, use Casey, Morgan and Taylor.
- Run `/Volumes/Coding/Code/flutter/bin/flutter run --dart-define-from-file=<.env.json or .env.live.json> -d <device>`. Use `--profile` on the iPhone, so the app opens again from the home screen.
- Both phones start on Central. Phone B goes to Eastern in step 2.

**In this order:**

1. **Sam starts The Usuals, Jordan joins (both phones).**
   1. Phone A: sign in as Sam, fill in Your profile, and create The Usuals. On Crew, tap Invite and note the code.
   2. Phone B: sign in as Jordan, fill in Your profile, and join with the code.
   3. Phone B: stay on Home. "Get started" shows the two steps, and there is no Up next. Open Events: "No plans yet".
2. **Phone B goes to Eastern.**
   1. On Phone B, turn off the automatic time zone and set New York (Eastern). On most Android phones that's Settings > System > Date & time.
   2. Back in the app, the Events tab still reads "No plans yet". Don't pull down yet.
   3. Keep Phone B awake, with the app open, until step 3.7. An app that comes back to the front reloads by itself (`freshnessProvider`), so the pull down wouldn't be what showed the swap.
3. **Sam sends the swap from Home's Start (Phone A, iPhone's wheels).**
   1. On Home, under step 2, tap Start. Create event rises over Home, with the keyboard on the name.
   2. Type Secret Santa swap. Tap Date: the date wheel rises. Turn it to December 19, and tap Done. The row reads "Sat, Dec 19".
   3. Tap Time: the time wheel rises. Turn it to 8, 00, PM, and tap Done. The row reads "8:00 PM".
   4. Tap Where, type Sam's Place, and tap Done. Turn on Secret Santa.
   5. Tap Send to The Usuals. The form slides down and the swap's page opens on Home: "Sat, Dec 19 · 8 PM", Sam's Place, "You're hosting", and More at the top.
   6. Go back to Home: Up next is the swap, at "8 PM · Sam's Place", and the new group's steps are gone.
   7. Phone B, on Events: pull down. The swap shows at "9 PM · Sam's Place", with Reply. Then Home: pull down. Up next is the swap at 9 PM, and the steps are gone.
4. **Jordan answers (Phone B).**
   1. Tap Up next. The page opens from the card: "Sat, Dec 19 · 9 PM", "Hosted by Sam", and no More button. Under Your RSVP nothing is picked.
   2. Tap Going. It is picked at once, Jordan's face joins Who's coming, and the counts tick. Nothing asks to save.
   3. Phone A: pull down on the swap's page. Jordan's face shows there too.
5. **The RSVP survives a restart and can be changed (Phone B).**
   1. Close the app fully: swipe it away from recent apps. Open it again. Up next's chip reads Going. Open the swap: Going is picked.
   2. Tap Can't go. Close the app fully again and open it. The chip reads Can't go, and so does the page.
   3. Put Phone B in Airplane mode and tap Maybe. Within 10 seconds Can't go comes back, with "Couldn't save your RSVP. Check your connection and try again." (decision 4). Turn Airplane mode off and tap Retry: Maybe is picked.
6. **Only Sam sees Edit (both phones).**
   1. Phone B: the swap's page has no More button.
   2. Phone A: on the swap's page, tap More. The sheet shows the title, "Sat, Dec 19 · You're hosting" and Edit event alone. Tap Edit event: the form opens filled in at 8:00 PM, Sam's Place, with Secret Santa on. Tap Cancel: it closes without asking.
7. **Android's own pickers (Phone B).**
   1. Sign out (tap your initial, then Sign out), and sign in as Riley. Fill in Your profile and join The Usuals with Sam's code.
   2. On Home, Up next is the swap at 9 PM. Riley's page has no More.
   3. On Events, tap "+". Type Game night. Tap Date: Android's own date picker opens. Go to the next month with its arrow, pick a day, and tap OK. Tap Time: Android's own time picker opens. Pick 7:30 PM and tap OK. The rows read the day and "7:30 PM".
   4. Tap Send to The Usuals. The page opens on Events at "7:30 PM", "You're hosting", with More.
   5. Phone A: pull down on Events. Game night shows at 6:30 PM, Sam's zone being Central.
8. **The largest text (the smaller phone).** Set the largest text size, then open Home, Events, the swap's page, and Create event with the date and time pickers open. Look for cut-off words, "…" and overlaps, and check that every button can be reached and tapped.
9. **Put Phone B back.** Turn its automatic time zone back on.

The Done-when line about reading nothing from outside the group has no phone step. Only the database tests and the local-stack test can show it.

## Where work resumes

On `sprint-2/events-rsvp`, in this order:

1. Caleb marks the pull request (CalebTB/Rounds#4) ready and merges it.
2. Caleb runs "Steps on real phones" above, on the local stack or the live project (Sprint 2's migration is there since Nov 29). He marks the sprint done if they pass.
3. Anything the phones turn up is fixed on a new `sprint-2/<topic>` branch before Sprint 3 starts.

## Where the next sprint picks up

Sprint 3 · Secret Santa, once Caleb marks Sprint 2 done. Its first three tasks:

1. Restate Sprint 3's entry (`/sprint 3`) and ask the open questions first, as Sprints 1 and 2 did. Carry in the audit's three notes under "Schema changes": refuse turning Secret Santa off once names are drawn, give `budget_cents` a write path and `drawn_at` only the draw's, and decide what happens to a host who leaves.
2. The Secret Santa migration through `/migration`: `ss_participants`, `ss_exclusions`, `ss_assignments` and `ss_wishes`, the draw as a security-definer function, and the access tests that read every match as each of the seven test people (the rule that is never cut). Then `/rls-audit`, now on Sonnet.
3. The groundwork: the RSVP's `AppChoice` serves "I'm in" / "Not this year" (Motion 5), Motion 19's tiles for the pairs, Motion 24's draw and Motion 8's reveal; and Event detail with Secret Santa (`MvpSantaEvent`) on the page Sprint 2 built.
