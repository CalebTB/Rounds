### Steps on real phones

Sprint 17 lets someone outside the group answer an event on the web. Most of it is proven without a phone. These steps cover what only a phone shows: the share sheet, a phone browser, the app installing and opening from the page, and how the pages feel.

Every step runs on the local stack. The iPhone runs the app, and any phone browser on the same Wi-Fi opens the page.

The tests already prove what a fake phone can:
- **"Just a guest list"** sends with "Create and share the link", shares `<link>` and switches into the one-off (`test/features/event_form/whos_it_for_guests_test.dart`).
- **The host sees a web guest**, the count, the link card with a new link, and removing a guest asks first (`test/features/one_offs/one_off_tabs_test.dart`, `host_guests_test.dart`).
- **A guest link** says "You're in" with the answer that came along, then opens the event (`test/features/one_offs/guest_claim_test.dart`).
- **Over and Leave**, and **Make it a round**, as the host and as a guest (`one_off_tabs_test.dart`, `one_off_selector_test.dart`, `make_round_test.dart`).
- **The database** proves a guest reads their event and nothing else (`supabase/tests/one_off_guests_access_test.sql`), that a new link ends the old one, and the per-address limits (`supabase/tests/guest_web_test.sql`).
- **The function** checks Turnstile, passes 429 on for a refused address and keeps the guest's token off its logs (`supabase/functions/guest/*_test.ts`, run with `deno test`).
- **Secret Santa's question** was built and tested in Sprint 16.6 (`test/features/event/santa_question_test.dart`), and has its own steps in `docs/sprints/sprint-16.6-phone-steps.md`.
- `test/done_when/sprint17_done_when_test.dart` lists every line of the sprint's "Done when" against these tests.

Tests that use the local stack's API (Kong and PostgREST) can't run in the container the sprint was built in. They need a machine where `supabase start` brings the whole stack up. Run `SUPABASE_DB_PORT=55322 supabase test db` there too.

**Before you start**

1. Run `supabase db reset --local`, then `scripts/seed_cases.sh --check`. Expect it to pass. Then run `scripts/seed_cases.sh`.
2. Copy `supabase/functions/.env.example` to `supabase/functions/.env.local`. It has Cloudflare's always-pass test secret, so Turnstile always passes.
3. Serve the function so the phone can reach it: `supabase functions serve guest --env-file supabase/functions/.env.local`. On the Mac, put its Wi-Fi address (System Settings, Wi-Fi, Details) in `WEB_BASE`, for example `http://192.168.1.20:8000`, and serve again.
4. Serve the page, on the same address: `cd web && python3 -m http.server 8000 --bind 0.0.0.0`. The page's address has the code as a query, `http://<mac-address>:8000/e/?code=<CODE>`. The simple server doesn't rewrite `/e/<CODE>`.
5. Run the app on the iPhone against the local stack, with the phone and the Mac on the same Wi-Fi.
6. Game night at mine is Sam's seeded one-off. Pat (going, plus one) and Kim (maybe) answered on the web, and Jordan answered and claimed from the app. To read its link, as Sam open Game night at mine, Guests, and tap Copy. Or ask the database: `psql ... -c "select code from event_links where ended_at is null"` (port 55322).

**1. "Just a guest list" opens the share sheet.**
1. As Sam, tap + and open New event. "Who's it for" is the first field.
2. Tap it and pick "Just a guest list". Expect the button to read "Create and share the link", and Repeats, Bring list and Secret Santa to stay.
3. Name it "Pizza and film", pick a day and tap the button. Expect the phone's own share sheet to open with a message holding the link. Send it to yourself in Messages or Notes.
4. Expect the app inside the new one-off, on its Event tab, with Event, Guests and Money, your profile circle in the top bar, and no +.

**2. On a phone without the app, the link opens the RSVP page.**
1. Use the link from step 1, or Game night at mine's. On another phone, or in a private tab on the same phone, open it with the Mac's address as above. (The page is served from the Mac over plain http, so a message's link shows only when it is a real address. If your Messages won't open it, type the address in Safari.)
2. Expect the page: the event, a name field, Going, Maybe and Can't go, and no sample banner, no preview footer and no sign-in.
3. Type "Dana from the web", tap Going and send. Expect the page to say you're going, with who's coming.
4. On Sam's phone, open the one-off's Guests tab. Expect "Dana from the web" in Going, with no refresh needed beyond coming back to the tab.
5. Reload the page. Expect it to remember Dana, with Change, and no "Answer as someone else" (taken off on Dec 11).
6. Turn the phone sideways and open the page on a laptop. Expect the wide layout to hold, and a long name to wrap.

