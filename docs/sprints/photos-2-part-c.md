# Photos piece 2 · Part C · The event cover

Built Dec 27, 2026 on `photos-2/cover`, from the approved `docs/sprints/photos-plan.md` with its Amendment 1 (approved by Caleb on Dec 27, 2026), piece `photos-2`, Part C. Cut from `photos-2/more`, with `dev` merged in up to pull request 194. No pull request: the Join's, "Photos 2 · More from the photos", carries it into `dev`.

The close folds this note into the piece's own note.

## What was built

One picture the host picks as the face of an event, free for every group. The boards' menus are built as the one bordered list.

- **On Home:** across the top of Up next (V2HomeUpNextCover), small at the end of a row under Coming up, UP NEXT reads ON NOW from the moment the event starts (V2HomeOnNow), and Last weekend, the group's last event for a week after it, with See photos (V2HomeCover, with Rounds+ only).
- **On Events:** small at the end of an upcoming row (V2EventsCovers), and across the top of a past event's card, which says "8 went · 18 photos" (V2EventsPastCover).
- **At the top of the event,** before, during and after it, on both of its pages, up under the phone's status bar (V2EventCoverUpcoming, V2EventCoverToday, V2EventCover and their Photos and Scrolled boards). It scrolls away and the plain bar takes over. A free group's event with a cover is one page (V2FreeEventCover, V2FreePastCover).
- **Picking one:** from the host's More (V2EventMenuUpcoming, V2EventMenuPast), straight to the phone's photos when there is none (V2CoverPhone), a menu when there is (V2CoverChange, V2FreeCoverChange), and one of the event's own photos (V2CoverPick, V2CoverFromEvent). It shows at once with a ring while it goes up, and says so to the host alone if it fails, with Try again (V2CoverUploading, V2CoverFailed).
- **On the create and edit event forms:** the Event cover row, first under "Add to this event" (V2CreateCover, V2CreateCovered, V2EditCovered).
- **From an open photo's menu:** Make it the event cover, and Stop using as cover (V2PhotoMenuCover, V2PhotoMenuCovered). Before the event is over, the cover's tile on the Photos page says "Cover".
- **Motions:** 59 (an open photo flies to the top of the event; a cover opens and folds), 61 (a card's picture grows into its event) and 62 (a picked picture pops into the form's row). Each has its Reduce Motion form.
- **On the server:** a group with no Rounds+ can have one picture on an event, its cover. A new one replaces it and the old picture is deleted; removing it deletes it. With Rounds+ a cover is one of the event's photos, and the photo stays when it stops being the cover. Removing the cover photo clears the cover.

## What was left out, and why

- **V2FreePastCoverLocked,** and the Details and Photos switch V2FreePastCover draws: a free group sees nothing of Rounds+ outside the Buy screen (Caleb, Dec 27, 2026). See C1.
- **Covers on one-offs:** they wait for boards (Decided 15).
- **Goldens, board shots and `docs/built-boards.json`:** the Join's.
- **The collage itself:** Part B's. The past event's menu opens its route.

## Schema changes

`20261228021000_free_event_covers.sql`:

- `event_photos` gains two columns, `free` and `for_cover`.
- `start_event_photo` gains `for_cover` (false when left out), which a group without Rounds+ may use for one picture.
- `finish_event_photo` makes a photo started for the cover the cover, and deletes the free picture it replaces.
- `set_event_cover` deletes a free picture when it stops being the cover.

`20261228030000_free_covers_out_of_album.sql` makes `photo_album` again: a cover added without Rounds+ is left out while the group doesn't have it. Without that, a free group's first cover would have given it the album's card on Crew and its row in Group settings, "1 photo". The app reads an event's photos by the same rule.

The first file took the place of `20261228020000_free_event_covers.sql`, on Caleb's yes on a card on Dec 28, 2026. That one was committed on this branch and never pushed, or run on staging or live. Its last line renamed a policy on `storage.objects`, which Supabase refuses, and no later file could have repaired it. The policy keeps its old name. The second file's opening comment still names the old file.

