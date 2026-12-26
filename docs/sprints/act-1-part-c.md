# Act from a notification piece 1 · Part C · Android

Built Dec 26, 2026 on `act-1/android`, from `docs/sprints/act-plan.md` with amendment 1 (approved by Caleb on Dec 25, 2026), piece `act-1`, Part C. Cut from `act-1/groundwork` at `dd04e2bc`. No pull request of its own: the Join (`act-1/answer`) opens the one pull request "Act 1 · Answer from a notification" into `dev`.

The close folds this note into `docs/sprints/act-1.md`.

**Nothing here has run on an Android phone or an emulator, and the Android app was not built.** This machine can't reach Google's servers for the Android build tools. What was checked instead is under "Checks", and what the Join and the Close must prove is under "Done-when checks" and "Phone steps".

## What was built

Builds 1 to 5 on Android, and Motion 65, in Kotlin with no Flutter engine and no new package. Everything is in `android/app/src/main/kotlin/com/calebbyers/rounds/answer/`.

| Build | On Android | Boards | Where |
| --- | --- | --- | --- |
| 1, 2 | A push with answers is drawn by Rounds, with Going, Maybe, Can't or I'm in, Can't on it. App closed, in the background, or just after a restart | `V2ActDroidLock`, `V2ActDroidHidden`, `V2ActDroidPlan`, `V2ActDroidNudge`, `V2ActDroidFree` | `AnswerPushReceiver`, `AnswerArrival`, `AnswerPush`, `AnswerChoice`, `AnswerNotifications` |
| 3 | A press sends the answer without opening Rounds. The same notification says "Saving your answer…", then what was saved, and its buttons go | `V2ActDroidSaving`, `V2ActDroidGoing`, `V2ActDroidWords` | `AnswerPressReceiver`, `AnswerPress`, `AnswerSender`, `AnswerSays` |
| 4 | No signal, signed out, or too slow: the same notification says it didn't go through, and a tap opens the plan or the crew chat | `V2ActDroidFailed`, `V2ActDroidSignedOut` | `AnswerSender`, `AnswerSays` |
| 5 | A cancelled or past plan, a closed headcount, one that became a plan, one out of reach, and one sent to another account each say so | `V2ActDroidCancelled`, `V2ActDroidPast`, `V2ActDroidOldWords`, `V2ActDroidOtherAccount` | `AnswerSender.outcomeOf`, `AnswerSays` |

- **The sign-in** is read and written through `flutter_secure_storage`'s own class (`SecureKeptSignIn`), as `act-0` did. One that has run out is renewed once, and the new one is written back before the answer is sent. If it can't be written back, nothing more is sent. It is written only over the sign-in it renewed, so a press can't undo a sign-out or write over a sign-in the app kept in the meantime (`AnswerSender`).
- **The server's address and key** come from the build's own settings file: `android/app/build.gradle.kts` reads `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` from what Flutter hands Gradle and puts them in `BuildConfig` (Decided 18).
- **A tap** on a notification Rounds drew opens Rounds and hands Dart where to go (`AnswerTap`, `AnswerTapChannel`, `MainActivity`). The Dart half is the Join's.
- **Every word** is from the generated `AnswerWords`. None is written in this part.
- **Tests:** 58, in `android/app/src/test/kotlin/com/calebbyers/rounds/answer/`.

Every file this part touched outside its own new ones:

| File | Why |
| --- | --- |
| `android/app/src/main/kotlin/com/calebbyers/rounds/MainActivity.kt` | Hands a tap to Dart |
| `android/app/src/main/AndroidManifest.xml` | The two receivers |
| `android/app/build.gradle.kts` | The two settings in `BuildConfig`, the build check, the tests' two libraries |
| `android/app/src/debug/AndroidManifest.xml` and `android/app/src/debug/kotlin/…/AnswerPushStandIn.kt` | Not in the plan's list. See C11 |
| `android/app/src/test/` | Not in the plan's list. See C11 |

## What was left out, and why

- **Everything in Dart:** opening the right screen from a tap, the in-app banner's words when Rounds is open, and the sign-out fix (the Join).
- **Clearing delivered notifications at sign-out,** and taking a notification's buttons away once the plan is answered in the app. Both are on the plan's "Not yet" line.
- **A run on a phone or an emulator.** Not possible here.

