# Photos piece 1 · Part E · Locked and lapsed states

Built Dec 25, 2026 on `photos-1/locked`, from the approved `docs/sprints/photos-plan.md` (approved by Caleb on Dec 25, 2026), piece `photos-1`, Part E. Cut from `photos-1/server` at `51e3390` (Part A, pull request 167, not merged into `dev` when this was built). No pull request of its own: the Join merges Parts B to E into "Photos 1 · Event photos and the album".

The close folds this note into `docs/sprints/photos-1.md`.

## What was built

Builds 7 and the line of Builds 8. Two widgets other parts place, and no screen of its own.

- **The locked Photos page** (V2PhotosLocked), `lib/features/photos/locked/photos_locked_page.dart`: `PhotosLockedPage(groupId)`. One card: the Rounds+ chip with its padlock, three sample pictures a little faded under a padlock, "Keep this night’s photos", what the pass does and how many people one pass covers, and See Rounds+.
- **The sample pictures**, `assets/photos/example_bonfire.jpg`, `example_friends.jpg`, `example_smore.jpg`: the board's own three, made from the board's drawing script, each already cut square the way the board frames it, 360 pixels, 32 KB together. Drawn, not photographs of anyone.
- **The line after Rounds+ ends** (V2PhotosLapsed, V2AlbumLapsed), `locked/photos_lapsed_line.dart`: `PhotosLapsedLine(groupId, endedAt)`. "Rounds+ ended on Mar 3", "You can still see and save every photo." and Renew, on `sunny-tint`.
- **Where See Rounds+ and Renew go**, `locked/open_rounds_plus.dart`: Group settings, until the Buy screen exists (Decided 12).
- **Words:** nine, in the `photosLocked` block at the end of `app_en.arb`.
- **Tests:** `test/features/photos/locked/photos_locked_test.dart`, 27.

## What was left out, and why

- **Goldens and board shots.** The Join owns `test/goldens/`, `test/board_shots/` and `docs/built-boards.json`.
- **Stopping adding once Rounds+ has ended** (Builds 8). The server already refuses; hiding Add is the Photos page's, Part B.
- **The Buy screen.** `plus-1` Parts B and C, not drawn yet.
- **A locked album.** The canvas's defaults give a free group no album at all, so there is nothing locked to draw there.

## Schema changes

None.

## Decisions made along the way

All defaults, waiting on Caleb, unless they say otherwise.

