# What's new piece 1 · The preview after an update

Dates: Dec 16, 2026. Status: built and merged into `dev`; waiting on Caleb's phone steps. A piece has no sprint tag: it ships in 1.6.0 once Caleb has checked it on phones.

Plan: `docs/sprints/whats-new-1-plan.md`, approved by Caleb on Dec 16, 2026 ("approved", 12:33 AM Central), with the every-release change and its Decided list. Parts G, A, B and C were built side by side on their own branches and joined on `whats-new-1/preview`, merged in [PR 112](https://github.com/CalebTB/Rounds/pull/112) (Dec 16, about 5:22 PM Central). Part D was its own [PR 110](https://github.com/CalebTB/Rounds/pull/110) (Dec 16, about 9:28 AM Central). Part notes: [G](whats-new-1-part-g.md), [A](whats-new-1-part-a.md), [B](whats-new-1-part-b.md), [C](whats-new-1-part-c.md), [D](whats-new-1-part-d.md). The close is on `whats-new-1/close`. Phone steps: [`whats-new-1-phone-steps.md`](whats-new-1-phone-steps.md).

**Changed by Caleb on Dec 16, after the simulator walk (commit `5fc9f84` in PR 112): the deck is already there at a cold start.** No beat and no rise: Home tells the gate as soon as its first read is in, while the launch still covers it, and the deck opens in place (`showAppWindow(rise: false)`). The launch opens straight onto Home blurred with the deck on its first card, and Home's arrival plays under the blur. From the Settings row the deck still rises as Motion 46 draws. If Home's first read is slower than the launch's longest hold, the launch lifts first and the deck appears in place when the read lands. Caleb watched it on the simulator at 5:18 PM Central ("i like it"). This replaces, in the committed plan: Builds 3's "the launch cover is gone, Home's arrival motion has ended", Builds 9's beat and rise from the launch, Decided 8, Done when 1's "a beat after Home has arrived", and the launch half of Done when 10. It also replaces Part A's A1 and Part B's B1 (the beat in the opener). `design/motion/MotionWhatsNew.dc.html`, its row in `design/INDEX.md`, the Window README's "It rises…" rule, and the Motion 46 board on the canvas still draw the old open; the canvas has a note saying so (Dec 16), and the rest wait for a "Design:" commit (open questions).

## What was built

From the boards `V2WhatsNew`, `V2WhatsNewCard`, `V2WhatsNewAlso`, `V2WhatsNewOne`, `V2WhatsNewLarge` and `V2SettingsWhatsNew` (light and dark) and Motion 46, copied into `design/` in Part G's "Design:" commit from the canvas Rounds · What's new at `1797402274-4738`.

- **Part G · Groundwork** (no screen): the plan committed; the "Design:" commit with the six boards and their dark twins, Motion 46, and the new `Window` design-system component (`design/system/components/Window/`); the canvas row in `docs/SOURCES.md`; the card model (`WhatsNewCard`, `WhatsNewAlsoLine`, `WhatsNewRelease`, limits as asserts and `overLimits`); the amounts (`WhatsNewAmounts`); the shared `sparkle` icon; the frame's strings.
- **Part A · When it shows:** the memory (`whats_new_seen`, the whole version, per phone, beside `launch_seen`); the rule as one pure function (`whatsNewStart`); reading both before the first frame in `main.dart`; seen the moment it opens; the shared after-Home gate in `lib/core/after_home/` (one show per open, in order, ready for `tour-1`); What's new as the gate's show (`order` 20); the Settings row, first in the Help group.
- **Part B · The deck:** the `Window` component in `lib/core/widgets/window/` (`AppWindow`, `WindowBackdrop`, `WindowHeading`, `WindowDots`, `WindowDeck`, `WindowFrame`, `WindowFit`, `showAppWindow`); the deck in `lib/features/whats_new/deck/`; Motion 46 with Reduce Motion's crossfade; three layouts by fit, including `V2WhatsNewLarge`'s; screen readers.
- **Part C · The 1.6 cards:** `currentRelease()` returns 1.6.0 (`const whatsNewVersion = '1.6.0';`): React and reply, Crew chat, Plans from a message, Nudge who hasn't answered, then Also new with five lines. Four pictures drawn in Flutter from tokens; one new icon, `at`. Every word is in Part C's note and PR 112.
- **Part D · Release steps:** the notes template's "Preview cards", `docs/RELEASES.md`'s steps for every release and hotfix, and `scripts/release.py` failing a release with no card or with app cards for another version (12 self-test cases).
- **The join:** `test/board_shots/whats_new_1_shots.dart` with the six boards and their dark twins, in `docs/built-boards.json` (not shipped); the eight Settings goldens remade for the new row.
- **The close:** `.claude/skills/ship-check/SKILL.md` item 6 and the comment at the top of `.github/workflows/release.yml` now mention the preview cards (left for the close by Part D); one test comment updated for the cold-start change.

## What was left out, and why

Everything on the plan's "Not yet" line: an opt-out for a release with nothing to say, the server hold switch (`whats-new-2` if ever wanted), cards from the server, a history of past releases, a button on a card, tips over the real screen, video, an "updated" push, and the tour (`tour-1`, which joins the gate with one line; Part A's note says how). The review found none of them built.

