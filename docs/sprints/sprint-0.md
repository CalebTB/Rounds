# Sprint 0 · Foundations

Dates: Nov 27 to Nov 29, 2026. Status: in progress. Every check passes in the repo; the "Done when" list still needs a run on real phones before Caleb marks it done.

## What was built

No feature yet, and no screen with a board. Sprint 0's entry lists the ground every screen stands on.

- **Bootstrap** (before this note): the Flutter project, the theme generated from `design/tokens.json`, the app config, the strings file, `supabase init`, the `app_config` migration with its access tests, the seed for the seven test people, and CI with the name, reference and Dart guard checks.
- **Shared components** in `lib/core/widgets/`, each from its folder in `design/system/components/`. Screens import them all from `widgets.dart`.
  - **Controls:** Button (with its loading state), icon button, TextField, Switch.
  - **Bars:** TopBar (all four forms), TabBar.
  - **Content:** Card and section card, list group and ListRow, Avatar and avatar stack, Chip.
  - **Overlays:** Sheet, Toast.
  - **States:** the circles loader, the loading skeleton (static), EmptyState, ErrorState, OfflineBanner (static).
  - **Brand and icons:** the mark and lockup. `AppIcon` draws the boards' own SVGs from `assets/icons/`.
  - **Layout:** `AppScreen`, `AppCenteredBody`, `AppLargeTitle`.
  - **Not built:** DateTile, SegmentedControl and Cover, which are not in Sprint 0's list.
- **Motion,** from the curve and duration tokens only, each going through one Reduce Motion helper (`ReduceMotion`):
  - Motion 3: the loader.
  - Motion 9: the tab crossfade and icon bounce.
  - Motion 10: the push, with the screen underneath drifting and dimming; the iPhone edge swipe back; the sheet rising and leaving.
  - Motion 11: press feedback (0.95 scale and the dim), the switch, the text field taking focus.
  - Motion 12: the toast arriving and leaving, and the Undo drain bar.
  - `app.dart` applies the push to every screen through `appPageTransitions`.
- **Auth interface** in `lib/core/auth/`.
  - `AuthService` is the one way a feature reaches sign-in. `SupabaseAuthBase` holds what the stand-in and the real sign-in share.
  - The stand-in in `stand_in/` signs in to a real Supabase session as one of the seven test people.
  - `AccountButton` is the avatar in each tab's top bar. It opens the "Sign out?" sheet, built like `MvpSettingsSignOut`.
- **"Sign in as":** `stand_in/sign_in_as_screen.dart`, no board. It lists the seven test people with their avatars. It exists in development and profile builds only, and the app opens on it while signed out.
- **App shell** in `lib/core/navigation/`.
  - `app_tabs.dart` is the one list of tabs (Home, Events, Crew). The tab bar and the router both read it, so Money is one more entry later.
  - The go_router redirect sends signed-out people to "Sign in as" and signed-in ones Home.
  - Tapping the current tab takes it back to its root and its list to the top.
- **Tab roots** in `lib/features/{home,events,crew}/`: each shows the shared empty state under its top bar. Home also has its large title.
- **Tests:** 164 Flutter tests in all. The new ones cover:
  - the components;
  - the auth interface and the test people against the seed;
  - the sign-in and sign-out flow;
  - the tabs against `docs/names.json`;
  - every screen at 320 and 430 wide at 1x and 2x text, measured in Roboto;
  - the December boards being findable from `design/INDEX.md`;
  - a colour change in `tokens.json` reaching the generated theme.

## What was left out, and why

- **DateTile, SegmentedControl and Cover:** not on Sprint 0's list.
- **Motion 13 (skeleton pulse, the empty state's drifting circles) and Motion 15 (the offline banner's slide):** their index note says "build each tile when its screen arrives". Their static looks are built now; the motion comes with the first screen that shows them. Caleb agreed.
- **The sink behind a sheet (Motion 10):** left out by Caleb's decision. Sheets get the scrim only.
- **The chip's Count badge:** not needed until a screen shows a count.
- **Release builds:** they have no sign-in until Sprint 4. A release build stops at launch with a message; development and profile builds use the stand-in.
- **The test people's emails on "Sign in as":** dropped. They are always `<name>@example.test`, and on a 320 pt phone at the largest text an address can't wrap.