**3. A guest sees a count before answering, and names after.**
1. Open Game night at mine's link in a private tab, so nothing is remembered.
2. Expect "going" and "maybe" counts (Pat and one more make 2 going, Kim 1 maybe), and no names.
3. Answer. Expect the names now: the host first, and Pat, Kim, Jordan by first name.
4. Expect no group name, no members, no birthdays, no costs and no balances anywhere on the page, and "The chat is in the app".

**4. A guest reads that event and nothing else.**
Only the database can prove this, and `one_off_guests_access_test.sql` does. On a phone, check what you see: as Jordan (a claimed guest of Game night at mine and a member of The Usuals) the one-off shows under One-offs in the selector. Sign in as a person with only a claimed guest row (answer as a new web guest, claim it in step 6, below) and expect no groups, no other events, no Crew tab with members.

**5. After a new link, the old one stops.**
1. As Sam, open Game night at mine, Guests. Copy the link, and open it in a browser. Expect the page.
2. Tap "Make a new link". Expect to be asked first, then the card to show a new code.
3. Reload the old link's page. Expect "This link has ended" and no form (the answer form is gone too). Open the new link. Expect the page.
4. On Guests, tap Kim and confirm Remove. Expect Kim gone from the list. Kim's browser, if it had answered, shows the form again after a reload.

**6. A guest who installs the app lands on "You're in".**
1. Open the new link on a phone, as a fresh guest, and answer Going as "Riley web".
2. Tap "Get Rounds for iPhone". The App Store isn't live for this build, so install the build another way: run the app from the Mac. Without the App Store link set the button is hidden, which is expected.
3. With the app installed, tap "Open in Rounds" on the page. Expect the app to open on its own scheme (`rounds://e/<CODE>?g=<token>`). If it asks you to sign in, sign in (any of the test people, one not already in the one-off).
4. Expect "You're in" with "Going" already saved, then tap on and land inside the one-off with its four tabs.
5. On Sam's phone, open Guests. Expect "Riley web" still there and still Going.
6. Tap the link from Messages (the https link). It stays in Safari, which is expected until the domain is live. Note that `/e/*` is in the apple-app-site-association file for when it is.

**7. Over, Leave and Mute.**
1. Game night at mine is 12 days away. To see Over today, change its date in the database to two days ago: `update events set starts_at = now() - interval '2 days', ends_at = now() - interval '2 days' + interval '3 hours' where title = 'Game night at mine'`.
2. As Sam, open the selector. Expect Game night at mine under One-offs, marked Over.
3. Open it and tap your profile circle. Expect This one-off at the top of Your profile, with Mute and Leave. Turn Mute on and back off.
4. Tap Leave. Expect to be asked first. Confirm. Expect to land in The Usuals, and the selector to no longer list it.
5. Before it is over, expect Your profile to have Mute but no Leave for the host.
6. As Jordan, a guest, open a one-off you reach and expect Leave at any time.

**8. Make it a round.**
1. With Game night at mine still over (step 7, before leaving it), as Sam open it. Expect Make it a round in place of Do it again.
2. Tap it. Expect the sheet to offer a new group with those who came, and no tradition.
3. Tap the group half. Expect New group with Sam as owner and the people who answered Going and have the app listed, and the others told they get the group's invite link.
4. Name it and tap Start the group. Expect the invite link's share sheet, then the new group, with Game night at mine in its past events.

**9. A script guessing links is refused.**
1. In the database, note the limit first (`select value from app_config where key = 'guest_misses_max_count'`), then lower it so you don't need many tries: `update app_config set value = '5' where key = 'guest_misses_max_count'`.
2. From the Mac, request six wrong codes: `for c in 1 2 3 4 5 6 7; do curl -s "http://localhost:54321/functions/v1/guest?code=ZZZZ000$c"; echo; done`. Expect "unknown" for the first five, then `too_many_tries` with status 429 (add `-i` to see the status).
3. On a phone on the same Wi-Fi, open a real link. Expect the page titled "Too many tries", not a broken page. Another address (a phone on mobile data) still opens it.
4. Put the limit back to the value you noted, and run `delete from rate_counts`.

**10. Secret Santa's question.**
Done in Sprint 16.6's steps. Before this sprint ends, run its steps again on Holiday swap: tap Going, expect "Join Secret Santa too?" on one line on the smallest phone, I'm in adds you and Not this year doesn't.

**11. Invite to group, without the Link row and Text it (decision 19).**
1. As Sam, open Crew, Invite to group. Expect the QR, the Code row with Copy, and one plum Share button across the width. No Link row, no Text it.
2. Tap Share and send it to yourself. Open the link in Safari on a phone without the app. Expect the invite page with the eight-character code, not "This invite has expired" (decision 20; this needs `web/` served from this branch, `web/README.md`).
3. At the largest text size on the smallest phone, expect Share's label to wrap rather than cut off.
