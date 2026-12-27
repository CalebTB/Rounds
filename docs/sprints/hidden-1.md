# Hidden piece 1 · Free groups see nothing about Rounds+

Built Dec 27, 2026 on `hidden-1/free-groups`, one pull request into `dev`: "Hidden 1 · Free groups see nothing about Rounds+". It is a piece of one part, so the same pull request closes it, and this is both its part note and its closing note. A piece has no sprint tag. It ships with 2.0.

Plan: [`hidden-plan.md`](hidden-plan.md), approved by Caleb on Dec 27, 2026, 4:27 PM Central (card "Approve, plain line"), after "stay hidden, only the buy screen of Rounds+ will show what it has to offer, never the app while using it for planning" (4:17 PM Central). The same file holds the hand-out for `themes-1` Part C, which is another thread's.

Phone steps: [`hidden-1-phone-steps.md`](hidden-1-phone-steps.md). Nothing has been run on a phone.

## What was built

| Builds | What it is now | Where |
| --- | --- | --- |
| 1 | A past event in a group without Rounds+ is its Details alone, with no switch and nothing to swipe to. The same for a group whose Rounds+ ended, on an event with no photos | `lib/features/photos/event/event_photos_access.dart` |
| 2 | Settings has no App icon row until one of the person's groups has Rounds+. It answers from what the phone remembers, and it comes and goes by itself while Settings is open | `lib/features/settings/settings_app_icon_row.dart`, `appIconShownProvider` and `liveAppIconShownProvider` in `lib/features/app_icon/app_icon_providers.dart` |
| 3 | The icon picker has no card, padlocks or See Rounds+. If Rounds+ ends while it is open, it goes back to Settings | `lib/features/app_icon/app_icon_screen.dart` |
| 4 | "Rounds+ ended on Mar 3. You can still see and save every photo." has no Renew (`V2PhotosLapsed`, `V2AlbumLapsed`) | `lib/features/photos/locked/photos_lapsed_line.dart` |
| 5 | The Album row in Group settings shows with Rounds+, or while there are photos | `lib/features/photos/album/album_manage_row.dart` |
| 6 | Two tests keep it so, below | `test/l10n/rounds_plus_words_test.dart`, `test/features/rounds_plus/free_group_sees_nothing_test.dart` |

**The two tests.** The first lists every sentence in the strings file that says Rounds+ or Renew, with why it may and the files that may use it. A new sentence, or a listed one used in another file, fails until it is put on the list on purpose. The second opens Home, an upcoming and a past event, Crew, Group settings, Settings and the crew chat as a free group's owner and as a member, and looks through every word drawn or read out. It also looks for a padlock, a Photos page waiting beside the event, the Album row and the App icon row. It is run once on a group whose Rounds+ ended too, where it must find the words.

**Taken out:** `photos_locked_page.dart`, `photos_locked_examples.dart`, `rounds_plus_chip.dart` and `app_icon_locked_card.dart`, the ten sentences the plan lists, the amounts only the locks used, and the way into Group settings under App icon.

## What was left out, and why

- **The plan's "Not yet":** the Rounds+ row in Group settings and the Buy screen are `plus-1`'s. Until they exist a free group sees nothing about Rounds+ anywhere.
- **`openRoundsPlus`** (`lib/features/photos/locked/open_rounds_plus.dart`) stays, with one caller left: the crew chat's locked line. `plus-1` B points it at the Buy screen.
- **`assets/photos/`** stays, as the plan says: the board shots use the three pictures, and the Buy screen needs examples.
- **`photos-plan.md`** isn't among the plans this pull request brings. `photos-2/more` already changes it, and its Join takes it.

## Schema changes

None.

## Decisions made along the way

Defaults, each waiting on Caleb.

- **H1.** The picker leaves only on the server's word that Rounds+ has ended, never on a failed or slow answer. If another page is over it at that moment, it leaves once it is back in front.
- **H2.** The App icon row goes by what the phone remembers and the picker by the server. If a pass ran out while the phone was away, the row can still show for a moment; tapping it then opens the picker and comes straight back, and the row goes.
- **H3.** In a group whose Rounds+ ended, taking away an event's last photo takes the Photos page with it, and the event shows its Details.
- **H4.** The past event's own picture (`MvpEventPast`) loses the switch it had gained in `photos-1`, since its group has no Rounds+. The plan's list of goldens didn't name it; Builds 1 makes it so.

