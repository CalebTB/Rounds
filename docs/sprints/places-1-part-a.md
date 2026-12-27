# Places 1 · Part A · Recent places

Built Dec 27, 2026 on `places-1/recent`, pull request 183 into `dev`. From `docs/sprints/places-plan.md`, Part A (the plan is committed by Part C, which owns that file; this branch doesn't carry it).

**Builds on `menus-1` Part A, which isn't merged yet** (pull request 180, `menus-1/list`). The branch was cut from its shared list commit `d4368f2`, and that branch's head was merged in before the push. Merge 180 first, and this pull request shows only its own files.

## What was built

Builds 2 (recent places, both phones, free) and the recent places half of Build 3, with Motion 79.

- **The Where sheet with recent places** (`V2Where`, `V2WhereDroid`): under the two boxes, "Recent places" and up to five places the group's events were at, the most recently used first, in the shared bordered list with a clock each. It opens with no keyboard.
- **One tap uses a place** (`V2WherePicked`): the name and address fill in, the sheet closes, and the event shows them.
- **× takes a place off the list** (`V2WhereRemoved`): its row folds, the rest close up, the sheet gets shorter, and Undo pops in by the heading for five seconds. No "Are you sure?".
- **Tapping "Place name" turns the sheet into a list** (`V2WhereType`, `V2WhereDroidType`): Address and Done fold away and the places stay under the box.
- **Typing narrows them** (`V2WhereMatch`): a "Use" row with the words typed, then the places a word of whose name or address starts with them.
- **"Use", or the keyboard's next key, keeps the words** (`V2WhereOwn`): the places fold away, Address and Done are back, and the keyboard is on Address.
- **A group with no places yet** (`V2WhereFirst`), and "just a guest list", get the sheet as it was: the keyboard on "Place name".
- **Edit event** offers the event's own group's places, the same way.
- **Motion 79** (`MotionPlaceRecent`): the removed place folds and the rest close up on Settle, base (the shared `UnfoldingList`); Undo pops in on Pop, fast, and fades after five seconds; Reduce Motion gets fades only. The fold of Address and Done uses Motion 78's first two lines, since `V2WhereType` and `V2WhereMatch` are this part's boards.

Where it lives: `lib/features/places/` holds the place, the read from `events`, the phone's copy, the list's state and the three list widgets; `lib/features/event_form/where_sheet.dart` puts them in the sheet; `lib/core/theme/place_amounts.dart` holds the amounts.

## What was left out, and why

- **Start a poll's Where sheet** has no recent places yet. Its one call in `lib/features/poll_form/poll_form_page.dart` was left to the Join, as the plan says, because `limits-1` C is building in that folder. See "For the other parts".
- **Goldens and `docs/built-boards.json`:** the Join's.
- **Dark:** nothing dark-specific was built or checked beyond the theme's own colours. The Join walks the dark boards when it makes the goldens.
- **Search** (Builds 1, 6): Part B.

## Schema changes

None. Recent places are read from `events` (Decided 2): `place_name`, `address` and `created_at`, under the row-level security already there.

## Decisions made along the way

All are defaults, waiting on Caleb.

- **A1. Which events count.** Every event of the group that the person can see, upcoming or over, that isn't cancelled and has a place name or an address. The plan says "past events"; an event made yesterday for next week is the place a person most wants again, so it counts.
- **A2. "Most recent" is by when the event was made,** not by its date. The 50 newest such events are read, and one of each place is kept.
- **A3. Two events are at the same place** when the name and the address both read the same, whatever their capitals. "The Alibi" with and without its address are two rows.
- **A4. A place with only an address** shows the address as its one line.
- **A5. Removing is on this phone only** (the boards' note), kept for each person and group. **A removed place comes back once an event is made at it after that.**
- **A6. The phone keeps a copy of the places** (up to 20 for each person and group), so the sheet opens on them at once and with no connection (Done when 6). The server's answer replaces what shows only while nothing has been touched: once a box is tapped or a place removed, the list holds still.
- **A7. When no places are remembered, the keyboard waits up to a second** for the read, so it doesn't rise only to make way for the list. After that it rises on "Place name" as today.
- **A8. Matching while typing:** a word of the name or of the address starts with what's typed. "maple" finds the place on Maple Street; "aple" doesn't.
- **A9. Nothing steps up into a removed place's room** while the sheet is open: four show, and the sixth place arrives the next time it opens. That keeps Undo putting the place "right where it was".
- **A10. One Undo at a time.** Removing a second place makes Undo bring back that one; the first stays off.
- **A11. While typing, the sheet doesn't jump to nine tenths of the screen** as `V2WhereType` draws it. It stays as tall as its five places, and they keep their room under the matches so the top of the sheet doesn't move with each letter. Forcing the tall sheet needs a change to the shared sheet, which isn't this part's. On the smallest phones and at large text the title and the box scroll with the list.
- **A12. A long name or address is cut with "…" on one line,** as the boards draw. `menus-1` A's rows wrap by default (its own open default); these rows ask for one line.
- **A13. Signing out doesn't clear the phone's copy.** It's kept by person, so the next person on the phone never sees it, and `sign_out_flow.dart` isn't this part's.
- **A14. Edit event before its details are read** (a split second) offers no places, rather than guessing the group.
- **A15. Test wiring outside "Owns":** `test/support/app_harness.dart` got the two fakes, and `test/support/fake_recent_places_repository.dart` is new, as `limits-1` G did (its G8).

## Names added or changed

No table, server function, tab or app name. Strings, under `places`: `placesRecentHeading`, `placesUndo`, `placesRemove`, `placesUseOwn`. Phone storage keys: `places_recent.<person>.<group>` and `places_removed.<person>.<group>`.

## For the other parts

**Part B (search)** starts from this branch's head.

- `WhereSheet` takes `groupId`; `showWhereSheet` and `showPlaceSheet` pass it. Null means no group: no recent places, and it should mean no search.
- The sheet's "list" state is `asList` in `where_sheet.dart`: the name has the keyboard and there are places. Search results belong in `WherePlaces` (`lib/features/places/where_places.dart`), where the matches already fade in over the recent places. If results should show for a group with no recent places, `asList` has to open for them too.
- "The group's last address", to lean results toward its town: the first place with an address in `recentPlacesProvider(groupId)`'s value, or in the phone's copy (`placesMemoryProvider`), which holds up to 20.
- If the tall sheet of `V2WhereResults` is needed, it needs a least height on the list or a change to the shared sheet (A11).
- The address box's "Use" and next-key path is `_toAddress`; a picked row goes through `_pick`.
- A sheet that has had no places to list draws Address and Done without the fold wrapper (`_folding`), so `MvpCreateWhere` and `DarkCreateWhere` keep their goldens to the pixel. Search has to keep that for a group with no Rounds+ and no places.

**The Join**

- `lib/features/poll_form/poll_form_page.dart`: add `groupId:` to its `showPlaceSheet` call, with the poll's group, and Start a poll has recent places.
- `test/support/app_harness.dart` is also changed by `limits-1` G (in `dev` now, merged in here) and may be by others: keep both sets of parameters.
- Motion 79's "Where on the event grows a line for the address" isn't animated: the form's Where field (`AppSummaryField` in `event_form_view.dart`) isn't this part's, and it changes height at once behind the closing sheet.
- Goldens for the nine boards and their dark twins, and `docs/built-boards.json`.

## Known bugs and rough edges

- A11 and the Motion 79 line above.
- The phone's copy is not cleared when a person leaves a group. They can't read that group's events any more, and nothing opens the Where sheet for a group they aren't in, so it is never shown; it stays on the phone until the app is removed.
- A person in two groups who removes a place in one still sees it in the other, by design (A5).
- Never run on a real phone: built and tested in the cloud, in widget tests and pictures drawn from them at 390 by 844.

## Done-when checks

- **3. Recent places show the group's last places, and never another group's or a circle's you aren't in.** Passed in tests for what the app asks and shows: only `group_id = this group` is asked for (`supabase_recent_places_repository_test.dart`), and another group's place never shows (`where_sheet_recent_test.dart`). The circle half rests on the server: the read is a plain `select` on `events`, whose row-level security already hides a circle's event from people outside it (its own tests in `supabase/tests/`). Not run against a real server here; phone step 6.
- **6. With no connection, the sheet still takes your own words and your recent places.** Passed in tests: with the read failing, the phone's copy shows and can be picked, and with no copy the sheet opens on "Place name" as today. The Geoapify half is Part B's.
- **10. The sheet matches its boards, on a small and a large phone and at the largest text size.** Light: passed. Compared by eye with `V2Where`, `V2WhereRemoved`, `V2WhereType`, `V2WhereMatch` and `V2WhereOwn` in pictures drawn by the tests; one difference, A11. Holds on 320 by 568, 390 by 844 and 430 by 932 at 1.0, 2.0 and 3.1 times text, with the longest names. Dark and the goldens: not run, the Join's.

## Phone steps

Sign in as someone in a group that has a few events with places. On an iPhone and on an Android phone:

1. Events, +, New event, tap Where. **See** "Recent places" with up to five places, the newest event's first, and no keyboard.
2. Tap a place. **See** the sheet close and Where show its name and address. Save the event and open it: both are there.
3. Open Where again and tap × on a place. **See** it fold away, the others close up, and Undo by the heading. Tap Undo: it's back where it was. Remove it again, wait five seconds: Undo fades. Close and reopen the sheet: it's still gone.
4. Tap "Place name". **See** Address and Done fold away and the places stay. Type the first letters of one: only matches show, under "Use" with your words. Tap "Use": the keyboard moves to Address and Done is back.
5. Turn on airplane mode and open Where. **See** the same places, and typing your own still works.
6. In a group with a circle you aren't in, with an event at a place only that circle used: **see** that place isn't offered. In a second group: **see** only that group's places.
7. A brand new group, and "just a guest list" in Who's it for: **see** the sheet as it always was, keyboard up on "Place name".
8. Settings, Accessibility, Reduce Motion on: remove a place. **See** it fade, nothing slides.
9. Largest text size: **see** every row readable on one line each, ending in "…" when long, and the list scrolls.

## Checks

- `flutter analyze`: no issues.
- `python3 scripts/check_all.py`: clean (names, references, Dart, release guards, push words, board shots, tour).
- `flutter test test/features/places`: all passed (the sheet, the place, the phone's copy, the provider, the server read).
- `flutter test test/features/event_form test/features/poll_form`: all passed, unchanged.
- The whole suite and the database tests weren't run here (a thread runs only what it changed; GitHub runs the rest). No migration, so no database test changed.
