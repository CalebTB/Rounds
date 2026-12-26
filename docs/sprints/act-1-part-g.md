# Act from a notification piece 1 · Part G · Groundwork

Built Dec 26, 2026 on `act-1/groundwork`, from `docs/sprints/act-plan.md` with amendment 1 (approved by Caleb on Dec 25, 2026), piece `act-1`, Part G. Cut from `dev` at `b3bacaa`. No pull request of its own: Parts B and C build on its pushed head, and the Join (`act-1/answer`) opens the one pull request "Act 1 · Answer from a notification" into `dev`.

The close folds this note into `docs/sprints/act-1.md`.

## What was built

The ground for Builds 1 to 5. Nothing changes on screen and nothing here runs on a phone yet.

- **The amended plan,** committed unchanged as `docs/sprints/act-plan.md`, in place of the version from before the amendment.
- **The words:** 42 new entries in `lib/l10n/app_en.arb`, in one block after the push words, all starting `answerNote`. They are the approved boards' words, plus the ones under "Decisions" below.
- **The script,** `tool/generate_native.dart`. Run it with `dart run tool/generate_native.dart`.
- **What it writes,** committed and never edited by hand:

| File | Holds |
| --- | --- |
| `ios/NotificationContent/Generated/AnswerWords.swift` | `AnswerWords`: iPhone's words |
| `ios/NotificationContent/Generated/RoundsTokens.swift` | `RoundsColors` (light and dark in one colour), `RoundsSpacing`, `RoundsRadii`, `RoundsSizes`, `RoundsTextStyles`, `RoundsDurations`, `RoundsCurves` |
| `android/app/src/main/kotlin/com/calebbyers/rounds/generated/AnswerWords.kt` | `AnswerWords`: Android's words |

- **Tests:** `test/native/generate_native_test.dart` (the committed files are fresh, and the script does what it says) and `test/l10n/answer_note_strings_test.dart` (every word, as the boards have it).

## What was left out, and why

- **The Xcode target.** The Swift files are on disk and in no target. Part B adds them with the rest of `NotificationContent`.
- **Anything that uses the words.** Parts B and C.
- **Shadows, angles and the display face.** No opened notification uses them, and the face is a font file the extension doesn't carry.
- **Colours for Android.** The phone draws that notification; Rounds only gives it words (Decided 16).

## Schema changes

None.

## Decisions made along the way

All are defaults, waiting on Caleb.

- **G1: words the boards don't draw.** Each reuses a board's own words:
  - An `event_nudge` carries no `when`, so a saved answer to one says only "Press another to change it." or "Tap to change it."
  - Signed out, answering a "who's free": the plan's line with the question in quotes ("Sign in to answer “Tacos tonight?”.").
- **G2: the top line's time uses the Notifications list's words** ("2 hours ago", "Yesterday"), read from the same `inbox` entries, so the two can't drift. Only "now", for the first minute, is new. From the boards thread, Dec 25.
- **G3: text styles, durations and curves are generated too.** Decided 16 names words, colours, spaces, corners and sizes; Motion 64 and the boards' text need these as well, and rule 2 allows no value written by hand.
- **G4: whole groups of tokens, not a picked list,** as the app's own theme files have. So Part B shouldn't find one missing.
- **G5: the app's name is read from the app config** (`lib/core/config/app_config.dart`) and written into the words, so it still has one home.
- **G6: two Swift files, not one:** words in one, tokens in the other.

## Names added or changed

No table, server function or app name, so `docs/names.json` doesn't change. The `answerNote` entries and the generated types above are new.

## For the other parts

**Start from this branch's head.** The generated files are read-only for B and C: ask for a missing word or value through the Join.

**Boards the plan doesn't name.** The boards thread added `V2ActOtherAccount` and `V2ActDroidOtherAccount`, each with a dark twin, for Decided 19, and put older times on some iPhone top lines, for Decided 21. They were added after Caleb's yes to the boards, and he is being shown them there. This part's `otherAccountTitle` and the time words depend on that look: if he changes them, change the strings file and run the script.

### The words

The name is the entry's without `answerNote`, and without `Iphone` or `Android`. An entry with `Iphone` or `Android` in it goes to that phone alone; the rest go to both. So `answerNoteIphoneSavedPlanBody` and `answerNoteAndroidSavedPlanBody` are both `AnswerWords.savedPlanBody(…)`, each with its own phone's words.

