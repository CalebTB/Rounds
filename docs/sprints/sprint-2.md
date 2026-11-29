# Sprint 2 · Events and RSVP

Dates: Nov 28 to Dec 5, 2026. Status: in progress, on `sprint-2/events-rsvp`.

## What was built

In progress.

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
- **The phone's id (decision 23)** is a version 4 UUID from `Random.secure()` (`lib/core/ids/random_uuid.dart`, no new package), picked once when a Create form opens and sent on every Send and Retry.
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

In progress.

## Known bugs and rough edges

- **On the 320 pt phone at 3.1x, Your profile's three birthday fields stack on three lines (436 pt) in 504 pt,** so they can't all sit above an open wheel. Only the tapped field does.
- **Send to a 40-character group name at 3.1x on the 320 pt phone** is about 490 pt tall against about 400 pt under the top bar, so it scrolls; both its ends can be scrolled to and it takes a tap.


## Done-when checks

Walked on the iPhone 17 simulator against the local stack on Nov 29, after a reset (the phone on Central, the Mac's zone):

| Done when | On the simulator |
| --- | --- |
| One test person creates the swap with Secret Santa on, and every other test person sees it after a pull down | Sam set up his profile on the date wheel, started The Usuals, tapped Start, and sent "Secret Santa swap", Sat Dec 19, 8 PM, Sam's Place, Secret Santa on. Send opened the event on Home. The database holds the event at 02:00 UTC with its `secret_santa` row. Jordan joined with the code typed in lower case and saw it as Up next, with Reply |
| A phone set to Eastern shows 9 PM for an event made at 8 PM Central | The same app relaunched with `TZ=America/New_York` shows "9 PM · Sam's Place" on Up next |
| An RSVP saves at once, survives a restart, and can be changed | Jordan tapped Going: his face joined Who's coming and the counts ticked. After a restart Up next showed "1 going" and Going. Changed to Maybe, which a relaunch kept |
| Only the person who made the event sees Edit | Sam's event page has More ("You're hosting"); Jordan's has none ("Hosted by Sam") |
| A test person outside the group can't read the event or its replies | No phone step: the database tests (`events_access_test.sql`) and the access audit |

Still to do: real phones, the Done-when tests from the test writer, and Android.

## Where the next sprint picks up

In progress.