## Schema changes

None. Nothing on the server, so no migration, no access rules and no `/rls-audit` (the plan says so); the database tests still pass on `dev` (below).

## Decisions made along the way

Each part's decisions keep their numbers and are in its note; PR 112's "Decided" lists the ones a person sees.

- **The cold start** (Caleb, Dec 16), above. It supersedes A1 and B1.
- **G1 to G7:** words read from the strings file when drawn; the limits, including an Also new line at most 50 characters (G2); no Also new window when a release has no lines (G3); `currentRelease()` a function; the opener through a provider; "1.6" for 1.6.0 (G6); the gate sorts its shows.
- **A2 to A6:** only a cold start that lands on a group's Home counts; leaving Home before the deck spoils the open (a push opened from closed doesn't mark `BroughtBack`); nothing shows when the memory or version can't be read; a bad stored value counts as nothing, a downgrade shows nothing; `arrived(context)` returns what it showed.
- **B2 to B12:** the deck's own dots; three layouts by fit (the third, everything scrolls, is drawn on no board); swipe down closes past `space8 × 2` or a sheet fling; no zoom behind the blur; a one-card release reads "What's new" with no count; a picture never scales its text; the where line stays at the largest text; focus sent back to the Settings row once the deck has gone (B9); peeks scale from their inner edge; Next to Done crossfades; windows more than one away aren't built.
- **C1 to C7:** words tuned to `dev` on Dec 16 (Plans' line says the crew chat makes events and date polls; Nudge's where "Your event, Waiting on"; Crew chat's "Crew tab, under your group"); Also new as Decided 14, with one-off plans first and "Tap a reply…" dropped; the `ticket` icon for one-off plans; pictures drawn at a fixed width and shrunk whole; clipped as the board clips.
- **D1 to D5:** a card in the notes is a `###` heading under "Preview cards" other than Also new and the template's own; the version line `const whatsNewVersion = 'X.Y.Z';`; the notes' cards aren't held to the card limits (the app's are); "Before submitting" opens the preview on TestFlight; sections found by their whole heading line.
- **Not on the 1.6 cards:** `notify-1`'s "Mentions get through a mute" line. `notify-1` merged (PR 111) after Part C was built, and Decided 14 let its line replace the last Also new line; the join didn't. Release prep can make that swap (open questions).

## Names added or changed