| When | Title | Under it, iPhone in place | Under it, Android |
| --- | --- | --- | --- |
| Saving | the push's `subject` (see below) | `saving` | `saving` |
| Going, Maybe, Can't saved | `goingTitle`, `maybeTitle`, `cantTitle` | `savedPlanBody(time)`, or `change` with no `when` | the same names |
| I'm in, Can't saved | `inTitle`, `outTitle` | `savedHeadcountBody(question)` | `inBody(question)`, `outBody(question)` |
| Didn't go through | `failedTitle` | `failedBody` | `failedPlanBody(title)`, `failedHeadcountBody(question)` |
| Closed before it saved | `failedTitle` | a new notification: `failedPlanBody(title)`, `failedHeadcountBody(question)` | |
| Signed out | iPhone `signedOutTitle`, Android `failedTitle` | `signedOutPlanBody`, `signedOutHeadcountBody`, button `openApp` | `signedOutPlanBody`, `signedOutHeadcountBody` |
| `cancelled`, `past` | `cancelledTitle(title)`, `pastTitle(title)` | `notSaved` | `notSaved` |
| `closed` | `closedTitle` | `closedBody(question)` | `closedBody(question)` |
| `closed` with an `event_id` | `nowEventTitle(question)` | `nowEventBody`, button `seeEvent` | `nowEventBody` |
| `gone` | `goneTitle` | `goneBody` | `goneBody` |
| `other_account` | `otherAccountTitle` | `notSaved` | `notSaved` |

- The answers are `going`, `maybe`, `cant` for a plan and `imIn`, `cant` for a "who's free".
- `time` is the push's `when`. It has another name here because `when` is a reserved word in Kotlin.
- The boards draw Saving for a plan only, over its name. For a "who's free" the `subject` is the question.
- iPhone also has `appName` for the top line, and `openLabel` and `answersLabel` for VoiceOver.

**The top line's time** (iPhone), by the rules of `inboxWhenCame` in `lib/features/inbox/inbox_words.dart`: under a minute `now`; under an hour `minutesAgo(minutes:)`; under four hours `hoursAgo(hours:)`; earlier today the clock time; then `yesterday`; 2 to 6 days ago the weekday; 7 to 13 days `lastWeek`; then the date, with its year when it isn't this year's. The clock time, weekday and date have no words here: format them with the phone's own formatter (the app's templates are `EEEE`, `MMMd` and `yMMMd`).

### The look, for Part B

| On the boards | Generated name |
| --- | --- |
| Row button: fill and words | `RoundsColors.fill`, `.text`; pressed `.plum`, `.onPlum` |
| Row button: corner and words | `RoundsRadii.radiusMd`, `RoundsTextStyles.calloutStrong` |
| Gap between buttons; between the top line, words and row | `RoundsSpacing.space2`; `.space3` |
| Title, words under it, top line | `RoundsTextStyles.headline`, `.callout`, `.footnote` |
| Rounds icon | `RoundsSizes.iconMd` |
| Motion 64 | `RoundsDurations.durationPress`, `.durationFast`; `RoundsCurves.easePop`, `.easeSettle` |

- **Some board numbers have no token:** the card's 14 of padding, the 2 between title and words, the row button's 48 minimum height, and the check's 16 with its 6 gap. Use the nearest token and write down which.
- **The colours of the words on the card** are drawn as the phone's own on the boards (its label and secondary label), not Rounds tokens.
- `RoundsColors` follow the phone between light and dark by themselves. A `CALayer` colour doesn't, so set those again when it changes.
- `RoundsTextStyle` is the size before the person's text size. Scale it with `UIFontMetrics`.

### For the Join

- After any merge that touches `app_en.arb` or `design/tokens.json`, run `dart run tool/generate_native.dart`. The test says so if it is missed.
- **`themes-1` changes `design/tokens.json`.** Whichever of the two lands second runs the script once more. The script uses `camel` from `tool/theme_generator.dart`, which `themes-1/engine` keeps.

## Known bugs and rough edges

- "Couldn't find that event" is also what a "who's free" the person can no longer reach says. The boards draw only that one.
- The Swift files have not been built by Xcode or against Apple's UIKit (no Mac here). See Checks.

## Done-when checks

| Line | Result | How |
| --- | --- | --- |
| 9. A test fails if the generated Swift or Kotlin files don't match the strings file and the tokens | Passed | `test/native/generate_native_test.dart`; also seen to fail with a word changed in the strings file and the script not run |

## Phone steps

None. Nothing runs on a phone until Parts B and C.

## Checks

- `python3 scripts/check_all.py`: clean.
- `flutter analyze` (Flutter 3.50.4): no issues.
- `flutter test`: every file passed, in two runs. The first was stopped at its 30-minute limit with 6,404 tests passed and none failed (the one error was the file being loaded as it was stopped). The second ran every file the first had not finished, and all passed. The local stack tests skip themselves here, as in CI.
- The Kotlin file compiles with Kotlin 2.3.0, and its words print as expected. The Android app itself was not built here.
- The Swift files compile with Swift 6.2.4 on Linux in Swift 6 mode, against a small stand-in for the few UIKit types they use, and print the right words and light and dark colours.
- Database tests: not run, no migration.
