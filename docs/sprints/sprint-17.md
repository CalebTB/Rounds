# Sprint 17 · One-off events and guests

Dates: Dec 9. Status: built, waiting on Caleb's phone steps. In progress until he marks it done.

Branch `claude/project-thread-g2yye5`, cut from `dev` after Sprint 16.7 (PR 64), with a pull request into `dev`. Its phone steps are `docs/sprints/sprint-17-phone-steps.md`.

Caleb said yes to the restated entry on Dec 9, with two defaults: no cost share on the guest's page until Sprint 21, and the guest pages going live with v2, since Pages serves `web/` from `main`. The Secret Santa question and the compact birthday tiles were already built in 16.6 and aren't redone here.

## What was built

**New event, Who's it for** (`V2CreateWho`, `V2CreateWhoSheet`, `V2CreateOneOff`)
- The Who's it for sheet now offers this group, this group plus guests, and just a guest list, beside the circles from 16.5. It always shows, because the guest choices are always there.
- Just a guest list makes a one-off with no group. Its button reads "Create and share the link", which opens the phone's share sheet with `<WEB_BASE>/e/<CODE>` and then switches into the one-off. If the link can't be shared, a toast with Retry says the link is on the Guests tab.
- Repeats, Bring list and Secret Santa stay on the form for all three.

**The selector and inside a one-off** (`V2SelectorOpen`'s One-offs part, `V2OneOffInside`, `V2OneOffGuests`, `V2OneOffSettings`)
- The selector lists one-offs under the groups: "Sat, Dec 5 · Maya invited you", "You're hosting", or "Over · …". Each row is one line with an ellipsis, as the board draws it.
- Someone with one group and a one-off sees the selector. A launch reopens the last one-off while it is still theirs.
- Inside a one-off the tabs are Event, Guests and Money, with no +. See all switches to Guests and the Costs row to Money. Until Dec 12 there was a fourth, Settings tab (decision 21).
- Your profile circle sits in each tab's top bar, as in a group. Inside a one-off, Your profile starts with This one-off: the one-off itself, Mute this one-off and Leave this one-off (for the host only once it's over).

**Guests** (`V2OneOffHostGuests`, `V2GuestRemove`, `V2EventGuests`, `V2GuestList`)
- The host's Guests tab has the link on top, with Copy, Share the link, and make a new link behind a confirm.
- Tapping a guest opens the remove sheet. The host and group members can't be removed.
- A group event with guests reads "Hosted by Jordan · The Usuals + guests" and "6 going, 2 of them guests · 1 no reply". Its guest list keeps "Going from The Usuals" apart from "Guests", with "Answered by link" and the board's footer.

**Money in a one-off** (`V2OneOffMoney`)
- The Money tab's empty state, then the costs, balances and settling, reusing the Money tab's body, scoped to the one event.

**Over and Make it a round** (`V2OneOffOver`, `V2RoundSheet`, `V2RoundGroup`, Motion 28 `MotionRound`)
- A finished one-off's host gets Make it a round in place of Do it again. Its guests get neither.
- The sheet offers "Start a group with these N". New group lists who's in: the host as Owner, accounts as "Has Rounds", web guests as "Gets the link".
- Start the group makes the group, moves the event into it, switches into it, and opens the share sheet with the group's invite link when anyone gets the link.

**A guest gets the app** (`V2GuestApp`)
- `rounds://e/<CODE>?g=<token>` and `<domain>/e/<CODE>` open the app. With a token, the person signs in first if needed (the link waits), the app claims the web answer, then shows "You're in, Alex" and Open the event.
- Without a token, the app opens the event for its host. Anyone else gets the web page in the in-app browser.