## Schema changes

None.

## Decisions made along the way

All are defaults, waiting on Caleb.

- **C1: the notifications are on a channel of their own, and it needs a word.** Android lists an app's channels in its notification settings. Today every Rounds push is on Firebase's own channel, "Miscellaneous", which makes a sound and doesn't drop in. The boards draw a new plan dropping in with its buttons (`V2ActDroidPlan`, Motion 65), and an app can't raise a channel it already has, so these get a channel of their own, `answers`, at high importance. Its name in Android's settings is the app's own label, "Rounds", read from the manifest, because the strings file has no word for it. The Join should add one (see "For the other parts").
- **C2: a release or profile build fails without the two settings; a debug build doesn't.** Decided 18 says the build fails if they are missing. CI's Android job builds a debug app with no settings file, and would go red. So a debug build with none still builds, and a press there says it didn't go through.
- **C3: a press can never delete the kept sign-in.** The app opens its storage with the package's defaults, where a value that can't be read is deleted. This part opens the same storage with that one setting off, so a failed read here is "didn't go through" and nothing is lost.
- **C4: a press gives up after 7 seconds** and says it didn't go through. Android gives the code behind a button about ten seconds, and on an older phone starting the app can count against them.
- **C5: when the server turns the kept sign-in down, it says signed out** ("You're signed out of Rounds. Tap to sign in and answer Game night."), unless the app renewed it in the meantime. Any other failure to renew is "didn't go through". The kept sign-in is left as it was either way.
- **C6: a saved answer stays quiet once its notification has been swiped away.** If someone swipes "Saving your answer…" away, a saved answer doesn't bring it back. Anything else, a failure or an old button, is shown again so they know.
- **C7: the lock screen follows the phone's own setting.** People who show notifications there can press without unlocking (`V2ActDroidLock`). People who hide the words see "Contents hidden" and no buttons (`V2ActDroidHidden`). Nothing is marked to show in full over that setting.
- **C8: where a tap goes.** It opens what the push was about, as today. Two differ: a headcount that became a plan opens the plan (sent as a new plan's push would be, `event_new` with the plan's id), and "Couldn't find that event" and "This was for another account" only open Rounds.
- **C9: a push whose `buttons` this build doesn't know is drawn with its words and no buttons,** since nothing else would draw it.
- **C10: Rounds draws a push exactly when `firebase_messaging` doesn't hand it to Dart:** the same rule, copied (`AppInFront`). The push is read from Google's broadcast by a receiver of this part's own, the way `firebase_messaging` does it, so no library was added to the Android build.
- **C11: three files outside the plan's list.** The tests, in `android/app/src/test/`, with two test libraries in `build.gradle.kts`. And a debug-only stand-in for a push arriving (`AnswerPushStandIn`, in the debug manifest), because an emulator can't be sent a real push and staging has no push secrets yet. Nothing of it is in a release build. Nobody else's part touches these folders.

## Names added or changed

No table, server function or app name, so `docs/names.json` doesn't change. New on Android only: the notification channel `answers`, the channel to Dart `com.calebbyers.rounds/answer_taps`, and the classes above.

## For the other parts

Part B's files weren't touched. The rest is for the Join.

### A tap on a notification Rounds drew

It doesn't come through `firebase_messaging`. It comes on the method channel `com.calebbyers.rounds/answer_taps`:

| | |
| --- | --- |
| Dart calls `openedApp` | Once, when it is ready to open screens. Returns the tap that opened the app, or null. A tap that came before the call is held for it |
| Android calls `tap` | Each tap after that, while Rounds is running |

- Both carry one map of strings with the keys `PushTarget.fromData` reads: `kind`, `event_id`, `group_id`, `notification_id`, as the push had them. So `PushTarget.fromData(map)` gives the place, and it joins `openedApp()` and `taps` in `FirebasePushMessages`.
- A tap with nowhere to go (C8) sends nothing: Rounds just opens.
- Until the Dart half exists a tap opens Rounds where it was.

### The in-app banner

