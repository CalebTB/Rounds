# Sprint 16.6 · Ready for 1.5

Dates: Dec 8. Status: built, waiting on Caleb's phone steps and answers. In progress until he marks it done.

Two branches, both cut from `dev` after Sprint 16.5 was merged (PR 50). Both pull requests go into `dev`.
- **`sprint-16.6/ready-for-1.5`:** the app's changes.
- **`sprint-16.6/release-1.5.0`:** the release prep only.

It was built from the 16.6 entry in `docs/sprints/v1.5-entries-draft.md`, because `docs/plan/sprint-plan.md` doesn't have it yet. Caleb said yes on Dec 8 to these:
- build `1.5.0+1`;
- 16.5's rough edges wait;
- 16.5's decisions 7 and 9 stay as built.

## What was built

**The Secret Santa question**, as Caleb reshaped it on Dec 8 after walking the first build (decisions 8 to 11)
- **Where it shows:** on an event with Secret Santa, once you've answered the RSVP, whatever the answer, "Join Secret Santa?" shows inside the RSVP card under the three answers (`AppChoice`'s new `below`). It stays there, changeable, until names are drawn. Someone who can't come can still be in the swap. Before you answer the RSVP, only the three answers show.
- **What it says:** "Open to everyone, coming or not. $25 limit · 4 in", or the count alone with no limit. Then I'm in and Not this year on the same ticked track as the RSVP (`AppChoice`, with the picked one's check), nothing picked until you answer.
- **The Secret Santa card** sits above Who's coming (`SantaEventSlot`). It shows once you're in, and always to the host, who sets the limit and draws names on its screen. To anyone else it isn't there. I'm in unfolds it and Not this year folds it away, as Motion 5 opens "Bringing anyone?".
- **The Secret Santa screen** is for who's in so far, your wish list and the reveal. "Are you in?" came off it (`SantaAskCard` and its six strings are gone), and so did its block in the loading skeleton.
- **A Secret Santa nudge** now opens the event page, where it is answered, not the Secret Santa screen. Names drawn still opens the screen.
- **The save and its toasts** are `saveSantaAnswer` (`santa_answer_save.dart`): it shows at once and saves behind; a failed save goes back, with Retry; an answer after the draw says names are drawn.
- **Who's coming is shorter.** "See all" stood in its own 44-point tap box, which made the heading row taller than its words and pushed the faces down. Now the whole card opens the guest list, as the Secret Santa and Chat cards open, and "See all" is its words alone (`AppSectionCard.onTap`).
- **Shared parts gained:**
  - `AppChoice.below`;
  - `AppSectionCard.onTap`;
  - `Unfold`'s `openAfter`, `foldAfter` and `heightCurve`, passed through `HeldUnfold`;
  - `AppButton.fillsWidth`, a small button as wide as its column. The first question used it; removed by `/prune` once nothing did (see Removed).

**What the Dec 8 change replaced** (`03b1ad6`, `bf87349`, `7908cf2`): the first build opened "Join Secret Santa too?" only on a Going tap, as `MvpSantaEventAsk` draws it, with coral and lavender pill buttons. It folded away once answered, and the Secret Santa card and "Bringing anyone?" folded while it asked (Motions 35 to 37, `SantaQuestionFold`, `santaQuestionProvider`). The walk-through also found that "Not this year" wrapped into a ball at the largest text; the stacking fix for that went with the buttons. The event title also gained its own screen-reader node, so the title is heard as the heading apart from the details.