**The guest's web page** (`V2GuestWebRsvp`, `V2GuestWebEvent` and their Wide twins), at `web/e/`
- Before answering: the event, a count, a name, Going, Maybe or Can't go, Bringing anyone, and Turnstile.
- After answering: who's coming (first names), the bring list with Claim and Undo, the answer with Change, "The chat is in the app", Get Rounds for iPhone, "Open in Rounds" (phones only), and, until Dec 11, "Not Alex? Answer as someone else". Caleb had it taken off on Dec 11: it forgot the answer's token, which left that answer on the guest list with no way to change or remove it from the page.
- Other states: ended, unknown, over, cancelled, couldn't load, and too many tries or answers. The guest token is kept in the browser per link code.
- The `guest` Edge Function serves it: Turnstile on answers, the address read as `invite_preview` reads it, and CORS for `WEB_BASE` only. `/e/*` is in `_redirects` and the app-site-association file.

**Elsewhere**
- Secret Santa works on a one-off, reading its people from `event_people`. Your profile works for someone whose only places are one-offs.
- `send-push` reaches one-off hosts and claimed guests, honours their mute, and has words for `guest_answered`.

## What was left out, and why

- The entry's "Not yet": making an event from the website (Sprint 18), the tradition half of Make it a round (Sprint 19; it isn't in the sheet at all), and pay links on the guest's page (Sprint 21).
- **No cost share on the guest page** (Caleb, Dec 9): a share can't point at a guest until Sprint 21.
- **The web header's links** (What's inside, One-offs, Your events, Create an event): those pages come in Sprint 18. The wordmark links to `/`.
- **Motion 28's morph** from the one-off to the group, in the top bar: the motion plays on the New group screen's rows, heading and button.

## Schema changes

`20261209150829_one_off_events_and_guests.sql`:
- **`events`:**
  - `group_id` can be null (a one-off).
  - New columns: `guests_on`, `host_muted` and `host_left_at`.
  - Checks: `group_id is not null or guests_on`, and a one-off has no circle.
  - `events_cancelled_stays` and `events_polling_stays` let mute and leave through.
- **`event_links`:** one live link per event, read by the host only.
- **`event_guests`:** a web guest's name, answer and plus-ones, and the SHA-256 of their token, which nobody can read. Once claimed, `user_id` is set.
- **`slots.claimed_by_guest`:** a thing is held by one person or one guest.
- **`rate_counts`** gains the kinds `guest_misses` and `guest_answers`. **`app_config`** gains `guest_name_max_length` (40), `guest_misses_max_count` (10 an hour) and `guest_answers_max_count` (20 an hour).
- **`notifications`** gains the kind `guest_answered`.
- **Access:**
  - `can_see_event` covers three cases: a member (cut to the circle), a one-off's host who hasn't left, and a claimed guest who hasn't left.
  - Every event and event-child policy reads `my_event_ids()` once per query (review P-04), and `explain` shows one InitPlan.
  - `event_audience` adds one-off hosts and claimed guests.
- **New functions:**
  - `event_people`, `my_one_offs`, `event_link`, `replace_event_link`, `remove_guest`, `claim_guest`, `set_event_muted`, `leave_event`, `make_round`, `shares_event_with` (profile photos) and `event_guest_reach` (for send-push).
  - For the web, service_role only: `guest_event`, `guest_answer`, `guest_claim_slot` and `guest_unclaim_slot`.
  - Internal: `guest_address_limit`, `guest_count_miss`, `follow_event_guests` and `release_guest_claims`.
- **`create_event`** gains `event_guests_on`. A null group makes a one-off and its first link.
- **Money:** `money_balances`, `balance_items`, `money_activity`, `mark_paid`, `undo_mark_paid` and `send_balance_nudge` take a trailing `target_event_id`. Null keeps the group scope; an event id covers that one event for anyone on it.
- **Re-created for a null group, with nothing else changed:** `notify_people`, `calendar_feed`, `make_next_repeats`, `share_expense`, `delete_account`, the slot, expense, chat and Secret Santa functions, `pick_poll_day`, and `resolve_report` (the one-off's host takes the group owner's place).
- **Error codes:** RD052 to RD060. RD054 is unused on purpose: a bad code and a bad token both give RD055, so a guessed code learns nothing.

`20261209161226_one_off_reads.sql`: `my_one_offs` gains `host_name`, and `event_people` gains `invited_at`.

The spec's data model has the new tables and fields (Caleb's edit, Dec 9).

## Decisions made along the way