With Rounds open in front, this part draws nothing and `firebase_messaging` hands the push to `onMessage`, as Part A's note says. The banner's words are in the data, as `title` and `body`. `pushArrivalOf` reads them from the push's notification part today, which a push with buttons doesn't have on Android. So until the Join reads them from the data, a push with buttons that arrives while Rounds is open in front shows nothing at all.

### The sign-out fix, on Android

What a press does to the kept sign-in, for Decided 14:

- It reads the sign-in under the app's own key (`sb-<first part of the host>-auth-token`). If it has under 30 seconds left, it posts the kept refresh token to `/auth/v1/token?grant_type=refresh_token` and writes the reply back under the same key before sending the answer. `expires_at` is added when the server leaves it out.
- The press runs in the app's own process. If Rounds is in memory, Dart's sign-in is now one renewal behind what is kept, and a second press puts it two behind: the bug Decided 14 describes. Nothing here tells Dart.
- A press never deletes the kept sign-in, and never writes one that isn't whole.
- Just before it writes, it reads again. If the sign-in is gone (the person signed out while it renewed) it writes nothing and says signed out. If it is a different one, it uses that one when it is still good, and otherwise says it didn't go through. The read and the write are two steps, so a sign-out in the instant between them could still be undone.
- The storage package saves to the phone's disk a moment after the write returns. If Android stopped the app in that moment, the old sign-in would be the one kept. Supabase takes the one before the latest once more, so the next open still signs in.
- Two presses at once renew one at a time. The second uses what the first kept.

### The manifest and PR 171

PR 171 (photos) adds a permission near the top of `AndroidManifest.xml`. This part adds two receivers at the end of `<application>`. They don't overlap, and a trial merge of `photos-1/photos` at `fdc5a1f` is clean, and so is one of `dev` at `b3bacaa`. Keep both.

### A word to add

The channel's name (C1). When the strings file has it, one line changes: `AnswerNotifications.channel()` reads it from `AnswerWords` in place of the app's label. Android renames the channel in place the next time a notification is drawn.

### Running the tests, and CI

`cd android && ./gradlew :app:testDebugUnitTest` (Flutter writes `gradlew` on the first build). CI doesn't run it, so today these tests run nowhere but on this part's machine, and not by Gradle. One line after `flutter build apk --debug` in the "Android build" job would run them, and the workflow isn't this part's file. The Join should add it, and look at the first run: it is the first time Gradle compiles them.

### Trying it on an emulator

Build with the settings file (`flutter run --dart-define-from-file=.env.android.json`), sign in, close Rounds, then send the stand-in. The command, with what each value is, is in `AnswerPushStandIn.kt`. The `user_id` is the signed-in person's and the `event_id` a plan they can answer.

## Known bugs and rough edges

- **If Android stops the app in the middle of a press,** the notification stays on "Saving your answer…". Tapping it still opens the plan. Not seen, only reasoned.
- **If the answer lands after the 7 seconds,** the notification has already said it didn't go through. Opening Rounds shows the saved answer. The same as Decided 20 on iPhone.
- **A push delivered twice** is drawn once only while the app's process lives. After that a second delivery would put the buttons back.
- **A notification keeps its buttons** after the plan is answered in the app. Pressing one changes the answer, as a button in the app would. Clearing them is "Not yet".
- **Saving, for a "who's free",** shows the question as its title with no quotes. The boards draw Saving for a plan only.
- **Before Android 8** there are no channels, so the notification itself asks to drop in.

## Done-when checks

