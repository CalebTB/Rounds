# Sprint 14 · Dark mode

Dates: Dec 5 to Dec 5. Status: in progress (finished in code; waiting on Caleb's phone steps).

## What was built

Branch `sprint-14/dark-mode`, two commits on `main` at `28cebc8`.

- **The dark theme, from the same tokens.** `tool/theme_generator.dart` now ships `['light', 'dark']`, so `AppColors.dark` and `AppShadows.dark` are generated from `design/tokens.json` beside the light ones. `AppTheme.dark` is built the same way as `AppTheme.light` (`lib/core/theme/app_theme.dart`).
- **The app follows the phone.** `lib/app.dart` sets `darkTheme` and `ThemeMode.system`, with no switch inside Rounds. A change of setting shows on the next frame (decision 2).
- **What the phone's own pieces look like, from the theme.** A new theme extension, `SystemLook` (`lib/core/theme/system_bars.dart`, read with `context.systemLook`), carries two things:
  - The status and navigation bar icons over `bg`: dark icons in light, light icons in dark. The app root's `AnnotatedRegion` reads it.
  - Which of Apple's buttons sits on the ground: black in light, white in dark. `AppleSignInButton` reads it unless a style is passed in; Welcome still passes white.

  No widget asks which theme is showing.
- **The keyboard follows the theme.** Every input is a Material `TextField`, whose keyboard takes the theme's brightness. Nothing needed changing.
- **Three things stay light, wrapped in `KeepLight`** (`lib/core/widgets/layout/keep_light.dart`):
  - the launch cover (Motions 1 and 2), with Motion 2's mark still landing in Home's own colours (decision 4);
  - Welcome, the whole screen (`DarkWelcome` is `data-theme="light"`);
  - the QR tile on Invite to group (`MvpCrewInvite`'s `data-theme="light"` island). Its hint line stays outside the island and goes dark.

  Photos needed nothing (decision 5). The native launch screens were already plum in both themes.
- **Every screen walked against its dark board** (decision 1):
  - All 119 boards in `design/screens/dark/` were compared, including `DarkWebInvite`. Six reviewers each took a set, plus one for the shared components.
  - None of the 119 boards needed a fix.
  - Two shared fixes came out of it, both so nothing is left behind on a live switch:
    - **Scrims follow the theme while a route is open.** A new mixin, `ThemedScrim` (`lib/core/widgets/sheet/themed_scrim.dart`), is used by the app's sheet, the rising form (`risePage`), the iPhone wheels and iPhone's action sheet. Before, each one kept the scrim it opened with.
    - **The switch's off-track edge** fades to a clear `outline`, not `Colors.transparent`. That fade passed through a darker purple in dark.
- **The contrast test**, `test/theme/token_contrast_test.dart` (decision 6).
- **Appearance in Settings** (Caleb asked, Dec 5; decision 9). After the build, Caleb asked for a dark mode setting, against the plan's "no switch inside Rounds".
  - Settings now has an Appearance section: Automatic, Light or Dark on the view switch, under an overline heading laid out like "Remind me before an event", with "Automatic matches your phone." under it.
  - Automatic, which follows the phone, is the default.
  - The choice is kept on this phone (`ThemeChoiceStore`, `shared_preferences`), read in `main()` before the first frame, and shows at once.
  - Launch, Welcome and the QR tile stay light whatever is picked.
  - Files: `lib/core/appearance/`, `lib/features/settings/settings_appearance_section.dart`.
- **Invite from Home no longer flashes Crew** (Caleb, Dec 5; decision 10). Home's Invite and Invite more went by way of the Crew tab (`/crew/invite`), so Crew showed for a moment before Invite to group pushed over it. They now push it over Home (`AppRoutes.inviteOn(home)`), and back reads Home. Crew's own Invite is unchanged.

### The launch (Dec 5, on `sprint-14/launch-motions`)

Built from "Builds, the launch" in the revised Sprint 14 entry (plan revision 50) and the boards `design/motion/MotionLaunch.dc.html`, `MotionStart.dc.html` and `MotionResume.dc.html`. Caleb approved four defaults before the build (decisions 13 to 16).

- **One spinning mark** (`lib/core/launch/spinning_mark.dart`).
  - Two small circles, ±24 apart in the mark's 120 box at .55 scale, pop in, then turn around the middle, one turn per `durationLoader`.
  - When the app is ready they grow and join (`durationBase`, `easeGlide`) on a last eased turn (`easeSettle`), and the lens pops.
  - `CirclesMark` gained `turn`; only the circles turn, never the lens. The breathing loader is gone from the launch.
- **Motion 1 (first open):** the spin replaces the circles sliding in (`WelcomeIntroSchedule.appear`, `spin`, `join`, `rest`). A first open is ready at once, so it spins exactly one turn. Everything after the join is as built.
- **Motion 25 · Starting up (cold start signed in)** replaces Motion 2 (`launch_cover.dart`, `StartUpSchedule`).
  - It spins until ready (decision 13), finishing only as a turn ends, so it always runs at least one turn. No turn starts after the 10 s cap.
  - Then the overlap opens into the screen as a circle cut out of the plum (`OpeningCover`, decision 17), as the logo fades.
  - As it opens, Home's arrival plays (`StartUpArrival`, `ArrivalCue`): the top bar and title fade in, the cards rise `space-6` over `durationBase` a stagger apart, and the tab bar slides up. These are Motion 23's pieces, held on the cue.
  - Landing elsewhere, as from a push or a link, it opens onto that screen. The flight to the top bar's mark is gone.
- **Motion 26 · Quick load-in (coming back)** (`load_in_cover.dart`, `LoadInSchedule`).
  - When the app is hidden, the plum and the joined logo go up. On iPhone the app switcher's card is the phone's own view (decision 14), put up on the scene's `didEnterBackground` (`ios/Runner/AppDelegate.swift`). It comes down once the app's plum is drawn, over the method channel `rounds/app_switcher_card` (`AppSwitcherCard`).
  - Coming back, the logo holds `durationPress`. Then, after `AppConfig.loadInAfter` (1 minute) or more away, the overlap opens onto the screen you left as the logo fades.
  - Under a minute, after a push tap or a link (`BroughtBack`, marked by the push-tap and link handlers), or with Reduce Motion, the plum just lifts with the fast crossfade. A tap that lands while it opens turns it into the crossfade too.
  - Control Center, permission prompts and the share sheet don't hide the app, so nothing goes up.
- **Reduce Motion:** all three are the fast crossfade, with the joined logo still.
- **Seen in the iPhone 17 simulator, in dark** (screen recordings, Dec 5):
  - Motion 25's spin, join, opening and Home cascade;
  - the plum logo card in the app switcher;
  - coming back under a minute as the crossfade;
  - coming back after 66 seconds as the load-in onto the screen left.

## What was left out, and why

- **Home's half of Motion 2, and Welcome's buttons rising one by one** (Sprint 13's open question). The entry says "Motions: none new", so neither was built.
- **Dark styles for `web/terms/` and `web/delete-account/`.** The plan names only the invite page as following the browser. `web/join/` and `web/auth.html` already do, with the dark token values.
- **The group selector and the five tabs** the Motion 25 and 26 boards are drawn over: v2, per the entry's "Not yet". The motions land on today's Home.
- **Motion 26's bell dot popping and "New" chip fading in** (decision 15): what changed while away arrives as it does today.
- **The Motion 2 code was removed** through `/prune` on Dec 5, after Caleb's yes (decision 16):
  - the files `lib/core/launch/home_mark_finder.dart`, `return_cover.dart` and `gathering_mark.dart`;
  - `ReturnSchedule`;
  - `LaunchAmounts.circlesApart`, `circlesFrom` and `returnMark`.

  The board `design/motion/MotionReturn.dc.html` and its index row are for Caleb to retire on the canvas; `design/` is read-only here. Flutter after the removal: 5,007 passed, 25 skipped.
- **The rest of `/prune`, Dec 5:** a scan of the whole app found four more groups nothing used, and Caleb said to remove all four.
  - **The mail-app opener**, left from Check your email's Open mail app button, which Sprint 13 removed (decision 26 there):
    - `lib/core/mail/` (`MailAppOpener`, `PhoneMailAppOpener`, `mailAppOpenerProvider`);
    - Android's `rounds/mail_app` handler in `MainActivity.kt`;
    - the test fake, the test and the harness's `mail` option;
    - the strings `codeOpenMailApp` and `codeOpenMailAppFailed`;
    - the `mail` icon and `assets/icons/mail.svg`.

    Check your email's test still proves the button never shows, by its old words.
  - **Ten strings no code read:** `homeEmptyTitle`, `homeEmptyMessage`, `crewEmptyTitle` and `crewEmptyMessage` (Sprint 0); `accountSheetTitle`, `accountSheetNote`, `accountSignOut`, `accountCancel` and `accountSignOutFailed` (Sprint 11); `moneyTabNudgeSettled` (Sprint 10).
  - **The `.gitkeep` files** in `lib/core/auth/` and `lib/core/widgets/`.
  - **`ExpenseAmountField`'s `focusNode` and `enabled`**, which nothing passed.

  After both removals: 5,000 passed, 25 skipped (the seven mail-opener tests went with it). Analyze, `check_all.py` and `selftest.py` clean.
- **Android's app switcher card** waits with Android.
- **Android's own date and time pickers** weren't checked by eye. Android is on hold. They take their colours from the Material theme, which now has the dark values.

## Schema changes

None. No migration, so no `/rls-audit` and no database test run this sprint.

## Decisions made along the way

Each is for Caleb to keep or change.

1. **How the walk was done.**
   - A script compared every dark board with its light twin. 118 of 119 are the same markup apart from `data-theme="dark"` and their links. `DarkWelcome` is the one exception, set to light. `DarkPalette` has no light twin.
   - So a board's choice of token is the same in both themes, and a screen can differ in dark only where it uses a token whose light value it shares with another token. Four groups split apart in dark:

     | Light value | Tokens that split apart in dark |
     | --- | --- |
     | `#2A1745` | plum · text · on-coral · on-sunny · on-mint |
     | `#CDBFE3` | lavender · on-plum-muted |
     | `#FFFFFF` | surface · raised · on-plum · on-danger |
     | clear | `outline` |

   - Every board element using one of those tokens was checked against the code drawing it, and the code checked back against the boards.
   - Colours not taken from the theme, and colours stored once instead of read on each build, were checked too.
2. **The switch shows at once.** `themeAnimationDuration` is zero. Flutter's default 200 ms cross-fade has no token, and "changes it at once" reads as no fade.
3. **The Android navigation bar** is now see-through, with its buttons following the theme, light on plum. Before, it was "left as the phone has it".
4. **Motion 2's mark lands in Home's own colours.** The cover's plum and on-plum mark stay light. `ReturnCover.home` is the mark on Home's `bg` in the app's theme, so on a dark Home it lands as violet and coral on the dark ground.
5. **Photos need nothing.** A real photo carries no theme colour. The boards' light island around the group photo on `MvpManagePhoto` wraps a drawn stand-in for a photo.
6. **The contrast test's pairs come from the boards.**
   - It covers the 31 text and icon colours drawn against their grounds on the 118 dark boards, each held to its strictest use: 4.5 to 1 for text, 3 to 1 for icons and large titles (WCAG large: 24 px, or 18.66 px bold).
   - Every pair passes in both themes. The lowest is 4.65 to 1 (`on-plum-muted` on `plum` in light); the lowest in dark is 4.67 to 1, as the build notes say.
   - A second test reads the boards for every element that sets both its colour and its background, and fails if a pair isn't in the list, so the list can't fall behind the boards.
7. **`SystemBars.onBg` became `onLight` and `onDark`.** The style over `bg` now differs per theme. `onPlum` stays and equals `onDark`. This replaced a name without asking first (rule 11). Nothing outside `lib/` named it.
9. **Appearance: Automatic, Light, Dark, kept on the phone** (Caleb chose both on Dec 5). There is no board for it. It uses the shared view switch, with the overline heading and footnote laid out as Settings' other sections are. It works offline and signed out.
   - Picking Light or Dark doesn't change the phone's own screens: the share sheet, the photo picker, the Android date and time pickers, and the system alerts follow the phone's setting.
   - The words are new: "Appearance", "Automatic", "Light", "Dark", "Automatic matches your phone.".
   - Your profile's Settings row still says "Notifications, calendar feed, account".
10. **Invite to group opens in the tab it was opened from.** This replaces Sprint 1's decision 1 for Home's buttons ("Home's Invite buttons open it on the Crew tab too, so its back button reads Crew"). The screen now reads its tab for the back label and the way back (`tabOfPage`), as Your profile does.
11. **An unpicked reminder time has its words in the middle** (Caleb, Dec 5). This replaces Sprint 11's decision 28, which kept room for the hidden tick and set the words off to one side.
    - `TileTick` gains `keepsRoom` and `gap`. With `keepsRoom` false, the tick and the space after it take no room while hidden, and open as the tick pops in (Motion 19's `easePop` in `durationFast`).
    - So a picked tile centres the tick and words together, and on a pick the words slide over as the tick grows. They move but never change size. With Reduce Motion on, the room is there at once.
    - Only Settings' reminder times use it. Repeat tiles and person tiles keep the tick's room as before.
12. **Decisions 13 to 16, approved by Caleb before the launch build (Dec 5):**
    - 13: "ready" for Motion 25 means the start has landed past the setup check and, landing on Home, Home's first read has landed (or failed), capped at 10 s.
    - 14: the app switcher card on iPhone is the phone's own view.
    - 15: Motion 26's bell dot and "New" chip aren't built.
    - 16: the Motion 2 code waits for `/prune`.
17. **Both openings are a circle cut out of the plum, showing the real screen.**
    - Motion 25's board grows a `bg` disc with the screen drawn above the plum; Motion 26's board clips the screen with a growing circle. In the app, one `OpeningCover` does both, with Home's own arrival playing under it.
    - Motion 25 starts the circle at its disc's size (0.225 `avatar-lg`), Motion 26 at 0.2.
18. **Home's arrival in Motion 25 keeps Motion 23's order** (top bar and title, then blocks a stagger apart, the tab bar from the third block), started by the cue.
    - The board puts the tab bar two staggers earlier and the header one stagger later.
    - The cards rise as the board draws them (`space-6` over `durationBase`), and there's no "You're in" toast.
19. **The steady spin uses the controller's own progress.** The boards spin on `linear`, which has no token; the code already uses this for plain progress (`Interval(0, 1)`).
20. **Logo fades use `easeSettle`,** the nearest token to the boards' `ease-out`.
21. **"The minute" is `AppConfig.loadInAfter`.** Time away is counted on the app clock, from hiding to showing.
22. **Motion 25 plays only when `main.dart` says so** (`startUpMotionProvider`, as `firstOpenProvider` does for Motion 1). An app started without it, as every test is, opens straight onto its screen; the launch's own tests turn it on. Without this, the many tests that hold Home's first read would wait under the spin.
23. **The new shared pieces' names:** `KeepLight`, `SystemLook` with `AppleButtonTone`, and `ThemedScrim`. None is a table, function, tab or screen, so none is in `docs/names.json`.

## Names added or changed

- No tables, server functions, screens or tabs.
- Code names:
  - `KeepLight`;
  - `SystemLook` and `AppleButtonTone`;
  - `ThemedScrim`;
  - `SystemBars.onLight` and `SystemBars.onDark`, replacing `SystemBars.onBg` (decision 7);
  - `AppTheme.dark`, `AppColors.dark` and `AppShadows.dark`;
  - `context.systemLook`;
  - `ThemeChoice`, `ThemeChoiceStore`, `PrefsThemeChoiceStore`, `themeChoiceProvider` and `themeChoiceAtStartProvider`, with the phone key `theme_choice`;
  - `SettingsAppearanceSection` and the strings `settingsAppearance*`;
  - `AppRoutes.inviteOn`;
  - for the launch: `SpinningMark`, `OpeningCover`, `StartUpSchedule`, `LoadInSchedule`, `StartUpArrival` (`startUpArrivalProvider`), `ArrivalCue`, `LoadInCover`, `BroughtBack` (`broughtBackProvider`), `AppSwitcherCard` (`appSwitcherCardProvider`, channel `rounds/app_switcher_card`), `AppConfig.loadInAfter`, `CirclesMark.turn`, `RiseIn.cue`, `TabBarArrival.cue`, and the `LaunchAmounts` values `spinApart`, `spinScale`, `coverMarkPerAvatar`, `openingFromPerAvatar` and `startUpOpeningFromPerAvatar`.

## Known bugs and rough edges

- **The text field's cursor and focus ring are `plum`**, as the board draws them. In dark that is violet on `surface`, about 3.1 to 1. That meets 3 to 1 for a control, but it is the faintest edge in the app. A board question, not a code fault.
- **"Make a new link" is underlined** on Invite to group, where `MvpCrewInvite` draws no underline. This is from Sprint 13, not dark mode, and the crew reviewer noted it.
- **A scrim switches one frame after the rest.** `ThemedScrim` redraws the barrier after the frame that sees the new theme.
- **The two older local-stack failures** (`cold_start`, `live_answers`) are unchanged. The local-stack tests weren't run this sprint.

## Done-when checks

From `docs/plan/sprint-plan.md`. Tests ran on Dec 5. The simulator check was on an iPhone 17 simulator against the local stack. The phone steps are in `docs/sprints/sprint-14-phone-steps.md`.

| Done when | Tests | Simulator | Real phone |
| --- | --- | --- | --- |
| Every screen in the design index walked in dark on an iPhone and an Android phone | Board-by-board code check of all 119 dark boards, with no fixes needed | Partly: launch, Welcome, Sign in as, Your profile setup, the birthday wheel | Not run |
| Switching between light and dark while Rounds is open changes it at once, with nothing left behind | Passed: `sprint14_done_when_test.dart` (one frame; bars and keyboard follow; a signed-in Home), `themed_scrim_test.dart` | Passed: both ways on Your profile setup, with the keyboard up, and with the wheel open (its scrim followed) | Not run |
| A test checks every text and icon colour against its ground, from the tokens | Passed: `token_contrast_test.dart`, 31 pairs in both themes, plus the boards guard | n/a | n/a |
| The QR code still scans with the phone in dark | Passed: the QR is light `plum` on light `surface` in dark, and its hint is dark `textMuted` | Not run | Not run |
| No widget asks whether the theme is dark | Passed: `check_dart.py` (proved by `selftest.py`, "a dark check"), and a test scanning `lib/` | n/a | n/a |

## Checks, Dec 5

- **Flutter:** 4,983 passed, 25 skipped (the local-stack tests), before Appearance and the Invite fix. After them, see "After the build" below.
- **Checks:** `check_all.py` clean (names, references, Dart rules on 1,365 files, release guards, push words); `flutter analyze` clean; `selftest.py` 85 of 85.
- **Database:** no change, not run.
- **Design checks:** six read-only reviews covered every board and the shared components. They found no must-fix, and two should-fixes, both made (the scrims and the switch edge).

## After the build, Dec 5

- **Flutter after the three changes:** 4,993 passed, 25 skipped (the local-stack tests). Analyze and `check_all.py` clean.
- **Appearance (decision 9).** `theme_choice_test.dart` covers the store, the start value and a pick. `settings_appearance_test.dart` checks that Dark turns the app dark at once and is saved, and that Light holds with the phone in dark while Automatic follows it. The Settings size tests pass at the largest text.

  In the simulator: Dark picked with the phone in light turned everything dark at once, and a relaunch opened in dark.
- **Reminder times (decision 11).** A new test in `settings_prefs_test.dart` checks the centring: the picked tick and words together, and the unpicked words alone, with the tick taking no room. It fails on the old spacing. Seen in the simulator with all three unticked.
- **Invite from Home (decision 10).** `home_screen_test.dart`'s Invite test checks that Crew is never built on the way (it fails on the old route), that the path is `/home/invite`, and that back reads Home and returns there.

  In the simulator: with a new group of one, Invite opened Invite to group over Home, with the Home tab still picked.

## The launch's checks, Dec 5

- **Flutter:** 5,007 passed, 25 skipped (the local-stack tests).
- **Checks:** analyze, `check_all.py` and `selftest.py` (85 of 85) clean.
- **Design check:** one fresh-eyes review against the three boards found no must-fix. Its should-fixes are made:
  - the card lifts a frame later;
  - a late push tap turns the load-in into the crossfade;
  - Motion 25's opening starts at its own size;
  - the imports are in order.

  Home's cascade timing is decision 18.

## The launch's Done-when checks

From the revised Sprint 14 entry. Tests ran on Dec 5; the simulator was an iPhone 17 against the local stack.

| Done when | Tests | Simulator | Real phone |
| --- | --- | --- | --- |
| Fresh install: the mark spins, connects, and Welcome builds as today | Passed: `sprint14_done_when_test.dart` "the launch", `launch_motions_test.dart` Motion 1 | Seen earlier in the sprint, before the spin; not run since | Not run |
| Cold start signed in: spins until Home is ready, then opens onto Home with the tab bar and cards rising; on slow data the spin holds; never short of one turn | Passed (held Home read, three turns with no join; ready at once still one turn) | Passed: screen recording | Not run |
| After two minutes away, the plum logo card in the switcher and the quick load-in; after ten seconds, no opening | Passed (fake clock: 2 minutes load-in, 10 seconds crossfade only) | Passed: the card in the switcher, the crossfade under a minute, the load-in after 66 seconds | Not run |
| A push tapped after a minute away goes straight to its screen | Passed (fake pushes' tap after 2 minutes: event, no load-in) | Not run | Not run |
| Control Center, a permission prompt and the share sheet don't bring up the plum | Passed for `inactive` only, which is what they cause | Not run | Not run |
| With Reduce Motion, each launch motion is a fast crossfade | Passed for all three | Not run | Not run |
| The circles connect only once the app is ready, and nothing looks for the top bar's mark | Passed | n/a | n/a |

## Where the next sprint picks up

Sprint 15 · Release.

1. **Sprint 14 on phones.** Run `docs/sprints/sprint-14-phone-steps.md` on an iPhone, and on an Android phone once Android is back. Merge the PR once it passes.
2. **The two launch screens,** No connection and Update required (`MvpSysOffline`, `MvpSysUpdate`), with `app_config`'s oldest supported version, checked at launch in the order connection, version, sign-in.
3. **Store listings and the hardening pass:** screenshots in light and dark, Apple's privacy answers, Google's Data safety, rate limits, the dependency check, the full access audit, and leaked-password protection.