**Design files** changed by script, in one commit that starts "Design:", on Caleb's yes to the plan, which names them: `V2PhotosLocked` and `V2AppIconLocked` went with their dark twins, their rows left `design/INDEX.md` and `design/index.json`, `V2PhotosLapsed` and `V2AlbumLapsed` came again from the Rounds · Photos canvas (only Renew is gone), and the two introductions in `INDEX.md` say hidden where they said locked.

## Names added or changed

None in `docs/names.json`.

## For the other parts

- **`photos-2` B and C:** `EventPhotosAccess.of` no longer takes `past`, and `EventPhotosAccess` has no `page`, `groupId` or locked kind: null means Details alone. `event_photos_page.dart` lost the branch at the top of `build`; `event_screen.dart` reads `access != null` where it compared with the locked kind.
- **`themes-1` C:** `app_routes.dart` and `app_tabs.dart` are free once this is merged. Its row shows and hides the way the App icon row does: `WhileShown` round the row, and `groupHasPlusProvider` for the answer.
- **Any new sentence that says Rounds+ or Renew,** `plus-1`'s and `plus-3`'s too, goes on the list in `test/l10n/rounds_plus_words_test.dart` in the same change.
- **Touched outside the plan's list,** all because of what went: `album_title.dart` and `photo_album_screen.dart` no longer pass the group's id to the line, and comments in `photos_pass.dart`, `photo_grid.dart`, `app_icon_pass.dart` and `app_icons.dart`.

## Known bugs and rough edges

- **An upload that failed because Rounds+ ended can lose its message.** "Rounds+ has ended for this group." sits under the photo that failed, on the Photos page. If the event has no other photo, the page goes at the next refresh and the message with it. Before this piece the locked card took its place in the same way.
- **No caller left:** `AppIcons.lock` with its picture, and `AppIconChoice.withPlus`. They wait for `/prune`.
- **The words test reads the strings file only.** "Rounds Plus" spelled out, or the words of a push, get past it.

## Done-when checks

"Passed" means in the tests. No line has been run on a phone.

1. **A free group's past event has no switch and swiping does nothing.** Passed: `event_pages_test.dart`, "who has two pages"; `event_photos_access_test.dart`. **Not run:** phone step 1.
2. **Settings has no App icon row; with Rounds+ it appears; when it ends it goes, and the icon is Standard at the next open.** Passed: `app_icon_screen_test.dart` and `app_icon_return_test.dart`. **Not run:** phone step 2.
3. **A group whose Rounds+ ended still sees and saves every photo.** Passed: `event_photos_page_test.dart`, `photos_lapsed_line_test.dart` and the album's tests. **Not run:** phone step 3.
4. **Builds 6's two tests pass.** Passed.
5. **No golden changes but those listed under "Look changes".** Passed: every board shot was made again, and only these moved: `V2PhotosLapsed`, `V2AlbumLapsed` and `MvpEventPast`, with their dark twins. `V2PhotosLocked` and `V2AppIconLocked` are gone, light and dark.

## Checks

On the branch with `dev` at `0ff411a` in it, Dec 27, 2026:

- `python3 scripts/check_all.py`: clean (2,419 Dart files, 304 built boards, the tour's nine stops). `python3 scripts/selftest.py`: 174 of 174. `flutter analyze` (Flutter 3.50.4, CI's): no issues.
- The tests round the piece: 1,268 pass (photos, app icons, settings, Group settings, the event screens, navigation, strings, theme and docs). The whole suite runs on GitHub.
- The review (`reviewer`) against the plan: no must-fix, every Builds line there, nothing from "Not yet". It asked for more in the free group's test, for a test of the last photo going (H3) and for the padlock's comment, all done here, and found the lost upload message above.
- No access audit: nothing on the server changes.

**The tour.** No stop changes. Decided 8 in the plan: no tour stop is ever about Rounds+.
