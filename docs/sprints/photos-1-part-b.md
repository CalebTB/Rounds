# Photos piece 1 · Part B · The event's two pages and its Photos page

Built Dec 25 and 26, 2026 on `photos-1/event-photos`, from the approved `docs/sprints/photos-plan.md` (approved by Caleb on Dec 25, 2026), piece `photos-1`, Part B. Cut from `photos-1/server` at `51e3390` (Part A, pull request 167, not merged into `dev` when this was built). No pull request of its own: the Join merges Parts B to E into "Photos 1 · Event photos and the album".

The close folds this note into `docs/sprints/photos-1.md`.

## What was built

Builds 2 and 3 on the event: its two pages, the Photos page, and adding with its uploading and failed states. All new code is in `lib/features/photos/event/`.

- **The event as two pages** (V2EventDetails, V2PhotosAll; Motion 60). `EventPages` holds Details and Photos side by side under one heading and one switch. A swipe follows the finger and gives a quarter at the ends; a flick or a swipe past half turns the page; a tap on the switch turns it. Each page keeps its own place. A swipe from the left edge still goes back. With Reduce Motion on, nothing slides: the pages fade across each other.
- **The switch** (`EventPagesSwitch`): its thumb is wherever the pages are while they turn. While photos upload, the Photos half carries a small ring, so it shows from Details too (V2PhotosUploadingEvent).
- **The folding top** (V2PhotosScrolled): as a page scrolls, the heading fades and scrolls away, the switch stays under the top bar, and the bar takes the event's name. On the Photos page the bar gains "+" for adding.
- **The Photos page** (`EventPhotosPage`): the count line ("12 photos from Sam and you"), Add, and the grid edge to edge, newest first, live. Its states: loading, empty (past and not yet past), the error with Try again, offline, full, cancelled, Part E's locked card and Part E's line once Rounds+ has ended.
- **Adding** (V2PhotosAdd, V2PhotosPicker, V2PhotosCamera): Add opens a sheet with "Choose photos" (up to 20, the phone's picker) and "Take a photo" (the phone's camera). What comes back goes to Part A's upload queue.
- **Uploading and failed** (V2PhotosUploading, V2PhotosFailed; Motion 54): each photo shows at once, dimmed under a ring, then pops in as it lands. A card over the grid says how many are on their way; when some fail it says so with Try again, and a failed tile retries on a tap. A photo the server refused for good gets Remove.
- **Opening an event on Photos:** `EventPhotosScreen(eventId)` is the event screen starting on Photos, and `openEventPhotos(context, tabRoot: …, eventId: …)` in `lib/features/events/event_navigation.dart` goes there.
- **Who gets the Photos page** is one rule in `event_photos_access.dart`: see B2 to B5.
- **Tests:** 105 in `test/features/photos/event/`. The pages and switch (21), the Photos page and adding (20), the upload states (10), the entries (8), the access rule (9), and four screens on three phones at three text sizes (36), with the event's name, the switch, every button and the first photo reachable at each.

Every file this part touched that it didn't create:

| File | Why |
| --- | --- |
| `lib/features/event/event_screen.dart` | Holds the two pages when the event has a Photos page, the folding bar, opening on Photos, adding |
| `lib/features/event/event_page.dart`, `past_event_page.dart` | Each takes the pages' top and puts the heading in its own scroll. Their headings became `EventPageHeading` and `PastEventHeading`, so the pages can draw them. With no Photos page they build as before |
| `lib/features/event/event_skeleton.dart` | The Photos page's shape while an event opened on Photos loads |
| `lib/features/events/event_navigation.dart` | `openEventPhotos` |
| `lib/features/photos/event/event_photos_screen.dart` | Part A's empty screen, filled in |
| `lib/l10n/app_en.arb`, `lib/l10n/generated/` | This part's block, under `photosEvent` |
| `test/features/event/event_test_kit.dart` | The kit's group never had Rounds+ (see "For the Join") |