- **E1:** **See Rounds+ and Renew open Group settings** (Decided 12, the plan's). For the selected group that is Group settings as the Crew tab opens it, so the app moves to Crew and Back reads Crew. An event open in Home or Events stays open under its own tab (tested); one opened inside the Crew tab is closed by it. Opening the settings over the page instead would keep the place every time, but that page's Back reads “Your groups” (it is Your groups' route). For a group that isn't the selected one, which only the album can reach, that group's settings open over the page without switching to it.
- **E2:** **the board's words are kept as drawn: "Keep this night’s photos".** They read "night" on a brunch too. The page is given the group and not the event, so it can't tell. "Keep this event’s photos" would fit every event; it is Caleb's to change.
- **E3:** **"One pass covers all 8 of you" counts the group's members.** Two reads "both of you". A group of one, and the moment before the groups are read, leave the sentence out.
- **E4:** **the day Rounds+ ended is the day the phone's calendar read then,** written as the group selector writes days ("Mar 3", by the phone's region), with its year once that isn't this year ("Mar 3, 2025"): photos are kept for years, and the board only draws this year's. With no day known it reads "Rounds+ ended".
- **E5:** **the shared button decides the buttons' shape.** The board draws See Rounds+ with `radius-md` corners; the app's medium button is a pill (Button README), stretched across the card as the birthday card's is. The board draws Renew 32 points tall with `space-3` at its sides; the app's small button has `space-4` and keeps a 44 point tap target, which makes the line 68 points tall where the board's is 62. Part B's Add photos and Try again meet the same two differences.
- **E6:** **both padlocks are `icon-sm` (18).** The board draws 14 in the chip and 20 in the circle. `AppChip` draws its own check at `icon-sm`, and an icon in a round button is `icon-sm` too. This part can't add amounts to `lib/core/theme/photo_amounts.dart`; if the board's sizes are wanted, the Join adds two amounts there.
- **E7:** **the chip is this part's own widget,** `RoundsPlusChip`, in `locked/`. `AppChip` has a check and no other icon, and `lib/core/widgets/` isn't this part's. When `plus-1` draws the pass's own locked state, it should move there and be shared.
- **E8:** **Renew goes under the words** once they wouldn't fit beside it, at the largest text, as rows do (`TextAndEnd`).
- **E9:** the pass's name is written "Rounds+" in the strings, as Part A's "See Rounds+" is. `plus-1` decides whether it comes from the app config.
- **E10:** the pictures were cut square before they went in the app, so the app does no positioning: the marshmallow is the board's `45% 40%` at 1.3 times.

## Names added or changed

None in `docs/names.json`.

## For the other parts

- **Part B, the locked page:** `PhotosLockedPage(groupId: …)` is the card alone. It takes the width it is given, is as tall as its content and doesn't scroll: put it in the page's own scroll view, inside the page's `space-4` margins, `space-1` under the switch's `space-3` (so `space-4` in all). Show it when `photosPassProvider(groupId)` says `never` on a past event.
- **Parts B and D, the line:** `PhotosLapsedLine(groupId: …, endedAt: pass.endedAt)` while the pass says `lapsed`. It carries no margin: `space-4` under it on the Photos page, `space-3` in the album, as the boards draw.
- **`plus-1`:** `openRoundsPlus(context, ref, groupId)` in `locked/open_rounds_plus.dart` is the one place to point at the Buy screen. Its two tests ("until the Buy screen is there") change with it.
- **The Join:** this part changed only `lib/features/photos/locked/`, `assets/photos/`, its tests, the end of `app_en.arb` and `lib/l10n/generated/` (make it again after merging every block). `assets/photos/.gitkeep` is Part A's and can go now the folder has files; it wasn't removed here.
- **Board shots:** the sample pictures load from the app's assets, so a golden needs them read before it is taken (`precacheImage` inside `tester.runAsync`), or the three squares come out `fill`.

## Known bugs and rough edges

- **The lapsed line is 6 points taller than its board** (E5).
- **After See Rounds+, getting back to the event means tapping its tab** (E1). The Buy screen will open over the page instead.
- The count on the locked page is as fresh as the group selector's list; someone who joined a minute ago may not be counted yet.

## Done-when checks

| Line | Result | How |
| --- | --- | --- |
| 3. A free group can't upload, by the server's rule | Part A's | This part only draws the page that says so |
| 6. Screens match their boards, light and dark | Passed for these two, bar E5 and E6 | Drawn at the boards' 390 wide, light and dark, and compared by eye with V2PhotosLocked and V2PhotosLapsed; the widget tests check each part's place and colour. Goldens: the Join |
| 8. A free group's upcoming event looks as it does today | Part B's | The locked page is only placed on past events |

## Phone steps

For the close, once the Join has placed both:

1. As a member of a group that never had Rounds+, open a past event and swipe to Photos: the card shows three sample pictures under a padlock, and the last sentence counts your group right. Tap See Rounds+: Group settings opens.
2. In a group whose pass was set to ended (`select public.set_test_plus('<group id>', 'lapsed')` on staging), open a past event's Photos and the album: the sunny line reads the right day, photos still open and save, and Renew opens Group settings.
3. Both again in dark, and at the largest text size: nothing is cut, and Renew sits under the words.

## Checks

- `python3 scripts/check_all.py`: clean.
- `flutter analyze` on this part's files: no issues.
- Flutter tests: this part's 27 pass. The whole suite: 7,346 passed and 25 were skipped, as they are on `dev`. A first run, made while other test runs shared the machine, had one failure among 7,345 whose name was lost with the output; it didn't repeat in the second run, on the finished code.
- `/design-check` (`reviewer`, Dec 25): no must-fix. It found every part of both boards there, in order, with the boards' tokens, bar E5 and E6. Its should-fixes, all taken: the group's count was read without its type; a day from another year read like this year's (E4); the tests checked no colour or text style, nothing in dark and nothing a screen reader hears on the line. It also asked whether See Rounds+ should open over the page rather than move to Crew: kept as E1 says, with a test of what stays open.
- No migration, so no database tests.
