# Sprint 17.5 · Android · the plan

Approved by Caleb on Dec 9, 2026, through the Android plan (`android-plan.md` in this folder, "Approve as written", which takes option (a): the first Play build is 1.5.1 from `main`). The Done when lines below are written from that plan; if Caleb changes any, the change goes here before a part starts.

Written on Dec 9, 2026, from `/mnt/project-files/sprints/android-plan.md` and the repo at `dev` `0d68d4a` and `main` `v1.5.0`. Not an entry in `docs/plan/sprint-plan.md`, which still says "Android after v2" (Caleb, Dec 6). Caleb moved it forward on Dec 9.

## The sprint

**Goal:** Rounds runs on Android, looks like Rounds there, and can be signed for Google Play.

**Needs first:** nothing for Part A. Part B needs PR 66 merged. The close needs Android Studio and an emulator on the Mac.

**Screens:** none new. Every built screen is walked on the emulator.

**Builds**

1. The Rounds icon on Android: every launcher size from the same source as iPhone's (`ios/Runner/Assets.xcassets/AppIcon.appiconset`), an adaptive icon (the mark on plum, from the `plum` token), and a monochrome layer for Android 13's themed icons.
2. A small notification icon (the mark in white on clear) and plum as the notification colour, named in the manifest's Firebase meta-data so pushes use them.
3. Release signing that reads a git-ignored `android/key.properties` (store file, store password, key alias, key password). Without the file, the release build falls back to the debug key and Gradle prints that it did, so a fresh clone still builds.
4. `targetSdk` at 36 or higher. If Flutter 3.50's default is lower, set it in `android/app/build.gradle.kts` with a comment, the way `compileSdk` is.
5. The Flutter TODO comments in `android/app/build.gradle.kts` replaced with what is true now.
6. `FIREBASE_APP_ID_ANDROID` listed in `.env.example` and in the hand-off's build settings, if it isn't already.
7. Release 1.5.1: `pubspec.yaml` to `1.5.1+2`, `AppConfig.versionName` checked, and `docs/releases/v1.5.1.md` from the template. "What's new": Rounds on Android. iPhone stays on 1.5.0 in the App Store.
8. A CI job that builds a debug APK (`flutter build apk --debug`) on every pull request, on Ubuntu, so an Android break fails the pull request.

**Tables:** none.

**Motions:** none new. Motions 1 and 2 (launch) are checked on the emulator.

**Not yet:**

- The `https://roundsapp.net` App Links, `web/.well-known/assetlinks.json` and the join page's Android button. They need Play's app-signing key, which exists only after the first upload (`web/README.md`, "Android, on hold").
- Google sign-in. Android signs in by email.
- The Play Store listing, Data safety form and closed test. Those are Caleb's, in Play Console.

**Done when**

