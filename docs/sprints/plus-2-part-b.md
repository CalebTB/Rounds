# Rounds+ piece 2 · Part B · App icons

Built Dec 25 and 26, 2026 on `plus-2/app-icons`, from the approved `docs/sprints/plus-plan.md` (approved by Caleb on Dec 25, 2026), piece `plus-2`, Part B. Cut from `dev` at `434dc8b`. Two pull requests into `dev`: 169, "Plus 2 · Part B: app icons", merged Dec 25 before the icons' iPhone files were pushed, and a second, "Plus 2 · Part B: the icon files", with those files.

The close folds this note into `docs/sprints/plus-2.md`.

## What was built

Builds 3, and its share of Done when: "each matches its board; a free group sees them locked; a lapse returns … the icon to the standard one."

- **The newer plan, unchanged**, as the first commit: `docs/sprints/plus-plan.md` (five icons, Caleb, Dec 25, 8:22 PM Central).
- **Settings' App icon row** (V2SettingsAppIcon): its own group under Appearance, the icon on now as its picture and its name under "App icon". Only on a phone that can swap its icon, in a build that carries the other icons, so never on Android.
- **The picker** (V2AppIconPick, V2AppIconPicked): pushed over Settings, back reads "Settings". Standard and the five, each with its picture, name and mark. A tap swaps the phone's icon; the check moves at once and the iPhone shows its own message (V2AppIconChanged is the phone's to draw).
- **Locked** (V2AppIconLocked): a person with no group on Rounds+ sees the five behind a padlock, Standard still theirs, and the Rounds+ card with See Rounds+ under them.
- **Motion 63** (`design/motion/MotionAppIcon.dc.html`): the row darkens on press, the new check pops in from 0.6 on `ease-pop` in `duration-fast` while the old one fades to its ring. With Reduce Motion the check only fades. If the phone refuses, the check goes back and a toast says so.
- **Back to Standard:** each time Rounds opens or comes to the front wearing another icon, it asks the server whether any of the person's groups still has Rounds+ (`group_has_plus`, plus-1 Part A). On a "no", the phone goes back to its first icon and shows its own message.
- **The phone's side:** a method channel, `rounds/app_icon`, answered in `ios/Runner/AppDelegate.swift` with `setAlternateIconName`. No new package.
- **The five icons' iPhone files** (the second pull request): `ios/Runner/AppIconCoral.icon`, `AppIconMono.icon`, `AppIconParty.icon`, `AppIconDaylight.icon` and `AppIconMidnight.icon`, made in Icon Composer 1.2 from the shapes and colours of the art, each with its everyday, dark and tinted looks, and named in the Runner target's "Alternate App Icon Sets" for Debug, Release and Profile. The main icon is unchanged. Xcode writes the five names into the built app; nothing is written by hand in `Info.plist`.
- **The boards and the art, into `design/`** (Caleb's yes on a card, Dec 25, 8:54 PM Central): the seven boards light and dark, Motion 63, and the fifteen icon pictures under `design/system/assets/AppIcons/`, indexed in `design/INDEX.md` and `design/index.json`. The six pictures the picker draws are in `assets/app_icons/`.

Every file this part touched outside its own new ones:

| File | Why |
| --- | --- |
| `lib/core/navigation/app_routes.dart`, `app_tabs.dart` | The picker's page under Settings on each tab, and Group settings over it |
| `lib/core/navigation/app_shell.dart` | `AppIconReturn` round the tabs: the check on open |
| `lib/core/theme/theme.dart` | Exports `app_icon_amounts.dart` (not in the list given before building) |
| `lib/features/settings/settings_screen.dart` | The row, after Appearance |
| `lib/l10n/app_en.arb` and its generated files | Twenty strings, after `settingsAppearanceNote` |
| `pubspec.yaml` | `assets/app_icons/` |
| `ios/Runner/AppDelegate.swift` | The icon channel |
| `design/INDEX.md`, `design/index.json` | The new boards and Motion 63 |
| `docs/built-boards.json`, `test/board_shots/board_shots.dart` | Four boards built, with their goldens |
| `test/board_shots/board_world.dart` | `pump` takes `overrides`, so a shot can stand in for the phone's icon |

## What was left out, and why

- **Android.** It keeps its icon in 2.0 (the plan). No row shows there.
- **The Buy screen.** It is plus-1 Part B's. See Rounds+ opens Group settings for now (B1).
- **The theme-matched icons.** A later release (Caleb, Dec 25).
- **V2AppIconChanged, V2AppIconHome and V2AppIconStyles have no golden.** They are the iPhone's own message, its Home Screen and how it tints an icon.

## Schema changes

None. It reads `group_has_plus` from plus-1 Part A.

## Decisions made along the way

All defaults, waiting on Caleb, unless a name is given.

- **B1:** See Rounds+ opens the selected group's Group settings, pushed over the picker, with back reading "App icon". The Buy screen isn't built and the photos join's `openRoundsPlus` isn't in `dev` yet. plus-1 Part B points this at the Buy screen: one line in `app_icon_screen.dart`. With no group selected (a one-off), the button is left out.
- **B2:** a locked row leads where See Rounds+ leads. The board gives it no target of its own.
- **B3:** the toast is the app's usual problem toast, "Couldn’t change your icon." with a Retry button, where the board writes "Try again." in the line.
- **B4:** Rounds+ is asked about when the picker opens and on a pull down, and by the return check on each open. A lapse sends nothing live (plus-1 Part A).
- **B5:** the return to Standard needs the server's "no". Offline, signed out or a server that can't be reached leaves the icon alone, and the next open asks again. A person in no group at all goes back to Standard.
- **B6:** a person whose Rounds+ ended while the picker is open keeps the check on the icon they wear, the others lock, and Standard can still be picked. The next open puts Standard back.
- **B7** (Caleb, Dec 25, 11:09 PM Central: "if you are in one group, this is unlocked for any rounds+ membership group you are in"): one group on Rounds+ is enough. The line under the list names the selected group when it has Rounds+, or else the first of the person's groups that does.
- **B8:** the row and the picker need both an iPhone that says it can swap icons and a build that carries the other icons. A build without them shows no row rather than a picker that fails.
- **B9:** the picker's pictures are the icons' own drawings (`assets/app_icons/`), the everyday look in light and dark, as on the boards. The metadata block in each file is taken out of these copies; the copies in `design/` are whole.
- **B10:** sizes the boards draw that have no token are in `lib/core/theme/app_icon_amounts.dart`: the 48 point picture, its corner, the 14 point check, the 20 point padlock and the pop's 0.6. The list uses the app's shared grouped list, so its corners are `radius-md` where the board writes `radius-lg`, and the Settings row's second line is the shared row's `footnote` where the board writes `callout`.
- **B11:** the Rounds+ chip on the locked card is this part's own small widget. The photos join brings a shared one (`RoundsPlusChip`); the close can fold the two together once both are in `dev`.
- **B12:** tests have no phone to swap an icon on, so every Settings golden that shipped stays as it is: the row isn't there. Only this part's four shots stand in for the phone. A real iPhone's Settings will show the row; the next `/board-shots` run takes that picture.

- **B13:** a swap the phone made but answered with an error counts as made: the picker asks the phone what it wears before putting the check back. The iOS 26.3 simulator does this every time, when Apple's own "You have changed the icon" message fails to load.

## Names added or changed

None in `docs/names.json`: no table, server function or tab. The five icons are named `AppIconCoral`, `AppIconMono`, `AppIconParty`, `AppIconDaylight` and `AppIconMidnight` to the phone (`lib/features/app_icon/app_icon_choice.dart`); the iPhone's icon files must carry the same names.

## For the other parts

- **plus-1 Part B (Buy screen):** point See Rounds+ at the Buy screen in `AppIconScreen._seePlus`.
- **plus-1 Part C (pass rows, locked state):** `appIconPassProvider` reads `group_has_plus` once per group. If Part C brings one shared "does this person have Rounds+" read, the picker and the return check should use it.
- **The photos join and themes-1/engine** share `app_en.arb` and its generated files, `docs/built-boards.json`, `board_shots.dart`, `design/INDEX.md`, `design/index.json` and one spot in `settings_screen.dart` (the engine adds its row after Appearance too). Whichever merges second keeps both.
- **The close:** run `/board-shots` for V2SettingsAppIcon on a real iPhone (B12), and decide B11.

## Known bugs and rough edges

- The iPhone shows its own "You have changed the icon" message on the return to Standard too. That is Apple's, and can't be turned off.
- Dark, tinted and clear looks of the five are the iPhone's to draw from each icon's file; the picker always shows the everyday look.
- **In the iOS 26.3 simulator** (Xcode 26.3, Dec 25): all five and the return to Standard changed the Home Screen, in the everyday, dark, tinted and clear looks. Each change also came back as an error there, with the simulator failing to load Apple's message and then refusing the next change until its service was restarted (B13 is the answer in the app).
- **On Caleb's iPhone, iOS 27.2.1** (Dec 25, a staging build with the icon files): "this works!". Phone steps 4 to 6 are still his to walk in full.
- **Nothing older than iOS 26 was tried.** No older simulator is on the Mac. The build carries flat pictures of each icon for older versions, which is a good sign and not proof. Phone step 10.
- **Notifications may keep the old icon for a while.** A push carries no icon: the iPhone adds it. Developers report that since iOS 18.1 Notification Center can keep showing the standard icon after a change, sometimes until a restart. That is the iPhone's, and the app can't clear it. Phone step 7.
- Xcode's icon compiler warns "No applicable app icon found" for the five. They work anyway.
- Midnight is the faintest of the five when tinted on a dark Home Screen.

## Done-when checks

| Line | Result | How |
| --- | --- | --- |
| Each matches its board | Passed here, phone steps 1 to 5 | Goldens for V2SettingsAppIcon, V2AppIconPick, V2AppIconPicked, V2AppIconLocked, light and dark, looked at beside the boards; `app_icon_sizes_test.dart` on the smallest and largest phones at 1x, 2x and 3.1x text; `app_icon_motion_test.dart` for Motion 63 |
| A free group sees them locked | Passed | `app_icon_screen_test.dart`, "Without Rounds+" |
| A lapse returns the icon to the standard one | Passed here, phone step 6 | `app_icon_return_test.dart` |
| Members of a Rounds+ group can pick from five icons, on iPhone | Passed here, phone steps 3 to 5 | `app_icon_screen_test.dart`, "With Rounds+"; `phone_app_icon_test.dart`; `supabase_app_icon_repository_test.dart` |
| Android keeps its icon | Passed, phone step 9 | `phone_app_icon_test.dart`; `app_icon_screen_test.dart`, "has no App icon row" |

## Phone steps

On an iPhone with a staging build, signed in to a group. The test switch has been on on staging since Dec 25, 2026 (`docs/RELEASES.md`, "Staging, before the first test").

`set_test_plus` answers "not signed in" from the Supabase SQL editor, because it works only for a member of the group. Run it as the group's owner, in one go, on `staging-dev` and never on live. `'active'` gives the group Rounds+ and `'lapsed'` ends it:

```sql
begin;
select set_config('request.jwt.claims',
  json_build_object('sub', owner_id, 'role', 'authenticated')::text, true)
from public.groups where id = '<group id>';
select public.set_test_plus('<group id>', 'active');
commit;
```

1. With no Rounds+: open your profile, Settings. Under Appearance there is an **App icon** row with the Rounds icon and "Standard".
2. Tap it. Standard has the check; Coral, Mono, Party, Daylight and Midnight have padlocks; the Rounds+ card is under them. Tap **See Rounds+**: Group settings opens, and back returns to App icon.
3. Give the group Rounds+ (`'active'`), pull down on App icon. The padlocks become rings and the line names the group.
4. Tap **Coral**. The check pops onto Coral, the iPhone shows its own message, no "Couldn’t change your icon" toast shows, and the Home Screen wears the coral icon. Back: the Settings row says "Coral". Then tap **Mono**: a second change works too.
5. Try each of the five, then look at the Home Screen in the phone's Dark, Tinted and Clear icon looks. Each should hold up.
6. End Rounds+ (`'lapsed'`). Leave Rounds and come back to it. The iPhone shows its message and the icon is Standard again; the picker shows the padlocks.
7. With Coral on, have someone send a chat message so a new notification arrives. It should wear the coral icon, as should Rounds in Spotlight and in the iPhone's Settings. If the notification shows the standard icon, restart the phone and try one more.
8. With Rounds+ on and Coral picked, turn on Airplane Mode and open Rounds. The icon stays Coral.
9. On an Android phone: Settings has no App icon row.
10. On an iPhone older than iOS 26, if one is to hand: steps 1 to 6 again.

## Checks

See the pull request for the counts on its last commit.
