# Act from a notification · `act-0` · The phone test

Run Dec 25, 2026 on the throwaway branch `act-0/phone-test`, cut from `dev` at `fdd4fd26`, from the approved `docs/sprints/act-plan.md` (approved by Caleb on Dec 25, 2026). Nothing here ships and the branch is never merged.

## The answer

**Yes: a button on a notification can save an answer while Rounds stays closed, on both phones.** On each it takes a small native part; no ready-made add-on was needed.

| | App closed | Phone locked | After a restart | Tested on |
| --- | --- | --- | --- | --- |
| iPhone | Yes | Yes from the lock screen, once Face ID has seen the person (see below) | Yes, once the phone has been unlocked once, with Rounds never opened | Caleb's iPhone 17 Pro Max (iOS 27.2.1), and the simulator |
| Android | Yes | Yes, behind a PIN, with no unlock asked | Yes, once the phone has been unlocked once | An emulator (Android 16), not a real phone |

"Closed" means swiped away in the app switcher, with no Rounds process running. In every run the answer was the same write the app makes, one row in `rsvps`, on staging, and took under a second.

## What the test was

One test notification with one button (Going or Maybe, whichever changes the answer). Pressing it saves the signed-in person's answer to their next plan on staging, then a second notification says "Saved" or "That didn't go through".

- **iPhone:** the notification is one the app schedules itself, because staging has no push secrets. A button on a notification the app scheduled and a button on a push reach the same code, and on the simulator a simulated push (`xcrun simctl push`, with `aps.category`) was pressed too and saved the answer the same way.
- **Android:** `adb` stands in for the push arriving: it wakes the app's receiver with no screen, and the receiver puts up the notification.

## On Caleb's iPhone

A profile build of the branch, pointed at staging, signed in as Caleb, on Dec 25, 2026 between 8:49 and 9:03 PM Central. Five presses, all saved:

| Time | Rounds was | Phone was | Saved in |
| --- | --- | --- | --- |
| 8:49 PM | In the background, not closed | Unlocked | 0.2 s |
| 8:53 PM | Closed (swiped away) | Unlocked | 0.2 s |
| 8:54 PM | In the background | On the lock screen, Face ID passed | 0.3 s |
| 8:56 PM | In the background | On the lock screen, Face ID passed | 0.2 s |
| 9:03 PM | Closed since a restart, never opened | Unlocked once after the restart | 0.8 s |

- **Closed:** at 8:53 PM and 9:03 PM the phone started Rounds for the press. The process was under 0.1 seconds old, in the background, and its scene was never attached. Rounds did not come to the front.
- **Locked:** Caleb's phone has Show Previews set to "When Unlocked", the iPhone's own default. With that setting iOS hides the notification's words and its button until Face ID has seen the person, for every app. So the press on the lock screen happens after a glance, without leaving the lock screen, and that is what was tested, twice. A press with the padlock still closed (previews set to "Always") was not possible on this phone and was not tried on a real phone.
- **After a restart:** the test notification scheduled before the restart arrived after it, and its button saved the answer with Rounds never opened since the restart.
- **Before the first unlock after a restart:** not tried on the phone.

## Which way of building it worked

### iPhone: a notification action, handled in Swift

1. The app registers a notification category whose action has **no `foreground` option** (so Rounds is not brought to the front) and **no `authenticationRequired` option** (so it works on the lock screen).
2. The push names that category in `aps.category`. The phone draws the button itself; nothing in Rounds draws it.
3. A `UNUserNotificationCenterDelegate` set **first thing in `didFinishLaunching`** gets the tap. With the app closed, the phone starts Rounds in the background for it: the process was 0.6 seconds old when the tap arrived, its state was `background`, and its scene was never attached or active.
4. The Swift handler reads the session from the Keychain, sends the answer with `URLSession`, and posts the confirmation. It does not wait for Flutter.

What that run also showed, which `act-1` needs to know:

- **`firebase_messaging` takes over as the notification delegate** and passes the tap on to ours, as long as ours is set before the plugins start. The test's delegate was reached through it every time.
- **Dart starts too.** On a background start for a button, `main()` runs (the test's Dart call arrived with the app in the background, on the simulator and on the phone). So the app's whole start, session refresh and push setup included, runs unseen behind every button press. Nothing in it may assume someone is looking, and `firebase_messaging` fires `onMessageOpenedApp` for a button press on a real push, so the Dart side must ignore an opened-app event that carries an action.
- **The session is readable while the phone is locked** because Sprint 14.5 keeps it in the Keychain as `first_unlock`. Swift reads the same item `flutter_secure_storage` writes: generic password, service `flutter_secure_storage_service`, account `sb-<project>-auth-token`.
- **Before the first unlock after a restart, the Keychain is closed**, so a button pressed then can't use the session. This was not tried on the phone; with previews hidden until Face ID, the button can't be reached then anyway.
- **A stale sign-in works** (simulator). An hour after the last open, with the app closed, the button refreshed the session in Swift, wrote it back to the same Keychain item and saved the answer (1 second in all). Dart's own start ran beside it and both came through: opening Rounds afterwards, it was still signed in and showed the new answer. `act-1` still has to decide whether two refreshes side by side are acceptable (see below).

### Android: a notification the app draws, with a broadcast receiver behind the button

1. The button's `PendingIntent` goes to a **`BroadcastReceiver`, not to the activity**, so nothing comes to the front. The receiver is not exported.
2. The receiver uses `goAsync()`, reads the session, sends the answer and updates the notification. With the app closed, Android started the process for it (0.7 seconds old, no activity ever created).
3. It worked on the lock screen behind a PIN without asking to unlock.
4. After a restart it worked once the emulator had been unlocked once. Before that first unlock Android does not start the app at all, so no notification can arrive either.

What `act-1` needs to know:

- **Rounds has to draw these notifications itself on Android**, as the deep dive guessed. Today the pushes are ones Firebase draws while the app is closed, and those can't carry buttons. The server has to send Android a data push and the app has to build the notification.
- The session is read through the plugin's own class (`FlutterSecureStorage` with the default options, and the key passed through `addPrefixToKey`), so nothing about how it is encrypted is copied.
- **A stale sign-in works.** An hour after signing in, with the app closed the whole time, the button refreshed the session natively, wrote it back through the plugin and saved the answer (0.8 seconds in all). Opening Rounds afterwards, it was still signed in and showed the new answer.
- Not tried: a force-stopped app (Settings, Force stop). Android delivers nothing to it until it is opened again, pushes included, so there is nothing to press.

### What was not used

- **`fcm_actions`**, the ready-made add-on from the deep dive: not tried, because the native part turned out to be small and the add-on brings the app to the front.
- **A Dart handler** (answering from Dart in the background start): not tried. It would work on iPhone in principle, since Dart does start, but it would wait for the whole app to start before answering.

## For `act-1`'s plan

1. **How the phone proves who is answering.** The test used the person's own session, read natively. That works, but a stale session has to be refreshed natively and written back, next to the app's own refresh. The other way is for the server to put a short-lived, single-use answer token in each push, good only for that plan and person, which the button sends to the answer function. Then the native part never touches the session, and a button can work before the first unlock. This is a call for `act-1` Part A.
2. **The files the iPhone part owns:** `ios/Runner/AppDelegate.swift` (or a new Swift file added to the Xcode project) for the categories and the handler; nothing under `lib/` except ignoring a button press in the opened-app handling in `lib/core/pushes/`.
3. **The files the Android part owns:** a receiver and a notification builder under `android/app/src/main/kotlin/`, the manifest entry, and the Dart or native handling of a data push.
4. **The lock screen.** On most iPhones the button shows only after Face ID has seen the person (Show Previews, "When Unlocked"). The boards and the words for `act-1` should not promise a press on a locked phone.
5. **The server** sets `aps.category` for iPhone and sends a data push to Android, only to phones on 2.0 or later.

## How to run it again

The code is on `act-0/phone-test`: `ios/Runner/AppDelegate.swift` (`Act0`), `android/app/src/main/kotlin/com/calebbyers/rounds/Act0.kt`, and one call in `lib/main.dart`. Each run writes a line to a log in the app's own files (`Library/Application Support/act0/log.jsonl` on iPhone, `files/act0-log.jsonl` on Android) with the app's state, whether the phone was locked, and how long the save took.
