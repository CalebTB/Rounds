# Act from a notification · `act-0b` · Answers in a row on iPhone

Run Dec 25, 2026 on the throwaway branch `act-0b/across-test`, cut from `act-0/phone-test`, for Decided 12 and 13 of `docs/sprints/act-plan.md`. Nothing here ships and the branch is never merged.

## The answer

**Yes. Answer buttons in a row work on Caleb's iPhone,** drawn by Rounds inside the opened notification: with Rounds closed, on the lock screen after Face ID, and after a restart. The result shows in place, and the row stays pressable. The iPhone's own button list isn't needed.

**Sharing the sign-in works on the real phone too,** and nobody was signed out with Rounds closed. **With Rounds left in the background, someone can be signed out** (simulator). `act-1` has to fix that before this ships: see "One risk the real build has to close" below.

## What was tested

Rounds draws the opened notification itself, with a **notification content extension**: a small separate program inside the app that the iPhone runs when a notification is opened. It draws the plan's name, its words and Going, Maybe, Can't in a row. A press is handled in the extension. **Rounds is never started for it.** (With `act-0`'s own-list buttons the phone starts Rounds in the background for every press.)

An answer is the same write the app makes, one row in `rsvps`, on staging. `answer_from_push` is not on staging yet, so it was not called. The notifications were ones the app scheduled itself, because staging has no push secrets. On the simulator, simulated pushes with `aps.category` opened the same extension and behaved the same.

## On Caleb's iPhone

iPhone 17 Pro Max, iOS 27.2.1, a profile build of the branch pointed at staging, signed in as Caleb.

| Check | Rounds was | Phone was | Result |
| --- | --- | --- | --- |
| 1. Answer, then change it in the same row, 9:54 PM | Closed | Unlocked | Saved. Six presses in one opening, 0.1 to 0.3 s each |
| 2. Refresh the sign-in, then answer, 9:56 PM | Closed | Lock screen, after Face ID | Saved. Four presses, each with its own refresh, written back every time, 0.2 to 0.3 s |
| 3. Close it before the answer saves, 9:57 PM | Closed | Unlocked or lock screen, not recorded | Still saved, 6 s after it was closed. No false "didn't go through" |
| 4. Close it, and the save then fails, 10:02 PM | Closed | Same | "That didn't go through" arrived |
| 5. After a restart: refresh, then answer, 10:05 PM | Never opened since the restart | Unlocked once | Saved. 1.0 s the first time, 0.2 s the second, sign-in written back both times |
| 6. Answer again later, 10:58 PM | Closed | Not recorded | Saved in 0.4 s |
| Open Rounds at the end, 10:58 PM | | | Still signed in, with the sign-in the extension wrote after the restart, and the answer Going |

"Closed" is as Caleb did it, by swiping Rounds away. The log shows no Rounds process starting between 9:53 PM and 10:58 PM, so no press started it. In that time the extension refreshed the sign-in six times.

Check 6 was meant to catch a sign-in that had run out by itself. It didn't: the refreshes in check 5 had renewed it, and it still had 7 minutes left. So on the phone every refresh was a forced one. It is the same call and the same write-back, and only the reason for refreshing differs.

## On the simulator

iOS 26.3, debug build, signed in as the test person Alex.

| Check | Result |
| --- | --- |
| Answer with Rounds closed, then change it | Saved in 0.3 s and 0.1 s. No Rounds process was running |
| Two sign-in refreshes in a row by the extension, Rounds closed, then open Rounds | Still signed in, with the sign-in the extension wrote, and the new answer on Home |
| Close it while the answer is on its way (6 seconds) | The answer still saved. No false "didn't go through" |
| Close it, and the save then fails | "That didn't go through" arrived about 12 seconds after the press |
| Show the answer already given when it opens | Picked about 0.2 s after opening |
| Take the notification off the list once it is answered and closed | Gone from the list |
| A button that opens Rounds (the signed-out board) | Opened Rounds |
| Rounds in the background, two refreshes by the extension, then back to Rounds an hour later | **Signed out.** See "One risk the real build has to close" below |

## How to build it (Part B)

1. **A new target, `NotificationContent`,** bundle identifier `com.calebbyers.rounds.NotificationContent`. Its `Info.plist` names the extension point `com.apple.usernotifications.content-extension` and sets:
   - `UNNotificationExtensionCategory`: `answer_plan` and `answer_headcount`, the names Part A sends.
   - `UNNotificationExtensionUserInteractionEnabled`: true. Without it the buttons can't be pressed.
   - `UNNotificationExtensionDefaultContentHidden`: true, so the phone doesn't draw the words a second time.
2. **The app registers both categories with no actions.** With actions, the iPhone adds its own list under the row.
3. **Link `UserNotificationsUI` by hand.** `import` alone did not link it, and the extension crashed on opening: a blank white box in the notification.
4. **Put "Embed Foundation Extensions" before Flutter's "Thin Binary" phase** in the Runner target, the usual way round a build cycle in Flutter apps.
5. **The extension's version must match the app's.** It reads `Flutter/Generated.xcconfig`, so `FLUTTER_BUILD_NAME` and `FLUTTER_BUILD_NUMBER` fill both.
6. **No Flutter in the extension.** It is plain Swift, so colours, sizes and words can't come from the Dart theme or the strings file. Part B needs a decision on where they come from. A small generated Swift file from `design/tokens.json` keeps the "no hardcoded values" rule.
7. **Ask for time to finish** with `ProcessInfo.performExpiringActivity` around each press, so closing the notification doesn't cut off the save or the write-back.

## Signing and entitlements

- **One entitlement, on the extension only:** `keychain-access-groups` with `$(AppIdentifierPrefix)com.calebbyers.rounds`. That is the group the app's Keychain items already sit in, so the extension reads the item the app wrote. **The app's own entitlements don't change, the sign-in isn't moved, and nobody is signed out by the update.**
- **No App Group,** and no capability to switch on in the Apple developer account.
- **The new identifier** has to be registered for TestFlight and the App Store, and the release workflow has to sign the extension with its own profile. Caleb said yes to registering it on Dec 25, 2026. It was **not registered by this test:** Xcode signed the development build with the team's existing wildcard profile.

## The sign-in

- The session is the generic password the app keeps with service `flutter_secure_storage_service` and account `sb-<project>-auth-token`.
- When the access token has under a minute left, the extension refreshes it (`POST /auth/v1/token?grant_type=refresh_token`) and **writes the new session back at once, before sending the answer**, with `SecItemUpdate`. Never delete and add: that could lose the item's group or its `first_unlock`.
- The extension can't read the app's files or Dart defines, so it needs the Supabase URL and publishable key some other way. The test shared them through a Keychain item. For the real build, `Info.plist` values filled in at build time are simpler.

### One risk the real build has to close: it signs people out

If Rounds is **in the background, not closed**, it still holds the old sign-in in memory. If the extension refreshes twice before the person comes back, that copy is too old for Supabase to forgive. `supabase_flutter` does not read the Keychain again when the app comes back (checked in 2.18.5): it refreshes with the copy in memory, and signs the person out if that is refused.

**This happened on the simulator.** Rounds went to the background at 9:55 PM, the extension refreshed the sign-in twice, and Rounds came back at 10:56 PM, once the sign-in in its memory had run out. The Keychain held the newer sign-in, and Rounds still showed "You've been signed out". Closed is safe, because a fresh start reads the Keychain.

**The fix, in the Join, before any of this ships:** when Rounds comes back to the front, read the kept session first, and take it over if it is not the one in memory, before anything refreshes. `supabase_flutter` starts its own refresh the moment the app comes back, so reading the Keychain beside it is a race. Its automatic refresh has to wait for that read, for example by turning `autoRefreshToken` off and having Rounds start and stop it. This fix has not been built or tested. It needs its own check: the same hour-long run as above.

## For Part A

Nothing new is needed on the server. The extension can call `answer_from_push` with the person's access token, as Part A's note describes. `user_id`, `event_id`, `headcount_id`, `subject` and `when` cover what the boards show.

## For the boards

- **`V2ActFailedLater` can be built.** The extension schedules "That didn't go through" at the moment of the press and takes it back when the answer saves. If the phone stops the extension half way, the notification still comes. It arrives a few seconds late by design (12 in the test).
- **One honest limit:** if the answer reaches the server but the phone stops the extension before it hears back, the person is told it didn't go through when it did. Pressing again is harmless.
- **The header with the icon, "Rounds" and "now" is not drawn by the iPhone** once the notification is open (Caleb's iPhone on iOS 27.2.1, and the simulator). The boards show it, so Rounds has to draw it, or the boards drop it.
- **The look was not tested.** The test used the iPhone's plain buttons. Everything inside the card is Rounds' to draw, so the boards' plum fill, check and words can be matched; the card's outline and its opening are the iPhone's. Caleb is happy to see the real look in Part B (Dec 25, 2026).

## Not tried

- A real push from Apple (staging has no push secrets).
- `answer_from_push` itself, and the headcount buttons.
- A press before Face ID has seen the person, or before the first unlock after a restart. With Show Previews on "When Unlocked", the buttons can't be reached then.
- iPad, VoiceOver, dark, and the largest text size.

## How to run it again

The code is on `act-0b/across-test`: `ios/NotificationContent/`, `ios/Act0bShared/Act0bCore.swift` and `Act0bApp` in `ios/Runner/AppDelegate.swift`. Opening Rounds schedules six test notifications. Every step writes a line to `Library/Application Support/act0b/log.jsonl` in the app's files, copied there each time Rounds opens or closes. Launching with `ACT0B_CLEAR=1` takes the test's notifications and its two Keychain items off the phone.