## Schema changes

None this sprint. `20261127190032_create_app_config.sql` (bootstrap) is the only migration.

The `/rls-audit` passed everything that exists: row-level security and its policy, signed-out and signed-in reads, and no writes for any of the seven people. Its three watch items are under "Known bugs and rough edges".

## Decisions made along the way

Decided by Caleb this sprint:

- **The plan's two calls:** "Sign in as" and the empty tabs are built from the design system with no board. Sign out lives behind the avatar in each tab's top bar, in development builds only.
- **Motions 13 and 15** wait for the first screen that shows them; their static looks are built now.
- **Icons:** each icon is the board's own SVG, copied into `assets/icons/` and drawn with `flutter_svg`, a new package. The design system had said no icon library was fixed.
- **Empty and error pictures:** the boards draw 96 px and 120×80, which aren't tokens. Caleb will add size tokens on the canvas; until then they use the nearest token (`avatarLg`, 64).
- **Toast lifetimes** (3 s confirm, 5 s with Undo) are an allowed exception to "every duration is a token": how long something stays is behaviour, not motion. They are named once, in `lib/core/theme/timing.dart`.
- **Sheets:** the scrim only, with no sink behind, and a close button on every sheet, even one with its own Cancel.

Decided while building, within the rules:

- **`TEST_PEOPLE_PASSWORD`** comes in at build time like the Supabase settings, so no password is written in the code.
- **The named amounts:** hairline widths, motion amounts (press scale and dim, push drift and dim, and so on), gesture thresholds, component amounts and timings are each named once, with their source, in hand-written files in `lib/core/theme/` beside `app_theme.dart`.
- **Sheet padding** follows all 24 screen boards that draw a sheet (`space-6` sides, `space-4` between parts), not `Sheet/preview.html` (`space-4`).
- **Where the README and the motion board disagree,** the build follows the motion board, as the motion-pass table names it the source:
  - The Sheet README rises on ease-settle; Motion 10 glides.
  - The Toast README rises on ease-pop in 300 ms; Motion 12 glides.
  - Motion 12 tints the Undo label coral; the Toast README and build notes say `on-plum`, which is what's built.
- **The text field's label** crossfades between its two sizes instead of scaling, because text never changes size in a motion.
- **The phone-size tests** load Roboto from the Flutter SDK. The test font draws every letter as a full square, about twice Roboto's width, which reported false clipping.
- **iOS project:** the first iOS build with plugins added CocoaPods and the UIScene app delegate. These are Flutter's own migrations; the files under `ios/` changed with them.

## Names added or changed

None in `docs/names.json`. No table or server function was added, and the three tabs were already listed. The route paths live in `lib/core/navigation/app_routes.dart`.

## Known bugs and rough edges

- **The 300 ms wait before a skeleton shows** (`LoadingTiming.quietFor`, from the Loading README) is a duration that isn't a token, and Caleb's exception named only toast lifetimes. This needs his call.
- **The sheet's grabber is 36×4;** the boards draw 36×5, which isn't a token.
- **The sheet's close button** has a 44 pt tap target, so its header row is 44 tall where the boards draw 36.
- **Events and Crew pin their large title in the top bar.** The TopBar README says the large title scrolls with the content, but the boards draw it in the header.
- **`flutter test` checks 2x text.** At its largest setting an iPhone goes to about 3.1x. Only real phones cover that today.
- **Six icons aren't used by a screen yet:** bell, plus, share, more, and Money's pair. Sprints 1 and 2 use them. `lib/core/auth/.gitkeep` and `lib/core/widgets/.gitkeep` are no longer needed. All of these are for `/prune` or Caleb's OK.
- **Watch items from the access audit:**
  - New tables and functions get every privilege by default on the local database. Each migration must revoke and grant back, as `app_config`'s does.
  - The seed's shared password may also work on the live project once the test people exist there.
  - Sign-up is open, so the "member of no group" case needs a test once group tables exist.

## Done-when checks