No tables, server functions or push kinds, so `docs/names.json` doesn't change. New in code: the `Window` component's names (Part B's note), `AfterHomeGate` and `AfterHomeShow`, `WhatsNewSeenStore`, `WhatsNewShow`, `WhatsNewOpener`, `WhatsNewAmounts`, `WhatsNewPictureAmounts`; icons `sparkle` and `at`; the preferences key `whats_new_seen`; the `whatsNew…` and `settingsWhatsNew…` strings.

## Known bugs and rough edges

- **The Settings footer reads `AppConfig.versionName`** (`lib/core/config/app_config.dart`), typed by hand, not the installed version. 1.6.0's release prep must raise it with `pubspec.yaml`, or Settings will say 1.5.1 under a deck that says 1.6.
- **`pubspec.yaml` is 1.5.1 on `dev`.** Until release prep raises it to 1.6.0 the app has no cards for its version: nothing shows and the Settings row hides. Builds for testing need `--build-name 1.6.0`.
- **Focus on open** relies on each phone's own dialog handling (the route scopes and names itself, the heading is a header); nothing moves it by hand. Phone step 7.
- **The picture's "Not now"** is a pill with words, as the What's new board draws it; the chat itself shows a small ×. Part C asked whether it should match.
- **In the goldens only,** the window's shadow draws as a flat band (tests turn shadow blur off), and `V2WhatsNewLarge` is drawn at the tests' 3.1× text.
- Right-to-left isn't handled (a swipe left always goes on); the app is English only.

## Done-when checks

From the plan. "Passed" means the tests or checks named ran green on `dev` at `9eff05d` in this close; the phone steps are Caleb's.

1. Passed, as changed by Caleb on Dec 16 (in place under the launch, no beat): `whats_new_rule_test.dart`, `whats_new_start_test.dart` (opens once, under the launch, also with Reduce Motion; not on reopen). Simulator: Caleb's Mac, v1.5.0 then the joined build over it, Dec 16 (deck once, not on reopen); the cold start watched by Caleb at 5:18 PM Central. Real phones: not run. Phone step 1.
2. Passed: `whats_new_rule_test.dart`, `whats_new_start_test.dart`. Phone step 3.
3. Passed: `whats_new_rule_test.dart` (fixes-only, skipped versions, same version new build). Not run on phones; it needs two store releases.
4. Passed: `whats_new_start_test.dart` and `after_home_gate_test.dart` (push cold start, push as Home arrives, background). Phone step 4.
5. Passed: `whats_new_start_test.dart` (sign-in); setup and Allow notifications keep the tabs shut. Phone step 5.
6. Passed: `whats_new_start_test.dart`, `whats_new_settings_row_test.dart`, `whats_new_rule_test.dart`.
7. Passed: `whats_new_deck_test.dart` and the board goldens (`V2WhatsNew`, `V2WhatsNewCard`, `V2WhatsNewAlso`, `V2WhatsNewOne`, light and dark). The simulator walk on Dec 16 (light and dark). Phone step 2.
8. Passed: `whats_new_deck_test.dart` (Next, both swipes, X, the blur, swipe down, Android back, on every window). Phone step 2.
9. Passed: `whats_new_deck_motion_test.dart` (everyday phone at 3.1×, smallest phone, large phone), `V2WhatsNewLarge`'s goldens. Phone step 8.
10. Passed for the Settings open and Reduce Motion: `whats_new_deck_motion_test.dart`. The launch open is now no motion at all (Caleb's change). Phone step 9.
11. Passed in tests: `whats_new_deck_motion_test.dart` (dialog name, "Card 1 of 5", picture label, header first, peeks silent, focus sent back to the row). With VoiceOver and TalkBack: not run. Phone step 7.
12. Passed: `whats_new_settings_row_test.dart` and the `V2SettingsWhatsNew` goldens; the eight Settings goldens that changed are under "Look changes" in PR 112. Phone step 6.
13. Passed: `release_cards_test.dart` (the words, limits, `onlyOn`, pictures light and dark on a 320- and 430-point phone at 1× and 3×).
14. Passed: `after_home_gate_test.dart` (an earlier show takes the open), `whats_new_start_test.dart` (off until `main.dart`).
15. Passed: `python3 scripts/selftest.py`, 140 of 140, including the 12 release-check cases.
16. Passed: no golden changed but Settings' (PR 112's "Look changes"), the 12 new boards are in `docs/built-boards.json` with goldens; on `dev` at `9eff05d`: `flutter analyze` no issues, `python3 scripts/check_all.py` clean (188 built boards), the full `flutter test` 6,580 passed, 25 skipped, the database tests 97 of 97 files (4,289 tests) on a scratch Postgres, and GitHub CI green on PR 112's last commit (`82f3d11`) and on PR 110.

The close's `reviewer` pass over the whole piece against the plan found nothing to fix: no "Not yet" item built, every Builds line present, no part's leftovers, every board with its goldens and entry, no hard-coded values, and the release check reads `1.6.0` from `release_cards.dart`. Its notes are the cold-start wording above and focus on open (phone step 7).

## Where the next piece picks up

1. **Real phones** (Caleb): `docs/sprints/whats-new-1-phone-steps.md` with a 1.6.0 build over 1.5, on an iPhone and an Android phone, along with the other pieces' phone steps.
2. **1.6.0 release prep:** raise `pubspec.yaml` and `AppConfig.versionName` to 1.6.0, write 1.6.0's notes in `docs/releases/` with "Preview cards" matching `release_cards.dart` (and decide on `notify-1`'s Also new line), then `python3 scripts/release.py check`.
3. **After 1.6.0 ships:** move the What's new boards to "In the app" and swap them for the app's screenshots (`/board-shots`), which also settles Motion 46's cold-start drawing; then `tour-1`, which joins the gate ahead of What's new.
