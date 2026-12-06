### Steps on real phones

Sprint 15 is the release: the launch check (Update required, No connection), Home's saved plans, and the store listing. Android is on hold, so every step below is for the iPhone, and the Google Play half of "Done when" line 1 waits.

The tests prove what a fake phone can, in `test/done_when/sprint15_done_when_test.dart`:
- an old build shows Update required, a system back leaves it showing, and Update asks for the store link (line 2);
- a first open offline shows No connection, and Try again, back online, goes on to Welcome (line 3);
- offline at start with plans saved, Home opens with "You're offline" and the saved plans (line 3);
- a new person signs up, starts a group and deletes the account, and lands on Welcome (line 4). A sole owner's delete taking the group with it is in `supabase/tests/`.

The steps below prove what only a phone and the live project can.

**Before you start**

1. Install the release build on the iPhone, signed in as yourself, in a group with an event.
2. Have a second Apple ID or a friend's phone, and an email address Rounds has never seen.
3. Have the Supabase dashboard open on the `app_config` table.

**1. Find it and install it from the App Store.** Once the app is live, after App Review.
1. On a phone that has never had a test build, or with a friend's phone or a new Apple ID, open the App Store and search for Rounds.
2. Expect the listing, with its screenshots and words. Install it.
3. Open it. Expect Welcome.
4. Google Play: on hold. Skip until Android returns.

**2. An old build shows Update required.**
1. In the dashboard, set `min_app_version_ios` in `app_config` to a version above the one installed, for example `"9.0.0"`.
2. Force-quit Rounds and open it. Expect Update required, with the Update button.
3. Swipe from the left edge. Expect nothing to happen: it can't be closed.
4. Tap Update. Expect the App Store page for Rounds.
5. Set `min_app_version_ios` back to `"1.0.0"`, force-quit and open again. Expect Home, or Welcome if signed out.

**3. A first open with no connection shows No connection.**
1. Delete Rounds, turn on Airplane mode, and install the build again from Xcode or TestFlight (or, once live, from the App Store with Wi-Fi on, then switch Airplane mode on before the first open).
2. Open it. Expect No connection, with Try again.
3. Tap Try again with Airplane mode still on. Expect to stay on No connection.
4. Turn Airplane mode off and tap Try again. Expect Welcome.

**4. Offline with plans saved shows Home and its banner.**
1. Signed in, open Home once with a connection and let it load.
2. Force-quit Rounds and turn on Airplane mode.
3. Open it. Expect Home, not No connection, with "You're offline" and "Saved at …" and your Up next as it was.
4. Turn Airplane mode off. Expect "Back online" while Home loads, then the banner goes.

**5. A group you left never shows offline.**
1. With a connection, leave your group. Expect Home to ask you to join or start one.
2. Force-quit, turn on Airplane mode and open Rounds.
3. Expect the old group not to show anywhere, not on Home and not in its saved plans.

**6. A stranger, with no help from you.**
1. Hand someone the phone, or use a fresh install, and an email Rounds has never seen. Say nothing.
2. They make an account, fill in Your profile, and start a group.
3. They find Delete account in Settings and delete the account.
4. Expect Welcome. In the dashboard, expect their person, their profile and their group (they were its only member) to be gone.

**7. The store screenshots.**
1. Open the screenshots in the listing, or the files in `docs/release/`, on the phone in light, then in dark.
2. Expect each to match the app: words fit, nothing cut off, and the same screen as in the app.