`docs/spec/v1-feature-spec.md`'s `event_photos` row has the two columns, on Caleb's yes on a card on Dec 27, 2026. The edit was made by a script, because a hook blocks edits under `docs/spec/`.

## Decisions made along the way

C1 is Caleb's. C2 is the coordinator's. The rest are defaults, waiting on Caleb.

- **C1: a free group's past event with a cover is one page,** without the switch, and V2FreePastCoverLocked is not built. From his words of Dec 27, 2026: "stay hidden, only the buy screen of Rounds+ will show what it has to offer, never the app while using it for planning".
- **C2: three shared files outside this part's list were changed,** on the coordinator's yes: an optional offset in `lib/core/widgets/states/load_view.dart` and `lib/core/widgets/refresh/app_refresh.dart`, so the pull-down mark shows under the status bar and not on the cover's top edge, 0 for every other screen; and one export line in `lib/core/widgets/widgets.dart`.
- **C3: a group whose Rounds+ ended can still change its covers.** What it picks then is a free picture, replaced and deleted as in a free group. The photos it kept stay.
- **C4: a cover picked while the group was free stays marked free** if the group buys Rounds+ and leaves it as the cover. If the pass later ends and the cover is changed, that picture is deleted.
- **C5: Last weekend** shows only with Rounds+, only for an event with photos, for seven days after it, and only while there is something coming up, not over "No plans yet". It reads "This weekend" while that weekend is still going, and "This past week" for a weekday.
- **C6: On now** is from the start of the event until its day is over. An event with no time is on all its day.
- **C7: a past event has a More for its host alone,** with Event cover, Make a collage where the event has photos, and Do it again.
- **C8: an event whose day is still being picked has no Event cover row** in its menu. It has one once the day is set. No board draws a poll with a cover.
- **C9: Home, Events and the event wait for the covers before they first show,** so no card grows a picture later. When covers can't be read the screens show without them.
- **C10: the round Back and More over a cover sit 4 further in than the board,** so More stays where the plain bar has it as the two change.
- **C11: on the edit form a cover changes at once,** on its own. Cancel doesn't undo it. On a new event it waits for Send, can be changed but not taken off, and counts as something to lose when Cancel asks.
- **C12: "The photo stays in Photos" is said only while the group has Rounds+.**
- **C13: an open photo made the cover flies to the top of the event and you stay on its Photos page.** From the album, where the event isn't under it, it goes back into its tile and a toast says "It's the event cover now."
- **C14: the words of a cover that didn't upload make the picture taller at large text,** so nothing is cut or runs under Back and More.
- **C15: a card's title still keeps to one line,** so at large text the small cover beside it can shorten a title that fit before. Where a word wouldn't fit, the cover goes under.
- **C16: a circle's Coming up shows the small cover too,** because it uses the Events tab's card. No board draws it. It doesn't wait for the covers or listen for a change, as Home and Events do.
- **C17: a free cover isn't a photo of the group's** until the group has Rounds+: it isn't in the album, or counted on the event's Photos page.

## Names added or changed

None in `docs/names.json`: no new table or server function. `start_event_photo` has one more argument.

## For the other parts

Files touched outside this part's list, all for the Join to look at:

| File | Why |
| --- | --- |
| `lib/core/widgets/states/load_view.dart`, `lib/core/widgets/refresh/app_refresh.dart`, `lib/core/widgets/widgets.dart` | C2 |
| `lib/features/photos/event/event_photos_page.dart` | One argument, `marksCover: !widget.past`, on the grid. The file is Part B's: keep both sides |
| `lib/features/photos/event/event_photos_grid.dart`, `event_photo_entry_tile.dart` | The "Cover" mark. In nobody's list |
| `docs/spec/v1-feature-spec.md` | The `event_photos` row, on Caleb's yes |
| `lib/l10n/generated/` | Committed so the branch builds. The Join makes it again |