| Done when | Result | How it was checked |
| --- | --- | --- |
| The empty app opens on a real iPhone and a real Android phone, and the three tabs switch | **Not run on real phones** | Widget test `test/core/navigation/app_tabs_test.dart` passes. Run on the iPhone 17 simulator against the local stack: opens, tabs switch |
| Picking a test person opens the app as them, and signing out returns to the list | **Not run on real phones** | Widget test `test/core/auth/sign_in_as_flow_test.dart` passes. On the simulator against the local stack: signed in as Alex, then Jordan; the session survived a relaunch; Sign out returned to the list |
| A new Claude Code chat can find the board file and the build notes for any December screen from the repo alone | Passed | `test/docs/december_boards_test.dart` checks every Sprint 1–4 screen's board file, its row in `design/INDEX.md` and its set in the build notes |
| Changing one color in `tokens.json` changes it everywhere after a rebuild | Passed in a test; **not run on a phone** | `test/theme/generate_theme_command_test.dart` runs the generator on a changed copy. The guard keeps colours out of widgets, so every screen reads the theme |
| CI is green, and each guard check fails when you break its rule on purpose | Passed locally; **CI not run** (no pull request yet) | `scripts/selftest.py` 43 of 43, including each Dart rule, the line limit, and now `check_all.py` itself. CI runs it on every pull request |
| Nothing is clipped on the smallest and the largest phone size | Passed in tests at 2x; **not run on real phones** | `test/app_phone_sizes_test.dart`: "Sign in as", each tab and the sign-out sheet at 320×568 and 430×932, at 1x and 2x text |

All clean on the last run:
- `python3 scripts/check_all.py`: names, references and Dart, 131 files.
- `flutter analyze`: no issues.
- `flutter test`: 164 passed.
- `supabase test db`: 13 passed.
- `python3 scripts/selftest.py`: 43 of 43.

### Steps on real phones

**Setup:**
- Put `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` and `TEST_PEOPLE_PASSWORD` in `.env.json`.
- A phone can't reach `127.0.0.1` on the Mac. Use the Mac's network address for the local stack (an Android emulator uses `10.0.2.2`), or the live project once the test people exist there.
- Run `flutter run --dart-define-from-file=.env.json -d <device>`. Use `--profile` on an iPhone so the app opens again from the home screen.

1. **Opens and switches tabs.** On each phone the app opens on "Sign in as" with seven people. Pick Sam. Home shows the wordmark, "Home" and its empty state. Tap Events, Crew, then Home. Each crossfades in, and the tapped tab's icon fills. Turn on Reduce Motion and switch again: the icons crossfade instead of bouncing.
2. **Sign in and out.**
   1. Pick Jordan. A loader shows in Jordan's row, then Home opens with "J" in the top bar.
   2. Tap J, then Cancel. You're still signed in.
   3. Tap J, then Sign out. You're back on the list.
   4. Stop Supabase, or turn on airplane mode, and pick anyone. "Couldn't sign in as …" shows with Retry. Restart it and tap Retry.
3. **Colour change.** On a scratch branch, change `plum`'s light value in `design/tokens.json`. Run `dart run tool/generate_theme.dart` and fully restart the app. The titles, the wordmark and the Sign out button should all change. Undo with `git checkout design/tokens.json lib/core/theme/generated/`.
4. **CI.** Open the pull request and watch the guards, Flutter and database jobs. For extra proof, put `Colors.red` in a feature file on a scratch branch: the guards job fails.
5. **Clipping.** On the smallest and the largest phone, set the largest text size: on iPhone, Larger Accessibility Sizes at max; on Android, Font size at max. Go through "Sign in as" (scroll to Taylor), each tab, and the sign-out sheet, looking for cut-off words, "…" and overlaps.

## Where the next sprint picks up

1. Caleb runs the steps above on real phones, opens the pull request for `sprint-0/bootstrap` so CI runs, and marks Sprint 0 done.
2. Turn off sign-ups on the live project. Done on Nov 27: the live project has the `app_config` migration and the seven test people (seed ids, Caleb's password), and Sam signed in against it on the simulator.
3. Run `/sprint 1`. It starts with one migration for `profiles`, `groups`, `memberships` and `group_invites`, with row-level security anchored on `memberships`, and `/rls-audit`. Each migration revokes the default privileges and grants back only what it needs.