## What was left out, and why

- **The open photo** (Motion 53) is Part C's. A tile calls `openPhoto`; the page puts a `PhotoPlacesScope` round its photos.
- **The locked card and the lapsed line** are Part E's. Both are placed; on this branch they are still Part A's empty ones.
- **Goldens and board shots.** They are the Join's.
- **A route to an event's Photos from the Money tab.** Part D found the groundwork has none; `app_tabs.dart` isn't this part's. The Join adds it if the album can be reached there.
- **Real upload progress.** See B1.

## Schema changes

None.

## Decisions made along the way

All defaults, waiting on Caleb.

- **B1:** **the ring fills by step, not by bytes.** Supabase's client doesn't report how much of a file is up. Waiting is empty, making smaller is a quarter, uploading is six tenths, landed is full. The ring on the switch is the share of the lot that has landed.
- **B2:** **with Rounds+, every event has the Photos page,** a date poll too. A cancelled event has it only while it has photos, and takes no more.
- **B3:** **a group that never had Rounds+ gets the locked page on past events only.** An upcoming event there has no switch and looks as it does today (Done when 8).
- **B4:** **once Rounds+ has ended:** an event with photos keeps its Photos page, with the line; a past event with none gets the locked page; an upcoming one with none has no Photos page.
- **B5:** **if the pass can't be read, the event opens without a Photos page** until the next pull down, rather than failing the whole event.
- **B6:** **"full" is 300, checked on the phone before the picker opens** (`EventPagesAmounts.eventHolds`). The server has the last word.
- **B7:** **uploads show first, last added first,** ahead of the photos everyone sees.
- **B8:** **a friend's photo that arrives while you are scrolled down waits** until you are back at the top, so the grid doesn't move under a finger.
- **B9:** **the heading folds on Details too,** not only on Photos, so the two pages behave alike.
- **B10:** **"+" sits before More in the folded bar, on Photos only.** The folded name runs to two lines.
- **B11:** **an empty Photos page on an event that isn't past yet uses the "while it's on" words.**
- **B12:** **no "All 12 added" line held on screen** after a lot lands. The card goes when the last one lands.
- **B13:** **the heading doesn't snap open or shut** when a scroll stops half way.
- **B14:** **the shared button, not the boards' own pills.** Add is `AppButton` small with the plus; Try again and Remove are small on the card; Add photos is medium. As Part E did.
- **B15:** **the card's button drops under its words** when both don't fit on a line.
- **B16:** **at the largest text sizes the switch scrolls away with the heading** when the two would take more than a quarter of the page (`EventPagesAmounts.switchStaysUnder`). Pinned, it left a date poll's rows nowhere to be tapped.
- **B17:** **the top bar of a two-page event is always as tall as the taller of its two faces.** They differ only at large text, where the page would otherwise jump as the name arrives.
- **B18:** **the heading is part of each page's scroll,** and is drawn over the pages only while they turn. So it scrolls, is read once by a screen reader, and can be taller than the screen.
- **B19:** **in the folded bar, a name with a word wider than the room between the buttons goes under them,** across the bar, still two lines at most. It happens only at the largest text sizes, and keeps the word whole.
- **B20:** **the locked card and the line sit in the page's side margins,** the card `space-1` under the switch's `space-3`, the line with `space-4` under it, as Part E asked.
- **B21:** the amounts the boards draw that no token names are in `event_pages_amounts.dart`, in this part's folder. The Join may move them into `photo_amounts.dart`, which isn't this part's.

## Names added or changed

None in `docs/names.json`. In the code, `EventPage` and `PastEventPage` each gave their heading a name of its own (`EventPageHeading`, `PastEventHeading`); nothing was renamed.

## For the Join