1. **A guest on the web is known by a private guest token** (Caleb, Dec 9, over anonymous sign-in). It is kept in the browser's localStorage and only its hash is stored.
2. **Table names `event_guests` and `event_links`** (Caleb, Dec 9).
3. **Where an answer lives:** a web guest's answer is on their guest row. An account answers in `rsvps`. Claiming moves the answer into `rsvps` with the time it was given.
4. **A claimed guest on a group event** reaches that event alone, and it shows under One-offs in their selector.
5. **The host's Mute and Leave on their one-off** are columns on `events`. The host can leave only once it's over.
6. **Web guests can claim from the bring list,** as the approved web board shows.
7. **Settling money in a one-off** works through an event scope on the money functions. A claimed guest on a group event settles that event's shares the same way, and members' group balances still count them.
8. **Pay links reach a guest only on a one-off.** On a group event, a guest sees no member's Venmo, Cash App or Zelle (access audit).
9. **No answers after the event ends.** The web says "This one's over". Make it a round counts only answers given before the end (access audit).
10. **Photos:** a guest sees the photos of people on the event's guest list only, never of members who didn't answer.
11. **The web sends first names only,** except the guest's own name.
12. **"Open in Rounds" uses `rounds://e/<CODE>?g=<token>`,** because a universal link tapped on its own domain stays in Safari. It shows on phones only.
13. **A link with no token opens the event in the app only for its host.** Only the host can read `event_links`, so a member tapping it gets the web page in the in-app browser. Opening it for members would need a new server function.
14. **A More button on a one-off's Event tab,** beside the bell, where `V2OneOffInside` shows only the bell. Without it the host can't edit, cancel or add a cost. **Caleb:** keep it?
15. **Make it a round** moves the one-off into the new group and keeps web guests on the event, with the link still live. The group name starts empty.
16. **No Do it again for a one-off's guests,** who may have no group.
17. **Mute applies to pushes, not to the audience,** so a muted guest is still in the draw, the reminders and the chat.
18. **Words the boards don't give** (web): "This link has ended", "This link doesn't work", "This one's over", "Too many tries", and the others in the guest function's README. App: the share message, the Leave confirm, and "Couldn't open sharing. Your link is on the Guests tab."
19. **Invite to group loses its Link row and Text it** (Caleb, Dec 9, asked while reviewing this sprint). The code with Copy, the QR and Share are enough, so Share stands alone, plum and full width, as before Sprint 13. Share's message still carries the link and the code, and the QR is still drawn from the link. Messages failing to open no longer needs its toast. `MvpCrewInvite` still draws both.
20. **The web invite page read every new code as expired.** Codes have been eight characters since Sprint 16, but `web/join/index.html` still took six only, so every link from the QR, Share or the Link row showed "This invite has expired". It now takes six or eight, as the app does. Pages serves `main`, so the fix reaches roundsapp.net only with a release or a hotfix.
21. **No Settings tab inside a one-off** (Caleb, Dec 12, after walking it on the simulator: the tab felt odd, and moving between it and the profile pages it opened was confusing). As in a group, the profile circle is in each tab's top bar and opens Your profile inside that tab. Mute and Leave this one-off sit at the top of Your profile while you are inside a one-off. The profile already holds Your groups and Settings, so the tab's You rows went with it. `V2OneOffInside` and `V2OneOffSettings` still draw the tab. `AppIcons.tabSettings` and `tabSettingsCurrent` are now unused and wait for `/prune`.

## Names added or changed

- **Tables and server functions:** as under Schema changes, each in `docs/names.json`. The notification kind is `guest_answered`.
- **Edge Function:** `guest`.
- **App routes:** the `/one-off/*` tabs (`AppRoutes.oneOff`, `oneOffEvent`, `oneOffGuests`, `oneOffMoney`, `oneOffNotifications`; `oneOffSettings` was removed with the tab on Dec 12), `AppRoutes.makeRound(eventId)` and `AppRoutes.guestClaiming`.
- **App features and providers:** `lib/features/one_offs/` with `OneOffsRepository`, `myOneOffsProvider`, `eventPeopleProvider` and `oneOffCrewProvider`. Also `EventLinks`, and `moneyScope` / `moneyScopeNow`, which replace `moneyGroupId` / `moneyGroupIdNow`.
- **Icons:** `AppIcons.ticket`, `tabSettings` and `tabSettingsCurrent`.