**The bring list**, at Caleb's asks while walking 16.6 on the simulator (Dec 8; decisions 12 to 16). Not in the entry; built against set 9's bring boards (`MvpBring`, `MvpBringEmpty`, `MvpEvent`'s Bring list card) and Motions 15 and 20, with the changes the decisions give.
- **Rows, not tiles:** each thing is its own rounded card with Claim, "Still open", a friend's face, or your face and Undo at its end (`BringRow`, `BringRowEnd`). The event page card shows the first four, then how many more (`BringEventCard.shown`).
- **Claim and Undo are the small buttons,** and a claim rises and pops with nothing on the list jumping.
- **Add is pinned at the bottom, right above the tabs,** from an empty list on, and new things grow in under the rest (`BringLandingRows`). The page sits on `PinnedActionBody`, which gained `contentTop` and scrolls a bar you're typing in back into view when it gives way.
- **Removed through `/prune`:** the old tiles and `AppButton.fillsWidth` (see Removed).
- Commits `67fe3f8` to `9806fab`.

**The Crew tab's compact birthday tiles** (decision 17), from PR 53's `MvpCrew`, `V2TabCrew` and `V2CircleCrew`: `CrewBirthdayCard` on `CrewBirthdayGround`, and `CrewBirthdaysSkeleton` to match.

**Coming back to the app** (`03b1ad6`)
- **The rule:** away for less than 30 minutes, the app comes back exactly where you left it, as before. Away for 30 minutes or more, it opens on Home in the same group, with every tab back at its root and any open sheet closed.
- **The 30 minutes** is `AppConfig.homeAfter`, beside `loadInAfter`.
- **How it works:** `LongAway` (`lib/core/navigation/long_away.dart`) times the hide and the show on the app clock. `GroupSwitchReset` does the reset with the same one-frame drop that a group switch uses.
- **Opened by a push tap or a link while away:** the app goes where that leads, not to Home.

**The dark pass** (no code changes)
- **The walk:** every groups board in set 1, every circle board in set 8 and the question, each light board against its dark twin. That makes 20 pairs. No pair uses a token in dark that differs from its light one, so the theme's dark values carry them.
- **On the simulator in dark:** Crew, a circle, New circle and the question.
- **Contrast:** `test/theme/token_contrast_test.dart` already covers the group tiles' grounds (lavender and the coral, sunny and mint tints, each under `text`) and all fifteen member colours with their inks, in both themes. The circle screens add no new colour pairs.

**The push icon**
- Every icon in the repo, and the icon in the Release build, is the Rounds mark.
- **The likely cause:** a second app is still on Caleb's iPhone. It was installed before the bundle id changed on Dec 1 and carries Sprint 0's `com.example.rounds` id, Flutter's icon and maybe its own push token. Pushes first arrived on Nov 30.
- **The fix is phone step 5:** delete that app, then send a chat push and an RSVP push.
- Checked again Dec 8: the icon packed into the simulator build (`Runner.app/AppIcon60x60@2x.png`) is the Rounds mark too.

**Release prep for 1.5.0** (`sprint-16.6/release-1.5.0`, `584e544`)
- `pubspec.yaml` is `1.5.0+1`, and `AppConfig.versionName` is `1.5`.
- **New:** `docs/releases/v1.5.0.md`, with What's new, Behind the scenes and Before submitting.
- `docs/releases/v1.0.0.md` says it was never released and was folded into 1.5.0.
- `docs/RELEASES.md`'s "The first release" names 1.5.0 and `v1.5.0`.
- `python3 scripts/release.py check` on that branch says "Ready to release v1.5.0 (build 1)."

## What was left out, and why

- **The entry's "Not yet" line:**
  - a Home or bell nudge for an unanswered Secret Santa;
  - pairs carried from year to year (Sprint 19);
  - the dark pass for the rest of v2 (Sprint 25).
- **The question on Home's RSVP.** The entry and the board put it on the event page only. Going from Home records the answer, as before.
- **16.5's rough edges** (Caleb, Dec 8: later):
  - the lint-warning migration;
  - the circle name's 40-character cap in the field;
  - "Do it again" keeping the circle.

## Schema changes

None. The question saves the answer Secret Santa already keeps: the same `ss_participants` write (`SantaRepository`). Joining has never been tied to the RSVP on the server, so Maybe and Can't go join with no change.

## Decisions made along the way

Caleb, Dec 8: the defaults stand. Decisions 1 and 4 went with the first question's buttons and fold, which decision 8 replaced.

1. ~~**The question's words are `label` size.**~~ Gone with the pill buttons: the question now uses `AppChoice`'s own words.
2. **No tick on the picked Going.** The board draws one. `MvpEvent` and Motion 5 don't, and Sprint 3's decision 24 follows them.
3. **The headline wraps at large text sizes.** At the default size it is one line on the smallest phone, as the Done-when line asks. At the larger sizes it wraps rather than ending in "…", so all of it is read.
4. ~~**"Bringing anyone?" folds while the question is open.**~~ Nothing folds now: the question stays, and "Bringing anyone?" shows with Going as it did before 16.6.
5. **After 30 minutes away every tab goes back to its root**, not only the one in front. This is the same reset as a cold start or a group switch, so Home's Events and Money are fresh too.
6. **A push tap or link while away wins** over the 30-minute reset.
7. **The release notes' What's new** is written for friends, and names Secret Santa's question as one line of the Secret Santa bullet. Caleb's words are welcome before it goes into App Store Connect.
8. **"Join Secret Santa?" shows under the RSVP once you've answered it, whatever the answer, and stays there until names are drawn** (Caleb, Dec 8). Someone who can't come can still be in the swap, so Maybe and Can't go are asked too. The board (`MvpSantaEventAsk`) asks on Going only and folds once answered. The headline lost its "too", and the line says "Open to everyone, coming or not."
9. **The Secret Santa card sits above Who's coming, and shows once you're in, or to the host** (Caleb, Dec 8). The boards put it under the Bring list, for everyone. The host always sees it, to set the limit and draw names.
10. **The Secret Santa screen is for who's in, the wish list and the reveal** (Caleb, Dec 8). "Are you in?" is answered on the event page only, so a Secret Santa nudge opens the event page.
11. **The whole Who's coming card opens the guest list** (Caleb, Dec 8), so "See all" needs no tap box of its own and the card is shorter.
12. **Picked, I'm in is green and Not this year red** (Caleb, Dec 8): `mint` with `on-mint`, and `danger` with `on-danger`, each at 6:1 or better in both themes. Unpicked, both are plain, and the RSVP's pick stays plum. `AppChoiceOption` gained `pickedFill` and `pickedInk`, and the pill blends between them as it slides.
13. **A bring list claim rises and pops** (Caleb, Dec 8, picked from three): the old bottom line sinks `space-1` as it fades, gone in the first 35% of `durationFast`; the new one rises `space-1` into place after it, with your face's pop. Claim and your face never sit over each other, which on the simulator had read as a blur. Reduce Motion: the lines only fade. Motion 20 draws one crossfade.
14. **Nothing on the bring list jumps on a claim** (Motion 20: "Tiles keep their places"). Every tile's bottom line is at least `tap-min` tall whichever look it has, so a row keeps its height when Claim turns to "Still open"; and the count line keeps the tallest height it has had, so "You're bringing Water." after a two-line line leaves the tiles where they were. Found with twelve things on Holiday swap on the simulator.
15. **The bring list is rows, not tiles** (Caleb, Dec 8, against set 9's "Don't use rows or tags for them"): twelve tiles two to a row ran past a screen. Each thing is its own rounded card, `space-2` apart, so no two run together: the thing in `body-strong`, and at the end Claim, "Still open", a friend's face and name, or your face, "You" and Undo. Claim and Undo are the small buttons, `button-sm` tall with a `tap-min` target: medium felt too big on the rows (Caleb, Dec 8). Rows are at least `row-min` tall; on the screen they sit on `surface` with the `outline` ring, `radius-md`; yours fills `mint-tint`. The event page card shows the first four on `bg`, `radius-sm`, then "8 more". Motion 20 plays at the row's end as decision 13 has it, and a row keeps its size through a claim. The Add tile stays full width under the rows; the loading skeleton draws rows.
16. **The bring list's Add tile is pinned at the bottom of the screen, right above the tabs, and the list grows top down towards it** (Caleb, Dec 8, against MvpBringEmpty's open field and the boards' Add tile under the rows): an empty list shows its empty state and line above, and Add, from the start; it opens the field in place, and the field rides above the keyboard. Each new thing grows into place under the rest with a mint flash (Motion 15 · Add to a list, `duration-slow` on `ease-glide`, the flash fading over its last 40%); the empty state folds away as the first lands, and Add doesn't move. When you're at the end of a long list it follows a new thing down; scrolled up, it stays put. A removed thing folds away in place over `duration-base`. Add and the field crossfade both ways over `duration-fast` on `ease-glide` while the height moves; `ease-settle` did most of it in two frames and read as a jump. Reduce Motion: a new thing is there at once and fades in over `duration-fast`, with no flash. The page sits on `PinnedActionBody`, so at the largest text on a small phone Add gives way and scrolls after the list, and toasts rise above it. `BringAddTile.alwaysOpen`, which kept the empty list's field open, went with the change.
17. **The Crew tab's birthdays are compact tiles** (Caleb, Dec 8: "build the compact birthday tiles for 1.5", from PR 53's redrawn `MvpCrew` and the v2 Crew boards): each tile is the date in `caption-strong` with the person's face (`avatar-xs`) at the end of its line, then the first name and "in N days" as before. The next birthday fills `sunny-tint` with its date in `sunny-ink` and no edge; the others are `surface` with the `outline` edge and the date in `text-muted`. Padding is `space-2` by `space-3`, `radius-md`. The date block (`DateTile`) is gone from the strip, and the loading skeleton draws the new shape. Three across, or one per row at large text sizes, as before.
18. **The group selector shows with one group too** (Caleb, Dec 8: "if you start off with one group, how would you ever add another group if never given the option"). Its menu's Start or join a group is the way to a second group, so every tab's top bar has the selector whenever you have a group, and Home's wordmark shows only while the groups load. Sprint 16 built its Done-when line 3, "one group: the wordmark, no selector", which this replaces; that line's tests now check the selector. `groupSelectorOf` returns null only with no group. The tests moved with it: Sprint 16's one-group tests expect the selector; Home's top-bar checks look for it; `onHome` finds words under the top bar; the word checks pass over the selector's name, cut with an ellipsis by design (`inGroupSelector`, `textOutsideSelector`); and Home's Balances sizes test scrolls to Balances, since at the largest text the pill is taller than the wordmark was.
19. **The test people are deleted from live, not given a new password** (Caleb, Dec 9, after `/ship-check` found them there). `scripts/review/remove_test_people.sql` is run in live's SQL editor before friends sign in. Test people own groups the others are in, so no owner could go while the rest remained: the script deletes their groups first, costs before events as `delete_account()` does, then runs `delete_account()` as each of them. It refuses if a real person is in one of their groups. Tried on the local stack in a rolled-back transaction: all twelve local test people and their groups went; with a stand-in friend in The Usuals it refused; a real person's group kept its owner when Jordan left it; and the reviewer's demo group kept its 7 members and 9 events. Then, after Release v1.5.0 merged, a read-only check on live found no test people: 7 accounts, none with the seed's ids or an `@example.test` email. They had been removed before, so the script wasn't run there; it stays for any project that has them.

## Names added or changed

No tables, server functions, screens or tabs. New Dart names:
- `LongAway`;
- `AppConfig.homeAfter`;
- `SantaQuestion` and `SantaEventSlot`;
- `saveSantaAnswer`;
- `AppSectionCard.onTap`;
- `BringRow` and `BringRowEnd`;
- `BringEventCard.shown`;
- `BringLandingRows` and `BringLanding`;
- `PinnedActionBody.contentTop`, and a bar you're typing in that gives way scrolls into view;
- `CrewBirthdayGround` (decision 17).

Gone, at Caleb's Dec 8 changes: `BringAddTile.alwaysOpen` (decision 16); `SantaAskCard`; and, from earlier the same day, `SantaQuestionFold` and `santaQuestionProvider`.

New strings: `eventSantaQuestionTitle`, `eventSantaQuestionLine`, `eventSantaQuestionLineNoLimit`, `eventSantaQuestionIn` and `eventSantaQuestionOut`. Removed with "Are you in?" on the screen: `santaAskTitle`, `santaAskExplainer`, `santaAskExplainerYou`, `santaAskExplainerNoHost`, `santaAnswerIn` and `santaAnswerOut`. With decision 15: `eventBringMore`. With decision 17: `crewBirthdayDate`.

## Removed

Through `/prune`, at Caleb's yes (Dec 8), once decision 15 left them unused:
- `BringTile` (`bring_tile.dart`), `BringTileLine` (`bring_tile_line.dart`) and their tests (`bring_tile_test.dart`); `bring_row_test.dart` covers the row.
- `BringRemoveBadge`'s top-corner place: the × now always sits in the middle of its target, at a row's end.
- `BringLineFade`'s bottom-start place: the end always swaps at the row's end.
- `AppButton.fillsWidth`, and its test in `button_test.dart`.

`bring_tile_motion.dart` and `BringTileLook` keep their names; renaming them is `/change-name`'s.

## Known bugs and rough edges

- **`AppChip` overflows by about 3 pt** at the largest text on the smallest phone when its words are wider than the row. Seen on the Secret Santa card's "Not this year" chip, which only the host who said Not this year now sees.
  - Its text is one line with no wrap (`app_chip.dart`, from Sprint 3). Fixing it changes every chip, so it isn't fixed here.
- **The Done-when lines below were written for the first question.** Their checks were rerun against decisions 8 to 11; where a line no longer holds as written, it says so.
- **The Events list shows the open poll "Cabin weekend"** (no day, "JAN ?") under This week. Seen in passing on the simulator. That is Sprint 7's rule, open polls first and at the head of This week, so it is as built. It reads oddly for a poll whose days are all in January: worth a look later.
- **The 16.5 phone steps run the seed check after loading the cases,** which fails ("people already exist"). The check loads the cases itself, so run it on a fresh reset before `seed_cases.sh`. The 16.6 steps have the working order.
- **The 30-minute case** is proven by tests only: a simulator can't be left for 30 minutes. It is phone step 4.
- **A Home RSVP card overflowed by 4.7 pt** once on Caleb's iPhone (Dec 8, debug build, a 440-wide phone): `home_rsvp_card.dart`'s column was handed a fixed height of 113.9 from above, likely mid-motion. What was on screen isn't known, and no test reproduces it yet. A release build clips it rather than drawing stripes.
- **The open Add field riding above the keyboard** isn't seen yet: the simulator types from the Mac keyboard and won't show the on-screen one. The tab shell resizes for the keyboard, so it should hold; phone step 7.

## Done-when checks

- [x] **Tapping Going on a Secret Santa event shows the question, with its headline on one line on the smallest phone.** Now any RSVP shows it (decision 8).
  - Tests: `santa_question_test.dart`, "Going asks…", "Maybe asks…", "Can't go asks…" and "the question is one line on the smallest phone" (320 wide, default text).
  - Simulator, Dec 8: Maybe showed it; I'm in brought the card above Who's coming.
- [x] **I'm in adds you to the swap and the card says You're in. Not this year doesn't add you.** Not this year now takes the card away, unless you're the host (decision 9).
  - Tests: "I'm in saves joined…" and "Not this year after I'm in…".
- [x] **Maybe and Can't go never ask. Someone already in isn't asked, and someone who said Not this year isn't asked again on that event.** Replaced by decision 8: everyone who has answered the RSVP sees the question, with their answer ticked, until the draw.
  - Tests: the three "asks" tests, "your answer has a check…", and "once names are drawn there is no question…".
- [ ] **Leaving on the Crew tab and coming back after a few seconds or 10 minutes shows Crew as it was. After 30 minutes it opens on Home in the same group.**
  - Tests: `long_away_test.dart`, with 8 tests, on the app clock (3 s, 10 min, 29:59, 30 min, 2 h, sheets, a push tap).
  - Simulator: a few seconds kept Crew.
  - The 10- and 30-minute cases need the phone: step 4.
- [ ] **Every groups and circle screen, and the question, walked in dark on an iPhone; the contrast test covers the new tints.**
  - The walk against the boards and the contrast test are done. Seen in dark on the simulator.
  - The walk on an iPhone is step 6.
- [ ] **A chat push and an RSVP push both show the Rounds icon on a phone with a fresh install.**
  - Phone only: step 5, after deleting the old app.
- [x] **`python3 scripts/release.py check` passes for 1.5.0 on the release prep branch.** Run Dec 8: "Ready to release v1.5.0 (build 1)."
- [ ] **Not in the entry: the compact birthday tiles** (decision 17).
  - Tests: `crew_birthdays_test.dart` (the sunny ground on the next one or two, the plain ground and edge on the rest, the date line and the face at its end), the Crew sizes tests and `app_phone_sizes_test.dart`.
  - On Caleb's iPhone against the local stack, Dec 8: installed, not yet looked at with him.
- [ ] **Not in the entry: the bring list** (decisions 12 to 16).
  - Tests: `test/features/bring/` and `test/core/widgets/pinned_action_body_test.dart`, including the follow at the list's end and the scroll into view, each seen failing without its fix.
  - Simulator, Dec 8, as Jordan on Jordan's game night: rows, the small Claim and Undo through a claim and an Undo, Add above the tabs, and eleven things added with the list following each.
  - The phone, the keyboard and the largest text on a real small phone: step 7, not run.

**Checks, Dec 8:**
- `check_all` clean, and `flutter analyze` clean.
- Flutter tests: 5,394 passed and 10 skipped, on the full suite, before the Dec 8 change. After it: 5,401 passed and 25 skipped. The skips are the local-stack, web-address and time-zone tests, which need their own setup; no skip was added.
- After the bring list changes (Dec 8): the bring, event and shared widget tests, 1,229, and the forms that use `PinnedActionBody`, 848, passed; after the small buttons, the bring and event tests, 570. The full suite runs in CI on PR 51.
- After decision 18 (Dec 9): the full suite, 5,412 passed and 25 skipped.
- Database tests: 3,280 passed in 80 files.
- `scripts/seed_cases.sh --check` passes on a fresh reset.
- Design check: two must-fixes, the glide and the press + fast wait, both fixed and checked again.

## Where the next sprint picks up

1. **Caleb answers this note's questions** and runs `docs/sprints/sprint-16.6-phone-steps.md`. Merge both 16.6 pull requests into `dev`.
2. **Release 1.5.0:**
   - set staging up for phone steps;
   - run the 16, 16.5 and 16.6 phone steps and tag each sprint;
   - `/ship-check` and `/rls-audit`;
   - "Release v1.5.0" from `dev` into `main`, opened when Caleb asks.
3. **Then Sprint 17** (one-off events and guests), in its old order.