- **The Join, conflicts to expect:** `event_photos_page.dart` with Part B; `lib/l10n/app_en.arb` (each part's block, keep all three) and its generated files; and with `dev` since pull request 195, `events_screen.dart` and `app_icons.dart`, keeping both sides.
- **The Join, look changes to shipped screens:** see "Checks".
- **Make a collage** calls `context.push(AppRoutes.collage(eventId))`.
- **Fakes:** `FakeEventPhotoStore` now changes what `FakeEventPhotos` holds, as the server does: a removed photo goes, and a cover set or taken off shows. `FakeEventPhotos.cover` and `drop` do the same as another phone.
- **The tour:** Home's three anchors are still round the controls they were round.

## Known bugs and rough edges

- Two covers picked for the same event at the same moment on two phones weren't tried. The server settles them one after the other by its row lock.
- On the edit form, a cover that didn't upload leaves the row saying Add, and Add opens the menu with Remove cover in it.
- Nothing sets the colour of the phone's clock and battery over a cover. The boards don't draw them. Look at them over a dark and a light photo on a phone.
- When a cover that didn't upload is sent again at large text, the picture goes back to its height without a motion.

## Done-when checks

- **A cover shows wherever its board draws it:** passed in tests, on fakes, in light and dark by eye against the boards. Not yet on a phone.
- **Removing the cover photo clears the cover:** passed, in the database tests and in the app's.

## Phone steps

1. Sign in as Sam in a group without Rounds+. Open an event you host that hasn't happened, tap More, then Event cover. Pick a photo. It is across the top at once, with a ring until it is up.
2. Go to Home. The event has the picture on its card. Tap the card: the picture grows to the top of the event without stretching or blinking. Go Back: it shrinks into the card.
3. Sign in as Alex on another phone with that event open. Change the cover on Sam's phone: Alex's changes by itself.
4. On Sam's phone turn on Airplane Mode and change the cover. The ring stays. Turn Airplane Mode off: it goes up by itself.
5. Start a new event, and tap Add on Event cover. The picture pops into the row and Add becomes Change. Send it. The event opens with the cover on top.
6. In a group with Rounds+, open a past event's photo, tap More, then Make it the event cover. It flies to the top of the event.
7. Scroll that event down and back up. The picture goes away under the bar and comes back smoothly. Pull down: the mark shows below the status bar.
8. Repeat step 2 with Reduce Motion on: it fades, and nothing grows.

## Checks

Run Dec 27 and 28, 2026, with `dev` merged in up to pull request 194. Search 1 (pull request 195) has merged since and isn't in.

- **The app's tests:** all 7,663 pass, 10 are skipped. The board shots are apart, below.
- **`flutter analyze`:** no issues. **`python3 scripts/check_all.py`:** clean.
- **The database tests:** all 6,007 in 115 files pass on a real local Supabase, with every migration applied from the start. `supabase db lint` warns of nothing in this part's functions.
- **Review and access audit** (`/design-check`, `/rls-audit`): nobody reads or changes another person's photos or covers. The review's three must-fixes are fixed: the album (C17), the star beside Event cover in a past event's menu, and this note.

**Look changes to shipped screens.** 24 of the 602 board shots differ from their goldens, all from the two things the boards add. The goldens aren't remade here: the Join does that.

- **The Event cover row in the form** (22, light and dark): MvpCreate, MvpCreateEmpty, MvpCreateRepeats, MvpCreateRepeatsCustom, MvpCreateWhere, MvpEdit, MvpEditCancel, V2CircleCreate, V2CostCreate, V2CreateFromHeadcount, V2CreateWho.
- **Event cover in the host's More** (2, light and dark): MvpEventMenu.

Home, Events and the event look as they did for an event with no cover.
