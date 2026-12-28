# Plus 1 · The Join

Built December 28, 2026 on `plus-1/pass`, from `docs/sprints/plus-plan.md`, `plus-1` Join. It brings Part B (`plus-1/buy`) and Part C (`plus-1/pass-rows`) into `dev` in one pull request. Their own notes are `plus-1-part-b.md` and `plus-1-part-c.md`. The close folds all of them into the piece's note.

## What the Join did

- **The whole way works with the real screens:** the Rounds+ row in Group settings, the Buy screen, the thank-you, and back. Once the Buy screen is down, On pops in on the row (Motion 68). The Theme and Album rows come at that moment too, not behind the thank-you: both now read `groupShowsPlusProvider`, as Nudge voice (pull request 205) already did. `test/features/plus/whole_way_test.dart` walks it.
- **The crew chat's locked line opens the Buy screen** for that chat's group (`openRoundsPlus`). It used to open Group settings.
- **"Pick a theme"** is in the thank-you's good first things, for the group's owner.
- **The Theme line** is on the pass page, after Album, for the group's owner.
- **The Buy screen rises and leaves on Settle,** as Motion 66 draws it. The other pages that rise keep their curve.
- **Pictures:** 50 new goldens, light and dark, for 25 boards, with their rows in `docs/built-boards.json`. `V2PlusBuyApple` is Apple's own sheet, so it has none.

## What was left out, and why

- The offer to split on the thank-you and the pass page: its empty spots are filled by `plus-3` B.
- The hand-off files and Notion: the close's.

## Schema changes

None.

## Decided

All are defaults, waiting on Caleb. B1 to B12 and C1 to C10 are in the two parts' notes.

- **J1: The pass page's Theme line shows only to the group's owner,** as Decided 19 says. The boards `V2PlusPassMember`, `V2PlusPassLeft` and `V2PlusDroidPass` draw it for a member too. A member still sees the theme's name in Group settings.
- **J2: From the crew chat, "Rounds+ is back on" shows in the chat,** where the person is. A good first thing picked on the thank-you closes the chat and opens its page.
- **J3: The theme picker opened from the pass page** says "Group settings" on its back button and goes back to the pass page. Album does the same.
- **J4: Only the Buy screen's own movement is on Settle.** The dimming behind it keeps its curve, since Settle goes past its end and a dim can't.
- **J5: The Album row follows the group's Rounds+,** like the row above it, not the photos' own answer.

## Look changes

New: the 50 goldens above.

Changed, each with the new Rounds+ row on top and what is under it moved down:

- `MvpManage`, `MvpManagePhoto`, `MvpManageMember`, `MvpManageLeave`, `V2ManageMute`, `V2NudgeDown`
- `V2ThemeSettings`, `V2ThemeSettingsPicked`, `V2ThemeMember`
- `V2AlbumManage`: the row reads On and the Theme row is there, since its group now has Rounds+
- `V2PlusLeave`: the same row, on the page behind the question

- `V2NudgeVoiceRow` (pull request 205): the Rounds+ row, and the boards' album in the Album row

And their dark twins. None of the seven themed screens' goldens changed.

## Where the app differs from its boards

- On the owner's Group settings, Album sits after Transfer ownership with no thin line between them. It is so in `dev` today, and the line is with the `themes-1` close.
- The "back on" toast has the app's shared green check, where `V2PlusRestored` draws a plain one.
- The lists keep the app's own corners (`radius-md`), where the boards draw `radius-lg` (C10).
- At the largest text the Buy screen's title grows too, where `V2PlusBuyLarge` keeps its size.
- The Android pass page has no App icon line, since Android keeps its icon (C7).

## Phone steps

In a debug build, on the local stack or staging. The stand-in store and the Test pass control do Apple's part, so nothing is charged. **Real purchases wait on Apple:** the Paid Apps agreement and the 18 products. Their steps are in `plus-1-part-s.md`, for the close.

As Sam, in The Usuals, with Test pass on Off:

1. Open Crew, then Group settings. The top row reads Rounds+ and nothing else. There is no Theme or Album row.
2. Tap it. The Buy screen comes up with a small bounce at the end, and the photos fan out.
3. Tap Monthly, then Yearly. The ring, the button and the small print follow.
4. Pull the screen down a little and let go: it goes back up. Pull it further: it closes, and the row is still plain.
5. Open it again and tap "Get Rounds+ for $24.99 a year". The plum grows, the confetti falls, the faces pop in, and the phone taps once.
6. Tap Done. The screen goes down first. Then On pops in on the row, its second line opens, and Theme, Album and Nudge voice appear (Album once the group has a photo or a past event).
7. Tap the row. The pass page opens. Tap Theme, then back: you are on the pass page again.
8. On the pass page, at the foot, tap Grace on Test pass. A yellow line says Apple couldn't take the payment.
9. Tap Lapsed. You are back on Group settings, and a yellow line says Rounds+ ended. Tap Renew: the Buy screen says everything is still here. Close it.
10. Tap Off. The plain row is back.
11. Buy it again, and on the thank-you tap "Pick a theme". The theme picker opens, and its back button leads to Group settings.
12. The crew chat needs messages over a year old for this one: `docs/sprints/limits-1-phone-steps.md`, "Before you start" step 5, says how. Tap Lapsed, open the crew chat and scroll to the top. Tap the grey line about older messages. The Buy screen opens over the chat, and closing it leaves you in the chat.
13. As Alex, with Rounds+ on: the row reads "On Sam". The pass page has no Plan, no Manage with Apple and no Theme line.
14. Turn on Reduce Motion and do steps 5 and 6 once more: fades only.
15. Do steps 2 and 7 in dark mode, and at the largest text size.
16. On an Android phone: the Buy screen says to buy on an iPhone, and has no prices.

## For the close

- The phone steps above, and the purchase steps in Part S's note.
- `/board-shots` once this ships: `shipped` and `canvas` are null for the 25.
- Part C's C1: the first visit after opening the app can show the plain row for a moment before the yellow line.

## Checks

On the branch with `dev` as of pull request 205 in it, December 28, 2026:

- `python3 scripts/check_all.py`, `python3 scripts/selftest.py` and `flutter analyze`: clean.
- Every board shot. Ten Group settings ones differed once pull request 205 was in, and were made again and looked at.
- The tests of every feature this touches: Rounds+, Group settings, nudge voices, themes, photos, chat, crew, settings, the bell, navigation and the strings. Chat, crew, settings and the photo screens ran before pull request 205 was merged in, the others after.
- The rest of the suite was not run here: GitHub runs it on the pull request. No database tests: nothing in `supabase/` changed.
- Not run on a phone or a simulator.