- **Every test that opens an event now runs it with two pages, unless it says otherwise.** `FakeEventPhotos()` gives every group Rounds+ by default, and `pumpApp` uses it. `EventWorld` (`test/features/event/event_test_kit.dart`) now passes a group that never had it, so the event's own tests run as they did. The poll tests keep the default, so they run with two pages, and pass.
- **Goldens change** for shipped event screens drawn through the harness's default: each gains the switch. A free group's past event gains the switch and the locked page, by the plan. List them under "Look changes". The failing shots on this branch are in "Checks".
- **The locked page and the line** are found in this part's tests with `skipOffstage: false`, since Part A's are empty. With Part E's in, those finders can drop it.
- **Words:** this part's block is the `photosEvent` keys, before `photoOpenSave`. Make `lib/l10n/generated/` again after merging every block.
- **The Money tab** has no event Photos route (above).

## Known bugs and rough edges

- **The ring isn't real progress** (B1). A large photo on a slow connection sits at six tenths until it lands.
- **A photo still uploading when the app is closed is lost** (Part A's). The page shows nothing for it on the next open.
- **At the largest text on the smallest phone the heading alone is taller than the screen.** It scrolls, and the switch goes with it (B16); getting to Photos from the bottom of a long Details page means scrolling back up or swiping. With a long name the folded bar there takes about a third of the screen (B17, B19).
- **The switch's ring and each tile's ring move in steps** (B1), with the token's ease between them.

## Done-when checks

| Line | Result | How |
| --- | --- | --- |
| 1. A member adds photos and another sees them in seconds | Passed in tests; phones at the close | Adding lands a photo on the page through Part A's queue and fake store; a friend's live photo appears. Two phones: the close |
| 6. Screens match their boards, light and dark, and the motions play | Built to the boards; goldens and the by-eye check are the Join's | The widget tests check each part's place, the fold, the pop and Reduce Motion's crossfade. B14 to B19 are where it differs from a board |
| 8. Swipe and tap both change page, the left edge goes back, a free group's upcoming event is unchanged | Passed | `event_pages_test.dart`: each by name |

## Phone steps

For the close, once the Join has merged every part:

1. In a group with Rounds+, open a past event. Swipe to Photos and back; tap each half of the switch; swipe from the left edge on Details: it goes back.
2. On Photos, tap Add, choose five photos. Each shows at once under a ring and pops in; the switch shows a ring from Details. On a second phone, the photos arrive within a few seconds.
3. Turn on Airplane Mode and add two more: they wait under a clock, and go up when the connection returns.
4. Scroll the Photos page: the heading fades, the switch stays, the bar takes the event's name and "+".
5. In a group that never had Rounds+, open an upcoming event: no switch, as today. Open a past one: Photos shows the locked card.
6. With Reduce Motion on, turn the pages: they fade. At the largest text size, on the smallest phone you have: nothing is cut, and a date poll can still be voted on.

## Checks

- `python3 scripts/check_all.py`: clean.
- `flutter analyze` on `lib` and this part's tests: no issues.
- Flutter tests: this part's 105 pass. With the event, events and poll tests, 1,053 pass on the finished code.
- The whole suite: 7,398 passed, 25 were skipped as they are on `dev`, and 26 failed:
  - **24 are board shots,** which are the Join's: `MvpEvent`, `MvpEventMenu`, `MvpEventPast`, `MvpPoll`, `MvpPollHost`, `MvpPollPick`, `MvpPollSet`, `MvpSantaEvent`, `MvpSantaEventAsk`, `V2CostEvent`, `V2CostPay` and `V2NudgeEvent`, each light and dark. Each is an event drawn with the harness's default, a group with Rounds+, so it gains the switch (see "For the Join").
  - **Two were the long name in the folded bar** at the largest text on the smallest phone (B19): an older test in `test/features/events/past_and_coming_up_sizes_test.dart` found it, and this part's own new test ran while the fix was being written. Both pass on the finished code, in the 1,053 above. The whole suite wasn't run a second time after that fix, which changed one file, `event_pages_bar.dart`.
- No `/design-check` was run: the Join draws the screens against their boards, with Part E's card and line in place.
- No migration, so no database tests.
