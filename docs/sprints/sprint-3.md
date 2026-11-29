# Sprint 3 · Secret Santa

Dates: Dec 6 to Dec 11, 2026 (started early, on Nov 29). Status: in progress. The code, tests and checks were finished on Nov 29 and are on `sprint-3/secret-santa`, in a draft pull request (CalebTB/Rounds#5) for Caleb to mark ready and merge. Marking the sprint done is Caleb's, after the phone steps in "Done-when checks".

## What was built

Every screen was built by a builder that didn't review it, design-checked against its boards by two reviewers who didn't write it, fixed, then walked on the iPhone 17 simulator against the local stack beside each board, and fixed again.

- **Database:** see "Schema changes". Access audit (`/rls-audit`, on Sonnet): all six checks passed, no pair or wish list leaks through joins, error messages, the draw's return or a past member.
- **Groundwork:**
  - **Shared tiles** (`lib/core/widgets/tile/`): `AppTileGrid` (two per row, one per row once a name won't fit half), `AppPickTile` (Motion 19's tile pick, reusable for Repeats and reminder times), `AppPersonTile`, `AppLinkTile`, `AppAddTile`, and `siteOf` for a link's site name.
  - **Motion 24** (`DrawingNames`, `lib/features/santa/widgets/`): the ring plays while the server draws and settles on done or failed, holding the setup's height.
  - **Motion 8** (`MatchCard`, `MatchCardController`, `RevealedMatch`): hidden with the wiggle, the flip with a haptic at halfway, the burst, Hide, and `reset()` for every way of leaving.
  - **Shared additions:** `AppChoice.ticks` (the picked answer's tick, Secret Santa only), `WidestWordFits` (a paragraph whose widest word won't fit shrinks rather than breaks; `OneWordFits` uses it), `RiseIn` with a distance and length, `AppTextField`'s note look, `AppButtonTone.surface`, `Pressable.checked`, `AppIcons.link`, and `FieldFeedback` and `RowHairline` exported from `widgets.dart`.
  - **Links:** `LinkOpener` (`lib/core/links/`), opening the phone's browser through `url_launcher` (decision 10), http and https only.
- **Data:** `SantaRepository` and `SupabaseSantaRepository` (`lib/features/santa/data/`), `SantaProblem` by SQLSTATE alone, the screen's providers and controllers (`shownSantaProvider`, `santaAnswerProvider`, `santaControllerProvider`), `SantaLimits` from `app_config`, and the wish list's link handling (`wish_text.dart`: a pasted link moves into a tile, nothing is fetched).
- **The Secret Santa card on the event page** (`MvpSantaEvent`): "Secret Santa", a chip (Are you in? / You're in / Not this year / Names are drawn) and the limit · count · drawn line, opening the screen on the tab's navigator.
- **Secret Santa, before you answer and signed up** (`MvpSanta`, `MvpSantaIn`, `MvpSantaInEdit`): the limit and swap day, "Are you in?" naming the host, I'm in / Not this year (Motion 5, with the board's tick), who's in so far, and the wish list: one note saving a second after the last key, link tiles, Add a link's sheet, a pasted link moving into a tile.
- **Host setup** (`MvpSantaHost`, `MvpSantaPair`, `MvpSantaDraw`): the gift limit typed in place, Can't draw each other with Add a pair's person tiles, Who's in with who hasn't answered, and Draw names: disabled under the minimum, asking first, playing Motion 24, and telling the host to remove a pair when the pairs make it impossible. The host's own answer and wish list sit below (decision 8).
- **Drawn** (`MvpSantaMatch`, `MvpSantaRevealed`): your match, hidden until tapped and hidden again on every leave (back, tab switch, a screen over it, the app in the background), with their wish list rising in item by item once revealed; your own wish list on a pushed screen; "Names are drawn" for someone not in the draw.
- **CI and Dependabot** (Caleb, Nov 29): a docs-only push skips the code tests only after the push before it went green; the database lint, Supabase's security advisors and a secret scan; time limits and read-only permissions; one grouped Dependabot pull request a week for actions and packages.

## What was left out, and why

The sprint's "Not yet" line: the push that says names are drawn. In December the host tells the group, and each friend sees their match when they open the event.

## Schema changes

`20261129155158_create_secret_santa.sql`:

- **Tables:** `ss_participants`, `ss_exclusions` (one row per pair, `a < b`), `ss_assignments` and `ss_wishes`, each referencing `secret_santa(event_id)` on delete cascade, with row-level security, policies and column grants in the same file.
  - Answers: members read everyone's; you write only your own; `answered_at` is stamped by the database; every write is refused after the draw.
  - Pairs: only the host reads them, while an active member; written only through the host functions.
  - Matches: one select policy, `giver = auth.uid()` and active membership. No write grant for anyone. Nobody reads anyone else's, the host included.
  - Wish lists: the owner reads and writes their own, before and after the draw; after it their Santa reads it too.
- **`secret_santa`:** a whole-dollars check, a max-value trigger, and a delete trigger that refuses once names are drawn (decision 1). `drawn_at` has no write grant.
- **Server functions** (security definer): `draw_secret_santa`, `set_secret_santa_budget`, `add_ss_exclusion`, `remove_ss_exclusion`. `update_event` is replaced, same signature, and now refuses turning Secret Santa off after the draw.
- **The draw** finds an exact perfect matching with augmenting paths, in a shuffled order, so an impossible set of pairs is known for certain, not guessed after N tries. It writes every pair and `drawn_at`, or nothing. An answer and the draw take turns on a lock keyed on the event.
- **Helpers and triggers** (run as the caller, executable by nobody): `lock_secret_santa`, `enforce_max_value`, `refuse_after_draw`, `set_answered_at`, `refuse_delete_after_draw`, `check_wish_links`.
- **`app_config` rows:** `secret_santa_min_people` 3, `secret_santa_budget_max_cents` 100000 ($1,000), `wish_note_max_length` 500, `wish_links_max_count` 10, `wish_link_name_max_length` 60, `wish_link_url_max_length` 2000.
- **New errors:** RD009 `already_drawn`, RD010 `too_few_people`, RD011 `draw_impossible`, RD012 `secret_santa_off`, RD013 `not_in_group`. RD001 and RD007 are reused (RD007: not the host, a host who left, or no such event).
- **Tests:** seven new pgTAP files (321 tests); `crew_access_test.sql`'s exact list of security definer functions gains the four new ones. 977 database tests in all. `supabase db lint` and `supabase db advisors --type security` report nothing.
- **Not on live yet.** It goes with `supabase db push --remote`, after a `--dry-run`, on Caleb's word.

## Decisions made along the way

Caleb's answers to the open questions, Nov 29 ("use defaults"):

1. **Switching Secret Santa off before the draw** deletes everyone's answers, pairs and wish lists with it. After the draw it is refused, from Edit's switch and from the host's direct delete alike (the Sprint 2 access audit's note).
2. **The gift limit is optional,** in whole dollars (stored as cents). The draw doesn't need one.
3. **Anyone active in the group can say "I'm in",** the host included, whatever their RSVP. Anyone who hasn't answered by the draw is left out of it.
4. **A host who leaves before the draw** freezes setup and the draw: the event stays readable, and nobody can change it. Transfer ownership is a later sprint.
5. **Someone who leaves the group after the draw** keeps their pairs as drawn. There is no redraw.
6. **Wish list limits:** each link is `https` or `http`, at most 10 links per list, and the note's longest length lives in `app_config`.
7. **Only the host draws,** from host setup.
8. **The host answers below setup** (Caleb, Nov 29). `MvpSantaHost` has no "Are you in?" or wish list, so the host's screen is the board's setup (gift limit, pairs, who's in, Draw names) followed by the same "Are you in?" and "Your wish list" sections friends see (`MvpSantaIn`).
9. **No Nudge on host setup.** `MvpSantaHost` draws one beside each friend who hasn't answered, but nudges need pushes, which aren't in Sprint 3 (rule 1).
10. **`url_launcher` is approved** (Caleb, Nov 29), so a wish list's link tile opens the phone's browser, through `LinkOpener` (`lib/core/links/`).

Choices made within the rules, for Caleb to overrule:

11. **The gift limit and pairs go through server functions,** not direct grants, so the draw's lock and the after-the-draw refusal sit in one place.
12. **The gift limit locks at the draw** with everything else in setup.
13. **Someone who leaves after the draw keeps their pair but can no longer read it,** as anyone who left reads nothing. Their Santa still reads the pair and their wish list, and sees "Someone who left" where the name would be, with "Their wish list" as its heading.
14. **Anyone in the group can write a wish list,** whether or not they've said "I'm in". The screen shows it only once you're in.
15. **The gift limit is typed in place on its row,** with the board's chevron dropped: a chevron promises another screen. On iPhone's number pad, which has no Done key, it saves on a tap outside, a drag of the page, or leaving.
16. **A third person picked in Add a pair replaces the first,** so there are never more than two.
17. **Your own wish list after the draw is a pushed screen,** from `MvpSantaMatch`'s row, holding the same editable list. The match hides before it slides over.
18. **The note saves one second after the last key** (`WishTiming.saveAfter`, no board gives one), and at once when you leave the field or the screen.
19. **"$" always,** whatever the phone's region, since decision 2 says dollars.
20. **The event card's summary wraps** instead of the board's one line with "…", so the limit and count stay readable at large text.
21. **Motion 24's ring turns in `easeGlide` half-turn beats;** the board turns it steadily on a linear curve, which has no token. It pulses where the board is steady. Caleb's call.
22. **The draw's confirm sheet has a close button,** which `MvpSantaDraw` doesn't draw (Sprint 0's "close button on every sheet").
23. **A plum face on the plum match card gets a 2 px `on-plum` ring,** as a plum face on a picked tile already does. Without it, Morgan's face vanished into the card (found on the simulator). Everyone keeps their own colour.
24. **The picked "I'm in" / "Not this year" carries the board's tick;** Sprint 2's RSVP stays without one. `MvpSantaEvent` draws the event page's RSVP with a tick, and `MvpEvent` and `MvpEventMenu` without: the boards disagree.
25. **A late answer after the draw** moves the screen to the drawn state with "Names were just drawn", not a connection error.
26. **Draw names waits for a gift limit that is still saving,** and stays disabled until the minimum headcount has loaded.
27. **New copy with no board:** the error and problem toasts, "None" for no gift limit, "Nobody's in yet", "You haven't answered", "… already can't draw each other.", "Nothing on their list yet. Check back closer to the swap.", "Someone who left" and "Names were just drawn".

## Names added or changed

All in `docs/names.json`, waiting on Caleb's approval (Sprint 2 approved its own the same way, decision 20):

- **Server functions:** `draw_secret_santa`, `set_secret_santa_budget`, `add_ss_exclusion`, `remove_ss_exclusion`.
- **Helper and trigger functions:** `lock_secret_santa`, `enforce_max_value`, `refuse_after_draw`, `set_answered_at`, `refuse_delete_after_draw`, `check_wish_links`.
- **`app_config` keys:** the six under "Schema changes".
- **Tables:** `ss_participants`, `ss_exclusions`, `ss_assignments`, `ss_wishes`, already in the data model.
- **Routes:** `santaOn` and `santaWishOn`.

## Known bugs and rough edges

- **Not checked on a real phone yet:** everything in "Steps on real phones", iPhone's own font, and Android on a device.
- **The draw isn't uniform.** Every allowed match comes up (all 38 over 200 draws), but not each equally often. Fine for a friend group; say if it matters.
- **Not tested:** an answer racing the draw from two committing sessions (the lock is read, not run), and deleting a drawn event or group (the app can't yet).
- **The event card loads the whole Secret Santa** (the match and wish lists, all the caller's own) to draw its chip. A lighter read would cost a second request when the screen opens.
- **Local-stack test runs leave swaps behind,** since a drawn swap can't be drawn again, until `supabase db reset`.

## Done-when checks

Checked in tests on Nov 29, and walked on the iPhone 17 simulator against the local stack (Jordan and Sam: the card, I'm in, the wish list and Add a link, a link opening Safari, host setup and Add a pair, the draw, the hidden and revealed match, leave and come back, and the largest text size). Not yet run on real phones.

| Done when | Result | How it was checked |
| --- | --- | --- |
| With the seven test people and two blocked pairs, 200 test draws each give everyone exactly one match, never themselves and never a blocked pair | Passed in tests; **not run on real phones** | `supabase/tests/draw_secret_santa_test.sql` (33): all seven in the Holiday swap, Sam and Jordan blocked, Alex and Riley blocked, drawn 200 times by `draw_secret_santa` as Sam, with a fixed `setseed`. In every draw each of the seven gives once and is drawn once, nobody draws themselves, and nobody draws the other half of a blocked pair either way. All 38 allowed matches came up, so the draw is random. On the screens, `test/features/santa/santa_walk_test.dart` draws for six with the same two pairs through a fake server that draws as the real one does (seeded), and checks the six matches on the server the same way. Phones: steps 3 to 5 |
| Signed in as each test person in turn, the host included, a read of the pairs returns that person's own row and nothing else | Passed in tests; **not run on real phones** | `supabase/tests/secret_santa_secrecy_test.sql` (38): after the draw, as each of the seven, `ss_assignments` returns exactly one row, their own. The same reads signed out, and as Taylor after she left, return nothing. `secret_santa_access_test.sql` (85) adds someone in another group, a past member, no profile and signed out, plus the direct writes. `test/local_stack/santa_flow_local_stack_test.dart` "each of the five reads one match, never themselves or their pair" proves it again through the real repository and PostgREST. On the screens, the walk: each of the six phones reveals its own match from the server, never itself or its blocked partner, and no third person's list or link shows. Phones: step 5 |
| A wish list reads for its owner before the draw, and for its owner and their Santa after it. Nobody else | Passed in tests; **not run on real phones** | `secret_santa_secrecy_test.sql`: before the draw each of the seven reads their own list and no other; after it, exactly two, their own and their match's. `ss_wishes_rules_test.sql` (48) has the list's own rules. Local stack: "Jordan reads his own wish list; nobody else does before the draw" and "Jordan's Santa reads his wish list; everyone else reads only their own". On the screens: `santa_screen_test.dart` "your match is hidden, with their wish list behind it, until you tap it" and the walk, where each phone shows its match's note and link tile only once revealed, and Jordan's tap on his match's link tile opens it in the phone's browser (`FakeLinkOpener`). Phones: steps 2 and 5 |
| A second draw, a late "I'm in" and a draw by someone who isn't the host are each refused by the server | Passed in tests; **not run on real phones** | Server: `draw_secret_santa_test.sql` has the second draw and the draw by someone who isn't the host, and `ss_participants_test.sql` (37) has the late "I'm in". Each is refused and writes nothing. Local stack: "only Sam draws" and "a second draw, a late "I'm in" and a new gift limit are refused; a wish list still saves". On the screens, the walk: Sam's second phone, loaded before the draw, draws again and is refused, nothing is redrawn, and the screen moves on to his hidden match. Taylor's screen was also loaded before the draw; her "I'm in" after it is refused, nothing is saved, and her screen moves on to "Names are drawn" with no match. No friend's screen has Draw names. Also `santa_controller_test.dart` and `santa_answer_controller_test.dart`. Phones: steps 6 and 7 |
| An impossible set of pairs gives the host the message and writes nothing | Passed in tests; **not run on real phones** | Server: `draw_secret_santa_test.sql` (the Tight swap) and `secret_santa_setup_test.sql` (67, three people with Jordan and Alex blocked) raise RD011 and write no pair and no `drawn_at`. Local stack: "two in is too few; three with a pair that leaves no way is impossible". On the screens, the walk goes through the real router: with three in and Sam and Jordan blocked, Draw names asks, the ring plays, and setup comes back with "These pairs leave no way to draw names. Remove one, then draw again." The server holds no match and no draw, and the pair is still there. Also `santa_host_setup_test.dart` "impossible pairs: the setup comes back and says so". Phones: step 3 |
| The match hides again every time you leave the screen | Passed in tests; **not run on real phones** | The walk: on all six phones in the draw, the match is revealed, then Back to the event page and in again from the card, and it is hidden again. On Jordan's, Home and back to Events too. `santa_screen_test.dart` "hides again when you leave": to another tab, by going back, to your wish list over it, and when the app goes to the background. `match_card_test.dart` "a reset hides it at once" and "a reset in the middle of the flip hides it at once". Phones: step 5 |

The last runs, on Nov 29:
- `supabase db reset --local`, then `supabase test db`: 977 passed. The Secret Santa files: `draw_secret_santa_test` 33, `secret_santa_secrecy_test` 38, `ss_participants_test` 37, `secret_santa_access_test` 85, `secret_santa_setup_test` 67, `ss_wishes_rules_test` 48, `secret_santa_search_path_test` 13. A local database still holding an earlier local-stack run's rows fails every file on its first insert, so reset first.
- `flutter test --tags local_stack --run-skipped test/local_stack/santa_flow_local_stack_test.dart`: 13 passed.
- `flutter test test/features/santa` after the last fix (`3c180a2`): 315 passed, the walk included. The full suite (2,326 tests) passed locally after the design-check fixes; CI runs it on every push in four parts.
- `flutter analyze`: no issues. `check_all.py`: clean.

**Found while testing, and fixed the same day** (`267e448`), each with a test:
- **A late "I'm in" blamed the connection.** Now it says "Names were just drawn" (decision 25). It was: The server refuses it as names drawn (RD009), and the screen does move on to "Names are drawn". But the toast says "Couldn’t save your answer. Check your connection and try again.", and its Retry sends the same refused answer. `SantaAskCard._answer` (`lib/features/santa/screen/santa_ask_card.dart:86-98`) shows `santaAnswerFailed` for every failure, because `SantaAnswerController.pick` (`lib/features/santa/state/santa_answer_controller.dart:107`, `:135`) returns only a bool and drops the problem.
- **The impossible-pairs message outlived the people it was about.** Now it clears once who's in changes. It was: It stays while the pairs that failed are all still there (`stillImpossible`, `lib/features/santa/host/santa_host_setup.dart:159-160`), even after more people say "I'm in" and those pairs would now draw. In the walk, with three in, Sam and Jordan blocked failed. Once six were in, the message still showed beside Draw names, and the draw then worked.

### Steps on real phones

**Before the phones:**
- Run `supabase db reset`, then `supabase test db`, then the local-stack test above, then `supabase db reset` once more. Then all seven test people start with no profile and no group.
- One phone is enough. Each person signs in, does their part and signs out (tap your initial, then Sign out), and the next person signs in. Two phones make steps 5 and 7 quicker. Phone A is the iPhone and Phone B the Android phone.

**Setup:**
- **Against the local stack:** as in Sprint 2: both phones on the Mac's Wi-Fi, a git-ignored `.env.json` with `SUPABASE_URL` (`http://<the Mac's address>:54321`), `SUPABASE_PUBLISHABLE_KEY` (from `supabase status`) and `TEST_PEOPLE_PASSWORD` (`test-person-local`), and Local Network allowed on the iPhone.
- **Against the live project:** only once Sprint 3's migration has been pushed there, after a `--dry-run`. Use `--dart-define-from-file=.env.live.json`. The live project can't be reset, so make a new swap of its own, and remember that a swap drawn there stays drawn.
- Run `/Volumes/Coding/Code/flutter/bin/flutter run --dart-define-from-file=<.env.json or .env.live.json> -d <device>`. Use `--profile` on the iPhone.

**In this order:**

1. **The group and the swap.**
   1. As Sam: fill in Your profile, start The Usuals, and note the code from Invite on Crew.
   2. As each of Jordan, Alex, Riley, Casey, Morgan and Taylor in turn: fill in Your profile and join with the code.
   3. As Sam: on Events, tap "+" and send "Secret Santa swap" on Sat, Dec 19 at 6 PM with Secret Santa on.
2. **Signing up, and the wish list (Phone A).**
   1. As Sam: open the swap. Under the RSVP is the Secret Santa card: "Are you in?" and "0 in · names not drawn yet". Tap it. Secret Santa opens, with setup at the top (gift limit, pairs, who's in, Draw names), and "Are you in?" and the wish list under it. Tap I'm in. "Your wish list" shows.
   2. Type a note. Paste `https://example.com/socks` into it: the link leaves the note and becomes a tile, and nothing loads from the site. Tap Add a link, type `example.org/mug` and the name "Mug", and tap Add link. A second tile reads "Mug".
   3. Tap the "Mug" tile: the phone's browser opens example.org. Come back to the app.
   4. As Jordan, then Alex: open the swap, tap the card, tap I'm in, and write a note. Neither screen has setup or Draw names.
3. **An impossible set of pairs (as Sam).**
   1. On Secret Santa, pull down. Who's in reads 3.
   2. Under the gift limit, tap the field, type 30 and tap Done. It reads $30.
   3. Tap Add a pair. The sheet shows a tile for each person in, you first. Tap You, then Jordan. The line under them says they won't draw each other. Tap Add this pair. "Sam and Jordan" (or "You and Jordan") is a row.
   4. Tap Draw names. The sheet asks first, naming 3 people. Tap Draw names in it. The ring plays, then setup comes back with "These pairs leave no way to draw names. Remove one, then draw again." under the pairs.
   5. Sign out and sign in as Jordan, open the swap's Secret Santa: no match, and Are you in? still shows. Nothing was drawn.
4. **The draw with two blocked pairs.**
   1. As Riley, Casey and Morgan in turn: open the swap's Secret Santa and tap I'm in. Taylor: open it and leave it without answering. On a second phone, keep Taylor's screen open there for step 7.
   2. As Sam: pull down. Who's in reads 6, and Taylor hasn't answered. Add a pair: Alex and Riley. Both pairs show.
   3. Tap Draw names, then Draw names in the sheet. The ring plays, and Sam's match card rises in, hidden.
5. **Each person checks their match.** Write down each person's match as you go. Then, for each of Sam, Jordan, Alex, Riley, Casey and Morgan:
   1. Open the swap's Secret Santa. The card reads "Tap to reveal", and their wish list says to reveal your match first. No name shows.
   2. Tap it. The card flips with a light tap on the phone and shows one name. That name is never the person themselves. Sam never has Jordan, Jordan never has Sam, Alex never has Riley, and Riley never has Alex. Their match's note and tiles show under it. Tap a tile: the browser opens the link.
   3. Tap Back to the event page, then the Secret Santa card again: hidden. Reveal again, tap Home in the tab bar, then Events: hidden. Reveal again, send the app to the background and bring it back: hidden.
   4. On the event page, the card's line now says names are drawn.
   At the end, the six names written down should each appear once.
6. **A second draw (Phone B, or a second sign-in as Sam).** Before step 4.3, open Sam's Secret Santa on a second phone and leave it on setup. After the draw, tap Draw names there and confirm. The ring plays and the screen moves on to Sam's match, hidden. Reveal it: it is the same name Sam had in step 5.
7. **A late "I'm in" (Taylor).** On the phone where Taylor's screen has stayed open since step 4.1, tap I'm in. It doesn't stay picked, and the screen moves on to "Names are drawn" with no match. A toast says "Names were just drawn". Opened afresh, Taylor's screen shows "Names are drawn" and no "Are you in?".
8. **The largest text (the smaller phone).** At the largest text size, open the Secret Santa screen as a friend before the draw, as Sam on setup, the Add a pair sheet, and a revealed match with its wish list. Look for cut-off words, "…" and overlaps, and check every button can be reached and tapped.
9. **Reduce Motion.** Turn it on, and as someone in the draw reveal and hide the match: the faces crossfade with nothing turning.

A draw by someone who isn't the host has no phone step, because no friend's screen offers Draw names. Only the database tests and the local-stack test can show the server refusing it.

## Where work resumes

On `sprint-3/secret-santa`, in this order:

1. Caleb marks the pull request (CalebTB/Rounds#5) ready and merges it, once CI is green.
2. Caleb pushes Sprint 3's migration to live (`supabase db push --remote --dry-run`, then without `--dry-run`, with `--yes` from an agent), if the phone steps run on live.
3. Caleb runs "Steps on real phones" above and marks the sprint done if they pass. Anything they turn up is fixed on a new `sprint-3/<topic>` branch.

## Where the next sprint picks up

Sprint 4 · Sign-in for real, once Caleb marks Sprint 3 done. Its first three tasks:

1. Restate Sprint 4's entry (`/sprint 4`) and ask the open questions first, carrying in what earlier sprints left for it: what a lapsed session shows (every call reads signed out as "not found"), a limit on wrong invite-code guesses (Sprint 1, decision 13), removing the test people's groups before the test people, Supabase's leaked-password protection on live, and Sprint 1's `.maybeSingle()` reads.
2. Welcome, Sign in and Check your email through `/screen`, with `local_smtp` turned back on in `supabase/config.toml` for the emailed code.
3. The real auth behind the existing auth interface, then the bundle ID (still `com.example.rounds`) and the build for friends' phones.
