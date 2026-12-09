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

**The Secret Santa question** (`MvpSantaEventAsk`, Motions 35 to 37; `03b1ad6`, `bf87349`)
- **Where it opens:** tapping Going on an event with Secret Santa opens "Join Secret Santa too?" inside the RSVP card, under the three answers (`AppChoice`'s new `below`). Under the headline is "Going doesn't add you. $25 limit · 4 in", or the count alone with no limit. Then I'm in (coral) and Not this year (secondary), side by side, each half the row.
- **I'm in** saves joined. The question folds, and the Secret Santa card comes back saying You're in, with the count up by one.
- **Not this year** saves that answer. The question folds, and the card comes back with its Not this year chip, so joining later is one tap, as before.
- **Who is never asked:**
  - anyone picking Maybe or Can't go;
  - anyone already in, or who said Not this year on that event;
  - anyone after the names are drawn;
  - anyone moving from Going to Going.
  
  Picking anything but Going closes an open question, and so does an RSVP that doesn't save.
- **The motion:**
  - The question opens `durationPress` + `durationFast` after the tap, its height gliding (`easeGlide`). The Secret Santa card and "Bringing anyone?" fold in the same beat (`SantaQuestionFold`), so what is under it moves once.
  - On an answer, the question folds and the card comes back `durationFast` later.
  - Reduce Motion gets the fast crossfade.
- **The save and its toasts** moved into `santa_answer_save.dart`, so the Secret Santa card and the question share them.
- **Shared parts gained:**
  - `AppButton.fillsWidth`, a small button as wide as its column;
  - `Unfold`'s `openAfter`, `foldAfter` and `heightCurve`, passed through `HeldUnfold`;
  - `AppChoice.below`.

**On Dec 8, in the walk-through:** at the largest text, "Not this year" wrapped to three lines and its pill became a ball. Now, once either label wouldn't fit on one line in its half, I'm in and Not this year go one over the other, each the full width, I'm in first. The largest-text test checks it.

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

None. The question saves the answer Secret Santa already keeps: the same `ss_participants` write (`SantaRepository`) as the card.

## Decisions made along the way

Each one is Caleb's to keep or change.

1. **The question's words are `label` size.** It uses `AppButton`'s small size, so I'm in and Not this year use `label` where the board draws `callout-strong`. Every small button in the app is drawn that way.
2. **No tick on the picked Going.** The board draws one. `MvpEvent` and Motion 5 don't, and Sprint 3's decision 24 follows them.
3. **The headline wraps at large text sizes.** At the default size it is one line on the smallest phone, as the Done-when line asks. At the larger sizes it wraps rather than ending in "…", so all of it is read.
4. **"Bringing anyone?" folds while the question is open**, with the Secret Santa card, so only one thing asks at a time. The Bring list card stays. Both come back once the question is answered.
5. **After 30 minutes away every tab goes back to its root**, not only the one in front. This is the same reset as a cold start or a group switch, so Home's Events and Money are fresh too.
6. **A push tap or link while away wins** over the 30-minute reset.
7. **The release notes' What's new** is written for friends, and names Secret Santa's question as one line of the Secret Santa bullet. Caleb's words are welcome before it goes into App Store Connect.

## Names added or changed

No tables, server functions, screens or tabs. New Dart names:
- `LongAway`;
- `AppConfig.homeAfter`;
- `SantaQuestion`, `SantaQuestionFold` and `santaQuestionProvider`;
- `saveSantaAnswer`.

New strings: `eventSantaQuestionTitle`, `eventSantaQuestionLine`, `eventSantaQuestionLineNoLimit`, `eventSantaQuestionIn` and `eventSantaQuestionOut`.

## Known bugs and rough edges

- **`AppChip` overflows by about 3 pt** at the largest text on the smallest phone when its words are wider than the row. Seen on the Secret Santa card's "Not this year" chip.
  - Its text is one line with no wrap (`app_chip.dart`, from Sprint 3). Fixing it changes every chip, so it isn't fixed here.
  - The largest-text test for the question checks the open question only, and says why.
- **The Events list shows the open poll "Cabin weekend"** (no day, "JAN ?") under This week. Seen in passing on the simulator. That is Sprint 7's rule, open polls first and at the head of This week, so it is as built. It reads oddly for a poll whose days are all in January: worth a look later.
- **The 16.5 phone steps run the seed check after loading the cases,** which fails ("people already exist"). The check loads the cases itself, so run it on a fresh reset before `seed_cases.sh`. The 16.6 steps have the working order.
- **The 30-minute case** is proven by tests only: a simulator can't be left for 30 minutes. It is phone step 4.

## Done-when checks

- [x] **Tapping Going on a Secret Santa event shows the question, with its headline on one line on the smallest phone.**
  - Tests: `santa_question_test.dart`, "Going asks…" and "the question is one line on the smallest phone" (320 wide, default text).
  - Simulator: seen as Sam, light and dark.
- [x] **I'm in adds you to the swap and the card says You're in. Not this year doesn't add you, and the card is as it was.**
  - Tests: the two save tests.
  - Simulator: I'm in gave You're in, 1 in; Not this year gave the Not this year chip.
- [x] **Maybe and Can't go never ask. Someone already in isn't asked, and someone who said Not this year isn't asked again on that event.**
  - Tests: "never asks", "isn't asked", and "nobody is asked once names are drawn".
  - Simulator: Maybe, then Going after answering, asked nothing.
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

**Checks, Dec 8:**
- `check_all` clean, and `flutter analyze` clean.
- Flutter tests: 5,394 passed and 10 skipped, on the full suite.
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
