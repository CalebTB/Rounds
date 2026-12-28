# Plus 1 · Part C · The pass in Group settings

Built December 28, 2026 on `plus-1/pass-rows`, with `dev` as of 11:16 AM Central in it (pull request 199, the theme picker, and 200 included). No pull request of its own: the Join (`plus-1/pass`) brings it into `dev` with Part B. From `docs/sprints/plus-plan.md`, `plus-1` Part C.

The close folds this note into the piece's note.

## What was built

- **The Rounds+ row on top of Group settings** (Builds 4 and 6), for every member (`ManagePlusRow`). A group without it reads the one word and opens the Buy screen (`V2PlusManageFree`, `V2PlusDroidManageFree`). While the group has it: On, who it is on and until when, opening the pass page (`V2PlusManageOn`, `V2PlusManageMember`). Once it has ended: the yellow line, whose Renew opens the Buy screen (`V2PlusManageLapsed`).
- **The pass page** (Builds 7) in all its states: `V2PlusPass`, `V2PlusPassMember`, `V2PlusPassGrace`, `V2PlusPassEnding`, `V2PlusPassLeft`, `V2PlusDroidPass`, and with the buyer's account gone (Decided 17).
- **Motion 68.** The row stays plain until the Buy screen is down, then On pops in and its line opens. Reduce Motion fades. Nothing plays on anyone else's phone or when Rounds+ ends.
- **Test pass** (the debug half of Builds 8), under the row and at the foot of the pass page: Off, Active, Grace, Lapsed. `scripts/check_release_guards.py` keeps it out of a release build, with three cases in `scripts/selftest.py`.

## What was left out, and why

- The pass page's **Theme line**: the plan gives it to the Join. `themes-1` (pull request 199) merged as this part finished, so the Join can add it.
- **Goldens for the new boards** and their rows in `docs/built-boards.json`: the Join's.
- `lib/core/theme/plus_pass_amounts.dart` wasn't needed: every size on these boards is a token already.

## Schema changes

None.

## Decisions made along the way

All are defaults, waiting on Caleb.

- **C1: The plain row shows until the pass is known.** In a group whose Rounds+ has ended, the first visit after opening the app can show the plain row for a moment before the yellow line. Offline it stays plain. Both open the Buy screen.
- **C2: Only the phone that bought it plays Motion 68.** Everyone else finds the row already On.
- **C3: While Apple retries a payment,** the buyer's row reads "On you · stays on until Jan 25, 2028". A member's row reads "On Sam", with no day, and their pass page has no day either.
- **C4: With the buyer's account gone** the row reads "Ends Jan 9, 2028" and the card "Rounds+ is on" and "It's paid until Jan 9."
- **C5: On a phone that can't buy,** a failed payment is told to the buyer with no Fix it button, and nothing names Apple as the one to change it.
- **C6: The ended line has the year** once that isn't this year.
- **C7: The pass page's Album line** needs a photo in the album or an event that is over and wasn't cancelled (Decided 19). App icon needs a phone that can swap its icon, so Android has none, though `V2PlusDroidPass` draws it.
- **C8: More room's numbers are the group's own limits,** not fixed words.
- **C9: The pass page closes by itself** when Rounds+ ends, back to Group settings, where the yellow line says so.
- **C10: The lists keep the app's own corner** (`radius-md`), as the rest of Group settings has, where the boards draw `radius-lg`.

## Names added or changed

No table or server function. New words are under `plusPass`, and those saying Rounds+ or Renew are on the list in `test/l10n/rounds_plus_words_test.dart`.

## Look changes

Each has the new Rounds+ row on top, and what is under it moved down. Nothing else in them changed.

- `MvpManage`, `MvpManagePhoto`, `MvpManageMember`, `MvpManageLeave`, `V2ManageMute`, `V2NudgeDown`, `V2AlbumManage`
- `DarkManage`, `DarkManagePhoto`, `DarkManageMember`, `DarkManageLeave`, `DarkV2ManageMute`, `DarkV2NudgeDown`, `DarkV2AlbumManage`

- `V2ThemeSettings`, `V2ThemeSettingsPicked`, `V2ThemeMember` and their dark twins. Their row reads On, since their group has Rounds+: `themes_1_shots.dart` now gives it a pass that Sam bought.

## For the other parts

- **B:** the row listens to `plusBuyOpenProvider`. Without `opened` after the Buy screen's first frame and `closing` on every way out, Motion 68 doesn't play.
- **Join:**
  - `V2AlbumManage`'s shot gives its group the photos pass but not the limits, so it draws the album with a plain Rounds+ row. Once `AlbumManageRow` is switched, give that shot Rounds+ through `groupLimits` too.
  - `BoardWorld` has no `passes` or `plusStore` yet. The shots of these boards need both.
  - From the pass page, the album's back reads "Group settings" and the app icon picker's "Settings", since each belongs to another part. Both go back to the pass page.
  - The Theme line goes after Album in `pass_has.dart`.
  - The Theme row reads whether the group has Rounds+ directly, not `groupShowsPlusProvider`, so after a purchase it opens behind the Buy screen instead of after it closes (Decided 22).
- **Files touched outside what this part owns or touches in the plan:** `test/support/app_harness.dart` (`testPassOffered`, false unless a test asks), `test/board_shots/themes_1_shots.dart`, `test/l10n/rounds_plus_words_test.dart`, `scripts/check_release_guards.py`, `scripts/selftest.py`, and `test/core/navigation/plus_routes_test.dart`, whose group now has Rounds+, since the pass page closes for one that doesn't.

## Known bugs and rough edges

- C1's moment of the plain row.
- Not from this part: on the owner's Group settings the line between Transfer ownership and Album is missing in a group with both. It was so in `dev` before this (`V2ThemeSettings`' golden).

## Done-when checks

- **4. Only the group bought for is unlocked:** passed for these screens, in widget tests with a person in two groups. Not run on a phone.
- **6. Match their boards, light and dark:** compared by eye, side by side: nine boards in light and four in dark (On, Lapsed, Pass, Pass grace). `V2PlusDroidManageFree` wasn't drawn apart. The goldens are the Join's.
- **8. One place for a free group:** passed, in `free_group_sees_nothing_test.dart`.
- **Each state as the buyer, a member and on Android, and the largest text:** passed, in `test/features/plus/manage/` and `test/features/plus/pass_page/`.

## Phone steps

For the Join, in a debug build on the local stack or staging:

1. Sign in as Sam, open Crew, then Group settings. The top row reads Rounds+ and nothing else.
2. Under it, tap Active on Test pass. The row reads On with "On you" and a day, and Album appears below.
3. Tap the row. The pass page opens. At its foot tap Grace: a yellow line says Apple couldn't take the payment.
4. Tap Lapsed. The page goes back to Group settings, where a yellow line says Rounds+ ended.
5. Tap Off. The plain row is back.

## Checks

- `flutter analyze`, `python3 scripts/check_all.py` and `python3 scripts/selftest.py` (181 of 181): clean.
- After the merge with `dev`, all passing: `test/features/` for plus, manage, crew, rounds_plus, group_theme, photos/album, your_groups, settings and app_icon, with `test/l10n` and `test/core/navigation`. Before it: the rest of photos, you, Sprint 16's done-when test and the crew chat limits tests.
- The board shots, all of them, on top of `dev`: only the six theme ones above still differed, and were made again and looked at.
- The rest of the suite was not run: GitHub runs it on the Join's pull request.
- A fresh-eyes review found one thing to fix in the app, the Album line (C7), and it is fixed.
