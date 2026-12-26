# Act from a notification · the plan

**Approved by Caleb on Dec 25, 2026** ("approved of all plans", project chat, 2:48 PM Central), with the Decided lists as written. Part of `2.0-plan.md`. Written by the coordinator on Dec 25, 2026, from the Notion "Act from a notification deep dive" (https://app.notion.com/p/441f662d69e3812eb60ccaba2191f517) and Caleb's Dec 25 call that it is in 2.0, free for everyone, as the launch headline.

**Amendment 1, approved by Caleb on Dec 25, 2026** (11:08 PM Central, card: "Approve, Rounds draws the top line"). Written the same night, after the iPhone test `act-0b`.

**Depends on:** nothing in Rounds+. It doesn't wait for the pass.

## What amendment 1 changes

1. **The row of answers on iPhone is settled.** `act-0b` passed on Caleb's iPhone, so the fallback to the iPhone's own list is dropped (Decided 13).
2. **A sign-out bug to fix before this ships.** With Rounds in the background, answering from notifications can sign the person out. The Join fixes it, and it has its own check that takes over an hour (Decided 14, Done when 6).
3. **The new notification piece has to be registered and signed.** Part B owns it, on Caleb's Mac (Decided 15, "What needs Caleb's hands").
4. **Where the native parts get Rounds' words and colours:** files generated from the app's own strings and tokens (Decided 16). This adds a small groundwork part, G, before B and C.
5. **The top line of the opened notification** on iPhone: Rounds draws it (Decided 21).
6. **More detail, same scope.** Builds 3 and 4 say what happens on each phone, as the boards draw it. Parts G, B, C, the Join and the Close are written out with the files each owns, and what is still unproven on a real phone is listed.

Part A is merged (PR 170) and doesn't change. `act-2` doesn't change.

## Piece `act-0` · The phone test (done)

**Goal:** prove on Caleb's real iPhone, and on an Android phone, that a button on a notification can send an answer while Rounds stays closed. Before this, every notification only opened the app.

**Result:** passed on Caleb's iPhone, and on an Android emulator but not a real Android phone (`/mnt/project-files/act-0.md`). The row of answers, tested on its own as `act-0b`, passed on Caleb's iPhone too (`/mnt/project-files/act-0b.md`). Both branches are throwaway and never merged.

## Piece `act-1` · Answer a plan and Who's free

**Goal:** answer a plan or a Who's free from the notification, without opening Rounds.

**Needs first:** nothing more. Amendment 1 and the boards were both approved by Caleb on Dec 25, 2026, so Part G can start.

**Boards:** on the canvas "Rounds · You and notifications", Planned page (https://claude.ai/artifact/KgyZBJ18b7ExWoY4L24kwZ#page-planned), each with its dark twin. **Approved by Caleb on Dec 25, 2026** ("approved boards", 11:08 PM Central). The source and every word: `/mnt/project-files/design/notification-buttons/` (`parts.py`: `ASK`, `SAY`, `IN`).

- iPhone, before an answer: `V2ActLocked`, `V2ActSeen`, `V2ActPlanHold`, `V2ActNudgeHold`, `V2ActFreeHold`, `V2ActBanner`, `V2ActBannerHold`.
- iPhone, after: `V2ActSaving`, `V2ActGoing`, `V2ActWords`, `V2ActWordsFree`, `V2ActFailed`, `V2ActSignedOut`, `V2ActCancelled`, `V2ActPast`, `V2ActOldWords`, `V2ActFailedLater`.
- Android, before: `V2ActDroidLock`, `V2ActDroidHidden`, `V2ActDroidPlan`, `V2ActDroidNudge`, `V2ActDroidFree`.
- Android, after: `V2ActDroidSaving`, `V2ActDroidGoing`, `V2ActDroidWords`, `V2ActDroidFailed`, `V2ActDroidSignedOut`, `V2ActDroidCancelled`, `V2ActDroidPast`, `V2ActDroidOldWords`.

**Builds**

1. **New plan, and a nudge to answer:** Going, Maybe, Can't.
2. **Who's free:** I'm in, Can't.
3. The answer is saved without the app opening, and the notification says so ("You're going to Game night"). On iPhone the opened notification changes in place and the row stays, so an answer can be changed. On Android the same notification changes and its buttons go.
4. **If it fails** (no signal, signed out), it says the answer didn't go through. On iPhone it says so in place, or in a new notification if the opened one was closed first. On Android the same notification says it and opens the plan when tapped.
5. **Old buttons are harmless:** an answer to a cancelled or past plan says so and changes nothing.
6. The server sends buttons only to phones on 2.0 or later. Older versions keep plain notifications. (Built, Part A.)
7. **Nobody is signed out by answering** (amendment 1): Rounds picks up a sign-in that a notification renewed, before it renews its own.

**Tables:** none beyond Part A's.

**Motions:** 64 (iPhone) and 65 (Android).

**Tour:** no change.

**Not yet:** reply and heart (`act-2`), widgets, every other button in Decided 1, and clearing delivered notifications at sign-out.

**Done when**

1. Each button works with the app closed and the phone locked, on a real iPhone and a real Android phone. (Decided 10 says what "locked" means on iPhone.)
2. The answer shows for everyone else as if made in the app.
3. A wrong tap can be changed in the app as today.
4. A phone on 1.6 gets the plain notification.
5. An answer to a cancelled or past plan, a closed headcount, or one sent to another account says so and changes nothing.
6. **Still signed in after hours away (amendment 1).** Open Rounds, leave it in the background, and don't swipe it away. Answer from a notification more than an hour later, answer from another more than an hour after that, then open Rounds. It is still signed in and shows both answers. The Join passes this on the simulator and the emulator before its pull request opens, and the Close passes it on the real phones. A run that forces the two renewals, as `act-0b` did, and comes back after an hour counts as an extra check, not as this one.
7. **The same with Rounds closed (amendment 1):** two answers more than an hour apart, then open Rounds: still signed in.
8. **The release build carries the new piece (amendment 1):** `flutter build ipa --release` on Caleb's Mac makes an archive with `NotificationContent` inside it, signed for the App Store, with the app's own version and build number.
9. **The words and colours can't drift (amendment 1):** a test fails if the generated Swift or Kotlin files don't match the strings file and the tokens.
10. The opened notification matches its boards, light and dark, at the largest text size and with VoiceOver; Android's matches its boards' words and order.

## Piece `act-2` · Reply and heart from a chat notification

**Builds:** on a chat message or a mention, Reply (type in the notification, it posts to that chat) and a heart (reacts to that message). The same failure and old-button rules. A reply to a chat that has cleared says so.

**Done when:** a typed reply and a heart land in the right chat on both phones with the app closed, and show as yours.

## Decided

1. The buttons in 2.0 are the ones above. Still going, Running late, I'll bring it, the birthday notes, and widgets come after 2.0.
2. Money never moves and nothing is marked paid from a button.
3. Free for everyone, in every group.
4. Buttons can't be turned off separately in 2.0; turning a notification kind off works as today.
5. A tap answers at once, with no "are you sure".
6. `act-2` is the part that leaves 2.0 if it runs long.
7. `act-0` passed on Caleb's iPhone on Dec 25, 2026 (app closed, lock screen after Face ID, after a restart); Caleb: "approvedf act 0 so we can move onto act 1" (9:11 PM Central). Note: `docs/sprints/act-0.md` on `act-0/phone-test` and `/mnt/project-files/act-0.md`.
8. Built with a small native part on each phone and no new package. iPhone: the notification content extension of 12 (this replaces the category handled in Swift inside the app). Android: Rounds draws these notifications itself from a data push, with a receiver that isn't exported.
9. The button answers with the person's own sign-in, read by the native part (tested in `act-0`, including a stale sign-in), not a token sent in the push, so a push never carries anything that can answer for someone (my default).
10. With previews hidden until unlocked, the iPhone default, the buttons show only after Face ID. Boards and words don't promise a press on a locked phone, and "the phone locked" in Done when means the lock screen after the phone knows it's you.
11. Still to prove at the close: a real push (staging has no push secrets) and a real Android phone. The full list is under "Not proven on a real phone yet".
12. **On iPhone the buttons go across in a row (Caleb, Dec 25, 9:29 PM: "yes i like that soo much more").** Rounds draws the opened notification itself, which needs a notification content extension with its own signing and its own way to read the sign-in. The result shows in place, the row stays so an answer can be changed, and if it is closed before saving a new notification says it didn't go through. You still touch and hold first. Android and the server keep the same outcomes.
13. **`act-0b` passed on Caleb's iPhone on Dec 25, 2026:** answers saved from inside the opened notification with Rounds closed, on the lock screen after Face ID, and after a restart, and the sign-in was shared without signing him out. The iPhone's own button list isn't needed and isn't built.

**Added by amendment 1, approved with it.**

14. **The sign-out fix belongs to the Join, and nothing ships without it.** The rule: Rounds never renews with an older sign-in than the one the phone keeps. If the kept one is newer and belongs to the same person, Rounds uses that. It covers both phones: Android's button renews the same kept sign-in while Rounds may be in memory, so the same bug is expected there, though it was only seen on the iPhone simulator.
15. **The new piece is a target named `NotificationContent`, `com.calebbyers.rounds.NotificationContent`,** with one entitlement, on the extension only: the app's own Keychain group. The app's entitlements don't change and nothing is switched on in the Apple account. Caleb said yes to registering the identifier on Dec 25; it isn't registered yet. It is signed the way the app is, automatically by Xcode on the Mac. The GitHub "Release" workflow only checks and tags, and never builds or signs the iPhone app, so it doesn't change.
16. **Words and colours come from generated files.** One script reads `lib/l10n/app_en.arb` and `design/tokens.json` and writes a Swift file for the iPhone piece (words, light and dark colours, spaces, corners, sizes) and a Kotlin file for Android (words). They are committed, never edited by hand, and a test fails when they are out of date. So every word still has one home, and "no hardcoded values" holds.
17. The opened notification always wears the standard Rounds colours and follows the phone's light or dark. It can't see a group's theme or the Appearance choice in Rounds.
18. The server's address and publishable key reach the native parts from the same build settings file the app uses, read while building, so there is nothing new to fill in. The build fails if they are missing.
19. An answer to a notification that was sent to another account on this phone says "This was for another account" and "Your answer wasn't saved." The boards don't draw this one, so the words are new.
20. If an answer reaches the server but the phone stops the extension before it hears back, the person is told it didn't go through. Pressing again is harmless.
21. **Rounds draws the top line of the opened iPhone notification (Caleb, Dec 25, 11:08 PM):** the Rounds icon, "Rounds", and how long ago the notification came, not always "now". The icon is always the standard one, even for someone who picked another Rounds+ icon.

## What needs Caleb's hands

| When | What |
| --- | --- |
| Part B | The Mac awake and connected, with Xcode signed in to his Apple account. Xcode should register the identifier the first time it signs for the App Store; his yes already covers that. If it doesn't, the thread gives him the steps for Apple's developer site. If Apple asks for a sign-in, a code or an agreement, only he can answer it |
| Before the Close | Put the push secrets on staging, by the steps in `supabase/functions/send-push/README.md`: `SEND_PUSH_SECRET`, `FIREBASE_SERVICE_ACCOUNT`, and the two Vault secrets. Without them no real push can be tried before release |
| The Close | His iPhone, a real Android phone, and a second account to make plans from. The longest check leaves the phone alone for over two hours |

## Not proven on a real phone yet

The Close checks each of these, and none may be reported as working before then:

- **A real push** from Apple or Google with buttons on it. Every test so far used notifications the phone made itself, or simulated pushes.
- **`answer_from_push`** called from a phone. The tests wrote the answer another way.
- **The Who's free buttons.** Only Going, Maybe and Can't were pressed.
- **A sign-in that went stale by itself** on the iPhone. Every renewal there was forced. It worked on the simulator and the emulator in `act-0`.
- **The sign-out fix.** Not built.
- **Android on a real phone**, all of it.
- On the simulator only: showing the answer already given, leaving the list once answered, and a button that opens Rounds.
- Not tried anywhere: the board look, VoiceOver, dark, the largest text size.

## Parts

| Part | What it builds | Branch | Starts after | Done when lines |
| --- | --- | --- | --- | --- |
| `act-0` | The phone test and its note | `act-0/phone-test` | done | |
| `act-0b` | The across test on Caleb's iPhone and its note | `act-0b/across-test` | done | |
| `act-1` A | The server: buttons on the push, the answer function, version check | `act-1/server` | done, PR 170 merged | 2 to 5, server side |
| `act-1` G | Groundwork: the words, the script, its generated files. No pull request of its own | `act-1/groundwork` | nothing, amendment 1 and the boards are approved | 9 |
| `act-1` B | iPhone: the opened notification with its row, answering with the app closed | `act-1/iphone` | G pushed | 7, 8, 10 on iPhone |
| `act-1` C | Android: drawing the notification, answering with the app closed | `act-1/android` | G pushed | 7, 10 on Android |
| `act-1` Join | Merges G, B and C, the sign-out fix, the Dart side. One pull request "Act 1 · Answer from a notification" | `act-1/answer` | B and C pushed | 3, 5, 6 on the simulator and emulator |
| `act-1` Close | Full checks and the real phones | `act-1/close` | the Join merged, push secrets on staging | all, on `dev` |
| `act-2` | Reply and heart, one part, one pull request, closed by the same thread | `act-2/chat` | `act-1` in `dev` | |

B and C run side by side from G's commit. Neither opens a pull request; the Join does. Each thread checks its files against `dev` first and says if they differ. Each writes its part note, `docs/sprints/act-1-part-<letter>.md`.

### Part G · Groundwork

- **Builds:** the ground for Builds 1 to 5. Small: no screen and nothing that runs on a phone yet.
- **Owns:** `docs/sprints/act-plan.md` (this plan, committed unchanged once approved); the new words in `lib/l10n/app_en.arb`, in one block under the prefix `answerNote`, and `lib/l10n/generated/`; a new script `tool/generate_native.dart` with its test; the generated files `ios/NotificationContent/Generated/` and `android/app/src/main/kotlin/com/calebbyers/rounds/generated/`.
- **Leaves alone:** `tool/theme_generator.dart` and its folder, which `themes-1` is changing.
- **Gives the other parts:** the generated names for every word, colour, space, corner and size the boards use.
- **Notes:** the words are the approved boards', from `parts.py`, plus Decided 19. iPhone and Android differ in places ("Press another to change it" and "Tap to change it"), so those are separate keys. Don't start a key with `push`: those are copied to the server.

### Part B · iPhone

- **Builds:** Builds 1 to 5 on iPhone, Motion 64, and the registering and signing of the new piece.
- **Boards:** every `V2Act` board that isn't `V2ActDroid`.
- **Owns:** `ios/NotificationContent/` (new, except `Generated/`), `ios/Runner.xcodeproj/`, `ios/Runner/AppDelegate.swift` (registering the two categories), and the "Build and upload" part of `docs/app-store/app-store-submission.md` (the second identifier).
- **Leaves alone:** `ios/Runner/Runner.entitlements`, everything under `lib/`, and the generated files (ask for a missing word or colour through the Join).
- **Gives the Join:** the category names, and what a tap on "That didn't go through", "Open Rounds" and "See the event" carries, with the keys `PushTarget` reads.
- **Notes:**
  - Build it as `act-0b.md`, "How to build it", says: `UserNotificationsUI` linked by hand, the embed step before "Thin Binary", categories registered with no actions, the version from `Flutter/Generated.xcconfig`, time to finish asked for around each press.
  - Call `answer_from_push` as `docs/sprints/act-1-part-a.md` describes. On a 401, renew once and send again. An outcome it doesn't know is "didn't go through".
  - **The sign-in:** write a renewed one back at once, before sending the answer, by updating the Keychain item in place. If it can't be written back, stop and say so. Never renew just to show the answer already given.
  - "That didn't go through" is scheduled at the press and taken back when the answer saves, or when the failure already shows in place.
  - **Signing:** a development build isn't proof, because the team's wildcard profile covers it. Make the App Store archive (Done when 8) and don't upload it. CI doesn't build the iPhone app, so this only shows on the Mac.
  - Runs on Caleb's Mac, on the simulator first.

### Part C · Android

- **Builds:** Builds 1 to 5 on Android, and Motion 65.
- **Boards:** every `V2ActDroid` board.
- **Owns:** `android/app/src/main/kotlin/com/calebbyers/rounds/` (new files, except `generated/`, and `MainActivity.kt`), `android/app/src/main/AndroidManifest.xml`, `android/app/build.gradle.kts` (the server's address and key at build time).
- **Leaves alone:** everything under `lib/`, and the generated files.
- **Gives the Join:** how a tap on a notification Rounds drew reaches Dart, with the keys `PushTarget` reads. It doesn't come through `onMessageOpenedApp`.
- **Notes:**
  - The push is data only, so with nothing drawing it the phone shows nothing. Draw it with the app closed, in the background and after a restart. With the app open, the in-app banner shows instead, as today (the Join).
  - Tell notifications apart by `notification_id`, and by `headcount_id` where several share one.
  - Read and write the sign-in through the storage plugin's own class, as `act-0` did, with the same write-back-first rule as Part B.
  - PR 171 (photos) also changes `AndroidManifest.xml`. Start from `dev` with it merged, or keep both sides.

### Join

- **Builds:** Builds 7, the sign-out fix, and everything on the Dart side; then one pull request with G, B and C in it.
- **Owns:** `lib/core/auth/` and `lib/main.dart` (the sign-out fix), `lib/core/pushes/` and `lib/core/navigation/` (taps and the in-app banner), their tests, and any conflict or missing word between G, B and C.
- **The sign-out fix.** Read in the locked versions, `supabase_flutter` 2.18.5 and `gotrue` 2.27.3:
  - Two things renew when Rounds comes back: the automatic refresh, and **any call to the server** made with a sign-in that has run out. Several run on return, such as registering the phone and reloading Home. Holding back the automatic refresh alone doesn't close the bug.
  - Turning `autoRefreshToken` off has a trap: `recoverSession` then signs the person out if the kept sign-in has run out too, which is the usual case after a few hours.
  - Suggested: guard the one place every renewal passes through, the HTTP client given to `Supabase.initialize`. When a renewal is about to go out, read the kept sign-in, and if it is newer and the same person's, renew with that one. The thread may choose another way that keeps the rule in Decided 14.
  - Test it on the local stack too: two renewals outside the app, then a return. First see that check fail without the fix.
- **Pushes:** an Android push with buttons carries its banner words in the data, as `title` and `body`; taps on what Rounds drew open the same places as today's; a button press never opens a screen.
- **Before the pull request:** Done when 6 on the simulator and the emulator, with the times written in the note, and the App Store archive (Done when 8) again with everything in it.
- **Notes:** these boards aren't Flutter screens, so they have no goldens. The pull request shows simulator and emulator pictures beside the boards instead.

### Close

Starts once the Join is merged and staging has its push secrets. One thread:

- the full checks on `dev`, and a `reviewer` pass over the piece against this plan. Part A's access audit stands unless the Join adds a migration;
- the phone steps, on Caleb's iPhone and a real Android phone, against staging, with builds made as version 2.0.0 (`--build-name 2.0.0`) so the server sends buttons. They cover every Done when line and everything in "Not proven on a real phone yet";
- the sprint note from the part notes, `docs/HANDOFF.md`, and the 2.0 launch check: **2.0.0 must not be built without this piece in it.** If it ever is, `push_buttons_min_app_version` is raised first, or Android phones on 2.0 show nothing for new plans and nudges.