| Line | Result | How |
| --- | --- | --- |
| 1. Each button works with the app closed and the phone locked, on a real Android phone | Not run | The Close. `act-0` showed the way of building it works on an emulator |
| 3, 5. A wrong tap can be changed; an old button says so and changes nothing | Passed for what the phone says; not run on a phone | `AnswerSenderTest`, `AnswerSaysTest`: each of the server's outcomes gives its board's words |
| 7. Two answers more than an hour apart with Rounds closed, then open Rounds: still signed in | Not run | Needs an emulator: the Join. The rule behind it is tested: a run-out sign-in is renewed once and kept before the answer goes (`AnswerSenderTest`) |
| 9. The words can't drift | Passed | Every word is read from the generated `AnswerWords`; `test/native/generate_native_test.dart` passes |
| 10. Android's matches its boards' words and order | Words and order passed; the look not run | `AnswerPushTest` (the buttons and their order), `AnswerSaysTest` (every `V2ActDroid` board's words). How Android draws it is for the Join's emulator pictures |

## Phone steps

For the Join on an emulator (with the stand-in), and the Close on a real phone (with real pushes, built as 2.0.0 against staging).

1. Sign in. Close Rounds: swipe it away. Have a second account make a plan for the group.
2. The notification drops in with Going, Maybe and Can't. Lock the phone and see it on the lock screen with its buttons.
3. Press Going without unlocking. It says "Saving your answer…", then "You're going to …" with the time and "Tap to change it.", and the buttons are gone. No second sound. Rounds didn't open.
4. On the second account, the answer shows as Going.
5. Tap the notification. Rounds opens on the plan.
6. Repeat with Maybe and Can't, a nudge to answer, and a "who's free" in the crew chat (I'm in, Can't). "You're in" opens the crew chat.
7. Restart the phone, unlock it once, don't open Rounds, and send another plan. It arrives with buttons and a press saves.
8. Turn on airplane mode and press. Within about 7 seconds it says "That didn't go through". Tap it: the plan opens.
9. Cancel a plan from the second account, then press a button on its old notification: "… was cancelled", "Your answer wasn't saved." The same for a past plan, a closed headcount and one that became a plan (its tap opens the plan).
10. Sign out, then press a button on a notification still in the shade: "You're signed out of Rounds. Tap to sign in and answer …". Sign in as someone else and press another old one: "This was for another account".
11. In the phone's settings, hide notification content on the lock screen. A new one shows "Contents hidden" and no buttons there.
12. With Rounds open in front, a new plan shows the app's own banner and no notification.
13. Line 7: answer from a notification more than an hour after Rounds was last open, again more than an hour later, then open Rounds. Still signed in, both answers there. Then the same with Rounds left in the background (line 6, after the Join's fix).
14. In the phone's settings, look at Rounds' notifications: the channel these are on is named "Rounds" until the word is added (C1).

## Checks

- **The Kotlin compiles,** with warnings as errors, using the project's Kotlin (2.4.20), against Android 16's real classes, Flutter's real Android library for this Flutter (3.50.4) and `flutter_secure_storage` 11.2.0's real classes. `R` and `BuildConfig`, which the Android build makes, were stand-ins.
- **58 tests pass,** run with JUnit and `org.json` and no Android, as Gradle's unit tests run them, but not by Gradle. They cover reading a push, every board's words, each step of sending (the real HTTP against a server on this machine, the storage as a fake), and the key the sign-in is kept under. Breaking the write-back, breaking "renew once", and writing without reading again each made tests fail.
- **Not covered by a test,** because each needs Android itself: drawing only when Rounds isn't in front and only once (`AnswerArrival`), the receiver's give-up and its swiped-away rule, reading a press and a tap back from their intents, and the channel to Dart holding a tap until Dart asks. They were read through by a second pair of eyes and are in the phone steps.
- **A fresh-eyes review** of the Android code found nothing that had to change and three things worth changing, all changed: the read before the write-back, the give-up time (8 seconds to 7), and the test server (rewritten on a plain socket so it needs nothing an Android build lacks).
- **The new Gradle lines** were tried in a scratch project on Gradle 9.5.0, the project's version, with the configuration cache on: the settings are read from Flutter's `dart-defines`, quoted safely, and a release or profile build without them fails with a message that names what is missing. The Android plugin itself couldn't be loaded here.
- **Not done:** `flutter build apk`, an emulator, a phone. Google's Maven and Android downloads are not reachable from this machine. CI's "Android build" job builds the debug app on the Join's pull request.
- `python3 scripts/check_all.py`: clean.
- `flutter analyze`: no issues. No Dart file changed, so the full `flutter test` was not run again (it passed on `dd04e2bc`, Part G); `test/native` and `test/l10n/answer_note_strings_test.dart` pass.
- Database tests: not run, no migration.