1. A debug build opens on an Android 16 emulator with Google Play, against the local stack (`.env.android.json`), and Sam and Jordan can sign in through "Sign in as".
2. The launcher shows the Rounds mark, with an adaptive icon, and a themed icon when themed icons are on.
3. A push reaches the emulator with the white mark in plum, and tapping it opens the event.
4. `flutter build appbundle --release` is signed with the upload key when `android/key.properties` is there, and with the debug key, with a printed line saying so, when it isn't.
5. The built bundle targets API 36 or higher.
6. CI builds the debug APK on a pull request and fails when the Android build is broken.
7. Walked on the emulator as Sam (empty) and Jordan (full), light and dark: sign-in, Home, an event, chat, a photo from the picker, add to calendar, the date and time pickers, the back gesture (with Android 16's predictive back), the share sheet and the maps chooser. Anything broken is fixed or listed in the note.
8. The 1.5.1 pull request into `main` passes "Release check".
9. `python3 scripts/check_all.py` and the full Flutter suite pass.

## Decided

- Dec 9 (Caleb): Android now, not after v2. The emulator first, then Google Play, with the Play account and closed test running alongside Sprints 18 onward.
- Dec 9 (Caleb): the first Play build is 1.5.1 from `main` on `hotfix/android`, with Android-only changes, so the closed test can start before the next release from `dev` (which has Sprint 17's tables, not yet on live). The release workflow opens "Bring v1.5.1 back into dev" after it merges.
- Default, not yet answered: Android signs in by email only.
- Default, not yet answered: Caleb runs the emulator setup himself unless he asks for a Remote Control session.

## Parts

| Part | What it builds | Branch | Starts after | Done when lines |
| --- | --- | --- | --- | --- |
| A | Android build setup and release 1.5.1 | `hotfix/android`, cut from `main` | nothing | 2, 4, 5, 8, and 9 for its branch |
| B | The CI Android build | `sprint-17.5/android-ci`, cut from `dev` | PR 66 merged into `dev` | 6 |
| Close | Emulator walk, push check, the sprint note, phone steps and hand-off | `sprint-17.5/close`, cut from `dev` | A merged into `main` and back into `dev`; B merged | 1, 3, 7, and all on `dev` |

### Part A · Android build setup

- **Builds:** lines 1 to 7.
- **Screens and boards:** none.
- **Owns:** `android/app/build.gradle.kts`, `android/app/src/main/res/` (the icon and notification resources), `android/app/src/main/AndroidManifest.xml` (the Firebase meta-data only), `pubspec.yaml` (the version line only), `docs/releases/v1.5.1.md`, `.env.example`.
- **Leaves alone:** the commented-out App Links block, `android/app-links/`, `web/`, `lib/` (no Dart change is expected; if one is needed, stop and say why), `ios/`.
- **Gives the other parts:** a `key.properties` format, written in the pull request and the release notes' "Before submitting", so Caleb can make the file.
- **Done when:** lines 2, 4, 5, 8, and 9 on its branch. Lines 2 and 4 can be shown with a local build and a screenshot from a headless emulator if the container has one; otherwise they move to the close.
- **Notes:** a hotfix pull request goes into `main` (`--base main`), which Caleb asked for by choosing option (a). The icon is drawn from iPhone's 1024 px icon, not redrawn. The adaptive icon's foreground keeps the mark inside the 66 dp safe zone.

### Part B · The CI Android build

- **Builds:** line 8.
- **Owns:** `.github/workflows/ci.yml` (one new job).
- **Leaves alone:** the existing jobs.
- **Done when:** line 6, shown by the job passing on its own pull request.
- **Notes:** skip the job on a docs-only push, like the others (`needs.changes.outputs.code`). Java 17, as `build.gradle.kts` sets. Keep it under 15 minutes with the Gradle cache.

### Close

- **Builds:** nothing new; fixes what the walk finds, or lists it.
- **Done when:** lines 1, 3 and 7 on the emulator, and all of them on `dev`.
- **Notes:** needs the Mac (Android Studio, an Android 16 Google Play emulator, the local stack with `send-push` for line 3). A Remote Control session can run it if Caleb asks. Phone steps go in `docs/sprints/sprint-17.5-phone-steps.md`, including Caleb's real-phone check once he has an Android phone.

## Caleb's own steps, alongside

Not sprint work, and nothing above waits on them except the first upload:

1. Open a Google Play Console personal account ($25), with ID and contact verification.
2. Verify a real Android phone (Android 10 or later) in the Play Console app.
3. Make the upload key with `keytool`, keep it and its passwords in a password manager, and write `android/key.properties`.
4. In Firebase, check the Android app for `com.calebbyers.rounds` exists and copy its App ID into `.env.live.json` and `.env.android.json` as `FIREBASE_APP_ID_ANDROID`.
5. On live Supabase, set `min_app_version_android` in `app_config`.
6. After 1.5.1 is tagged: build the bundle from the tag against live, upload it to internal testing, and add friends with Android by email.