## Known bugs and rough edges

- **`create_poll` is for groups only.** A one-off can't start as a date poll.
- **The bell (inbox) stays group-scoped** for money rows.
- **The guest page's styles are inline,** because `/e/*` rewrites every path under it. Its two-column breakpoint is a raw 840px, since CSS can't use a token in a media query.
- **The Turnstile site key** is a fill-in placeholder on the page (`TURNSTILE_SITE_KEY`), with Cloudflare's always-pass test key over plain http. The live key and `TURNSTILE_SECRET_KEY` for the function are needed before v2 ships.
- **The string `oneOffMoneyTitle`** is no longer used. It's left for `/prune`.
- **Not tested:** races (two claims at once), a repeating one-off series, the calendar feed with one-offs, `delete_account` for someone with guest rows, and the local-stack Flutter tests. Kong couldn't be pulled in the build container, so those tests need the full stack.

## Done-when checks

| Line | Passed? | How |
| --- | --- | --- |
| A one-off made from "Just a guest list" opens the share sheet with its link | Passed in tests | `sprint17_done_when_test.dart`, `whos_it_for_guests_test.dart`. Phone step 1 |
| On a phone without the app, the link opens the RSVP page; a name and Going saves, and the host sees the guest at once | Passed in tests | `guest_web_test.sql`, the guest function's `handler_test.ts`, the host's Guests tab test. The page in a browser with the function stubbed. Phone step 2 |
| A guest sees a count before answering and names after | Passed in tests | `guest_web_test.sql`, the page's states in Chromium. Phone step 3 |
| The access tests prove a guest reads that event and nothing else | Passed | `one_off_guests_access_test.sql` as all seven people and signed out, and the access audit |
| After the host removes a guest and makes a new link, the old link stops working | Passed in tests | `guest_web_test.sql`, `host_guests_test.dart`. Phone step 5 |
| A guest who installs the app lands on "You're in" with the same answer | Passed in tests | `guest_claim_test.dart`, `claim_guest` in the access tests. Phone step 6 |
| A finished one-off shows as Over, and Leave takes it out of the selector | Passed in tests | `sprint17_done_when_test.dart`. Phone step 7 |
| Make it a round creates a group with the people who came | Passed in tests | `make_round_test.dart`, `make_round` in the access tests. Phone step 8 |
| A script guessing invite links is refused once it passes the limit | Passed in tests | `guest_web_test.sql` (RD052, RD053, another address still works), `handler_test.ts` (429). Phone step 9 |
| The Secret Santa question | Passed in 16.6 | `santa_question_test.dart`, unchanged |

## Checks

- `python3 scripts/check_all.py`: clean.
- `flutter analyze`: no issues.
- **Flutter tests:** the full suite gave 5,507 passed, 25 skipped and 1 failure. The failure was a test file loaded while its string was still being added. That file and the event, one-offs, Who's it for and Done-when folders were run again after the last change: 554 passed. These runs used Flutter 3.50.2; the generated strings file keeps the committed header.
- **Database:** 84 files, 3,483 tests. `db lint` is clean, and `seed_cases.sh --check` passes (24 tests).
- **Deno:** `guest` 53, `send-push` 110, `ics` 29 and `apple-revoke` 18, all passed.
- **Access audit** (`rls-auditor`): two must-fixes, pay links reaching a guest and answers after the end. Two should-fixes: photos of members who didn't answer, and a link-code oracle. All four are fixed and tested.
- **`/design-check`:** no must-fix. Five should-fixes, all fixed: the Share key, the share failure toast, Do it again for guests, and one-line selector rows with a size test.

## Where the next sprint picks up

1. Caleb's phone steps for 17 (`docs/sprints/sprint-17-phone-steps.md`), with 16.6's and 16.7's.
2. Caleb's answer on decision 14, the More button.
3. Sprint 18 · The website: make an event from roundsapp.net. It builds on the guest page and the `guest` function.
