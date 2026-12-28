# Rounds+ piece 2 · App icons and nudge voices

Dates: Dec 25 to 28, 2026. Status: built and merged into `dev`; waiting on Caleb's phone steps. A piece has no sprint tag. It ships with 2.0.

Plan: `docs/sprints/plus-plan.md`, approved by Caleb on Dec 25, 2026, with amendment 2 approved on Dec 27, 2026 (4:54 PM Central, card "Approve it"). The plan holds three pieces; this note is `plus-2`'s.

- Part B · App icons: [`plus-2-part-b.md`](plus-2-part-b.md) (`plus-2/app-icons`, [PR 169](https://github.com/CalebTB/Rounds/pull/169) and [PR 173](https://github.com/CalebTB/Rounds/pull/173), merged Dec 25)
- Part A1 · The nudge voice on the server: [`plus-2-part-a1.md`](plus-2-part-a1.md) (`plus-2/voice-server`, [PR 197](https://github.com/CalebTB/Rounds/pull/197), merged Dec 28)
- Part A2 · The row, the picker and the bell: [`plus-2-part-a2.md`](plus-2-part-a2.md) (`plus-2/nudge-voices`, [PR 205](https://github.com/CalebTB/Rounds/pull/205), merged Dec 28, 12:06 PM Central)
- Hidden piece 1 changed Part B's screens after they merged: [`hidden-1.md`](hidden-1.md) ([PR 194](https://github.com/CalebTB/Rounds/pull/194))

The close is on `plus-2/close`; phone steps in [`plus-2-phone-steps.md`](plus-2-phone-steps.md).

## What was built

Two small things a group with Rounds+ gets. A group without it never hears of either.

**App icons** (Part B, Builds 3, Motion 63). Anyone in at least one group with Rounds+ picks from Standard, Coral, Mono, Party, Daylight and Midnight, on iPhone, in Settings under Appearance (`V2SettingsAppIcon`, `V2AppIconPick`, `V2AppIconPicked`). It is the person's own phone that changes, nobody else's. Once none of their groups has Rounds+, the icon goes back to Standard the next time Rounds opens. Since `hidden-1` the row comes and goes with Rounds+, and the padlocks, the locked card and See Rounds+ are gone (`V2AppIconLocked`). Android keeps its icon.

**Nudge voices** (Parts A1 and A2, Builds 2, Motion 69). The owner of a group with Rounds+ picks how its nudges are worded: Standard, Playful or Dry, under Nudges in Group settings (`V2NudgeVoiceRow`, `V2NudgeVoice`, `V2NudgeVoicePlayful`, `V2NudgeVoiceDry`, `V2NudgeVoiceFailed`). The server writes the voice onto each nudge as it is made, so the push and the bell always say the same (`V2NudgeVoiceWords`, `V2NudgeVoicePushPlayful`, `V2NudgeVoicePushDry`). When Rounds+ ends nudges are Standard again, and the pick is kept for when it is back.

**"Rounds+ is on Sam"** (Builds 1) is `plus-1`'s, by amendment 2 (Decided 11).

Eight boards are built, each with its light and dark golden and its row in `docs/built-boards.json`.

**From the close** (no golden changed), each with its test:

- **An old Retry could undo a newer pick, in both pickers** (Z1, the review's one must-fix). Pick Dry with no connection, then Playful once back: the first toast was still up, and its Retry put the whole group on Dry. Another pick now sends the old toast away.
- **Retry on a refused icon did nothing once the picker was closed** (Z2). It works from wherever the toast shows.
- **The icon stayed after Rounds+ ended if the App icon page had been left open** (Z3), in front or behind another tab. The check on opening read the answer the page was holding; it asks the server again now.
- **A pull down on Group settings reads the nudge voice again** (Z4), so a row whose voice couldn't be read gets its name.
- **The voices ran against a real server for the first time** (Z5): `test/local_stack/nudge_voices_local_stack_test.dart`, below under "Checks".

## What was left out, and why

- **The plan's "Not yet":** a voice for reminders, chat messages or birthdays; a voice for one-offs. The review found none of it built.
- **The theme-matched icons:** a later release (Caleb, Dec 25).
- **Android's icon:** not in 2.0 (the plan).
- **The Rounds+ row on `V2NudgeVoiceRow`** is `plus-1` C's.
- **Board shots as screenshots** (`/board-shots`): after 2.0 ships. Settings with the App icon row needs a real iPhone (B12).
- **`/prune` for `AppIcons.lock` and `AppIconChoice.withPlus`,** which `hidden-1` left without a caller. The plan doesn't give it to this close, and removing code needs Caleb's yes, so it stays in `docs/handoff/open-questions.md`. Both are still unused.

## Schema changes

Nothing at the close. `20261227230000_nudge_voices.sql` (Part A1) is on staging and not on live: table `group_nudge_voices`, functions `set_nudge_voice`, `nudge_voice` and the internal `nudge_voice_now` and `voice_nudge`, and the trigger `notifications_voice_nudge`. The app icon has no table: the choice lives on the phone.

## Decisions made along the way

Caleb's own: the five icons (Dec 25, 8:22 PM Central); one group with Rounds+ opens the icons (Dec 25, 11:09 PM, B7); the boards, words and Motion 69 (Dec 27, 4:34 PM). The plan's Decided 22 to 27 stand. The rest are defaults, each waiting on Caleb; the full wording is in each part note.

Part B, as it stands after `hidden-1`: **B3.** The failed-swap toast has Retry. **B4.** Rounds+ is asked about when the picker opens, on a pull down and on each open. **B5.** Only the server's "no" puts Standard back, never being offline. **B8.** The row needs an iPhone and a build that carries the icons. **B9, B10, B12.** Pictures, sizes and goldens. **B13.** A swap the phone made but answered with an error counts as made. B1, B2, B6 and B11 were about the locked look and went with it.

Part A1: **A1-1.** Without Rounds+ every pick is refused, Standard too. **A1-2.** The order of refusals. **A1-3.** The same voice again changes nothing. **A1-4.** The pick stays when the group changes owner. **A1-5.** A Standard nudge carries no voice. **A1-6.** Apple's days of grace count, a refund ends it at once. **A1-7.** A phone on 1.5 gets the voiced push.

Part A2: **A2-1.** The toast has Retry. **A2-2.** The page closes by itself when Rounds+ ends or the group has a new owner. **A2-3.** The last tap wins. **A2-4.** The row waits for the voice, and comes without a name if it can't be read. **A2-5.** A nudge about money owed has no event name in the bell. **A2-6.** The host's name is bold once. **A2-7.** A nudge missing something its sentence needs reads as Standard. **A2-8.** Both pickers use one check mark.

The close:

- **Z1.** Another pick sends away whatever toast is up, as the theme picker does since its own close.
- **Z2.** Retry holds what it needs and asks nothing of the page.
- **Z3.** The check on opening always asks the server, whatever is on screen.
- **Z4.** Group settings' pull down covers the voice, as it does the album.
- **Z5.** The local-stack test turns on the test switch with `supabase db query`, in the local database only. Everything it checks goes through the app's own code, signed in as the test people.

## Names added or changed

In `docs/names.json`, from Part A1: `group_nudge_voices`, `set_nudge_voice`, `nudge_voice`, `nudge_voice_now`, `voice_nudge`. No name retired. The icons are `AppIconCoral`, `AppIconMono`, `AppIconParty`, `AppIconDaylight` and `AppIconMidnight` to the phone: the names of the files in `ios/Runner/`.

## Known bugs and rough edges

- **Retry can still be tapped after Rounds+ has ended.** For a voice it fails again, politely. For an icon it puts the icon on until Rounds is next opened, when Standard comes back.
- **A pick refused because Rounds+ ended or the group has a new owner** says "Couldn’t change the voice. Try again." as the page closes, though trying again can't work. A better line needs words.
- **Someone left in no group at all** is sent to the setup screens, where nothing checks the icon. Standard comes back once they are in a group again (by reading).
- **For a moment, or offline, a row can still show after Rounds+ ended while the app was closed:** both go by what the phone remembers until the server answers (H2). The server refuses the pick either way.
- **Phones on 1.6** get the voiced push while their bell reads Standard (Decided 27).
- **Notifications may wear the old icon for a while.** That is the iPhone's, since iOS 18.1.
- **Xcode warns "No applicable app icon found"** for the five icons. They work anyway. Nothing older than iOS 26 was tried.
- **`group_has_plus` tells anyone signed in whether a group has Rounds+,** if they have its id. It has since `plus-1` A, on purpose; every access audit since has named it.

## Done-when checks

"Passed" means in the tests. No line has been walked on a phone in full.

1. **Each matches its board.** Passed: goldens for all eight, light and dark, set beside their boards again at the close; the size tests on the smallest and largest phones at the largest text. The one difference is Retry on the failed toast (A2-1). **Not run:** phone steps 2, 3 and 5.
2. **A free group doesn't see them.** Passed: `nudge_voice_row_test.dart`, `app_icon_screen_test.dart`, `free_group_sees_nothing_test.dart`, and the server's refusal in `nudge_voice_test.sql` and the local-stack test. **Not run:** phone step 1.
3. **A lapse returns nudges to today's voice.** Passed: `nudge_voice_test.sql`, `nudge_voice_screen_test.dart` and the local-stack test. **Not run:** phone steps 4.1 to 4.3.
4. **A lapse returns the icon to the standard one.** Passed: `app_icon_return_test.dart`, now with the picker left open too (Z3). **Not run:** phone step 4.4.

## Checks at the close

On `dev` at `4cfb5ac`, with every part in, Dec 28, 2026:

- The database tests on a real local Supabase stack: 119 files, 6,258 checks, all passed. `supabase db lint`: warnings on three older functions, no errors.
- The whole `flutter test`: GitHub's run on that commit, all eight parts green, with the Android build, the Edge Function tests (`send-push`'s words in each voice among them) and "Migrations and access tests".
- **The voices against a real server** (Z5), through the app's own repositories, signed in: refused without Rounds+, to a member and to someone outside; each voice picked and read back by another member; a nudge in Playful in the other person's bell, still Playful after another pick and after Rounds+ ended; the next one Standard; the pick back with Rounds+; the icons' question answered yes and no with it.
- **The access audit** (`rls-auditor`): no hole. Only the owner of a group with Rounds+ picks; members read their own group's; a removed member, a former owner, a deleted account's old sign-in and someone signed out get nothing; nobody writes the table or puts a voice on a nudge by hand. Not tested: two people picking and handing over the group at the same instant (by reading, they take turns). Its one gap is `group_has_plus`, above.
- **The review** (`reviewer`) against the plan and boards: every Builds line there, nothing from "Not yet". One must-fix (Z1, with Z2) and two should-fixes: Z3, and A2's phone steps, whose line for the test pass fails in Supabase's SQL editor. All fixed here.

On `plus-2/close`, with the fixes: `check_all.py` and `flutter analyze` clean; the tests of both features, Group settings, Settings, the bell, navigation and the free group's screens pass. The new tests for Z1 to Z4 fail without the fixes. GitHub runs the whole suite on the pull request.

**The tour.** No stop changes (the plan's "Tour:" line). Nothing a stop points at moved, and neither row can be one: a free group has neither.

## Where the next piece picks up

There is no `plus-2` left to build. What follows from it:

1. **Caleb's phone steps** (`plus-2-phone-steps.md`), and the defaults that wait on him (`docs/handoff/open-questions.md`).
2. **`plus-1`'s Join** opens the App icon picker from the thank-you and the pass page, and puts the Rounds+ row above the Nudge voice row's list, so `V2NudgeVoiceRow`'s goldens change with it.
