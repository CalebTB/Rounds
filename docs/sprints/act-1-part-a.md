# Act from a notification piece 1 · Part A · The server

Built Dec 25, 2026 on `act-1/server`, from the approved `docs/sprints/act-plan.md` (approved by Caleb on Dec 25, 2026), piece `act-1`, Part A. Cut from `dev` at `434dc8b`. Pull request 170 into `dev`: "Act 1 · Part A: the server".

The close folds this note into `docs/sprints/act-1.md`.

## What was built

The server side of Builds 1, 2, 5 and 6. No screen, no words, and nothing under `lib/`, `ios/` or `android/`.

- **The plan as it stands after `act-0`**, unchanged, as the branch's first commit: Decided 7 to 11 and the files each part owns.
- **The answer function** (Builds 1, 2 and 5): `answer_from_push`, in the migration below. One call for every button. It saves the answer exactly as the app does and says what became of it, so a button on an old notification is harmless.
- **Buttons on the push** (Builds 1 and 2), in `supabase/functions/send-push/` (`buttons.ts`): a new plan (`event_new`), a nudge to answer (`rsvp_nudge`, and an `event_nudge` that asks for an answer) and a crew chat's "who's free" (`crew_message` with a headcount card).
- **Only to phones on 2.0 or later** (Builds 6): `app_config`'s `push_buttons_min_app_version`, "2.0.0". Every other phone is sent exactly what it was sent before.
- **Tests:** `supabase/tests/answer_from_push_test.sql` (93 checks) and the function's own (32 new, 196 in all).

Every file this part touched outside its own new ones:

| File | Why |
| --- | --- |
| `docs/sprints/act-plan.md` | The plan after `act-0`, unchanged from the coordinator's copy |
| `docs/names.json` | `answer_from_push` |
| `docs/spec/v1-feature-spec.md` | `app_config` gains `push_buttons_min_app_version` (Caleb's yes, Dec 25, 9:14 PM Central) |
| `supabase/functions/send-push/` | `chat.ts`, `fcm_message.ts`, `postgrest_store.ts`, `send_pending.ts`, `store.ts`, `types.ts`, `words.ts`, `README.md`, the test fakes and three test files |

## What was left out, and why

- **Everything on the phone:** the buttons themselves, the confirmation, the "that didn't go through" notification and their words (Parts B and C, and the Join for the strings).
- **Builds 3 and 4** are the phones'. The server gives them what they need: an outcome for every press, and the plan's name and time in the push.
- **A token in the push.** Decided 9: the phone answers with the person's own sign-in.
- **Reply and heart** (`act-2`).
- **A real push.** Staging has no push secrets (Decided 11), so nothing here has been sent to a phone. The message is tested as the exact JSON handed to Firebase.

## Schema changes

`supabase/migrations/20261226030000_answer_from_push.sql`: the function `answer_from_push(answer, sent_to, event_id, headcount_id)` and the `app_config` key `push_buttons_min_app_version` ("2.0.0"). No table, column, policy, trigger or error code. The next free code is still RD105.

## Decisions made along the way

All are defaults, waiting on Caleb.

- **A1: the answer function is a SQL function, not a new server function to deploy.** The phone posts to it with the person's sign-in, the way the app's own calls go. It runs as the caller, so every access rule already there applies and it can do nothing the app can't. Nothing new for Caleb to deploy or set.
- **A2: a nudge that asks for an answer and a payment gets the buttons too.** Its words end "Are you going?". The other choice was to leave it plain so the share isn't lost when the confirmation replaces it; the bell and the event still show the share.
- **A3: a press answers only for the person the notification was sent to.** The push says who that is (`user_id`), and the function saves nothing when someone else is signed in. Without it, a notification left on a phone after switching accounts would answer as the new person. This matters most for "Sign in as" on one phone.
- **A4: pressing the answer you already gave is "saved"** and writes nothing.
- **A5: a date poll still picking its day** refuses the press like the app does (it can't happen from a real button, which is only on a plan with a day).
- **A6: "gone" is one answer for everything the person can no longer reach,** with no name: left the group or the plan, taken out of its circle, blocked whoever asked, a locked crew chat, or no such plan. It never says which.
- **A7: a headcount that became a plan answers "closed" with the plan's id,** so a tap can open the plan (from the boards thread; the boards aren't approved yet).
- **A8: a closed headcount is pushed without buttons.** A cancelled or past plan's push still has them; the press says so.
- **A9: with the version setting missing or unreadable, nobody gets buttons.**
- **A10: the plan's time goes in the push** (`when`), written for that phone's clock, because the draft confirmation words use it and the phone shouldn't have to format it.
- **A11: the function also takes Maybe for a headcount,** because the table does. No button sends it.

## Names added or changed

Server function `answer_from_push`, in `docs/names.json`. `app_config` key `push_buttons_min_app_version`. The buttons' names, shared by the server and both phones: `answer_plan` and `answer_headcount`.

## For the other parts

### What a push with buttons looks like

A phone on 2.0 or later gets these keys in the push's data. Every value is a string.

| Key | Value |
| --- | --- |
| `buttons` | `answer_plan` (Going, Maybe, Can't) or `answer_headcount` (I'm in, Can't) |
| `user_id` | Who the push was sent to. Send it back as `sent_to` |
| `event_id` | The plan. Only with `answer_plan` |
| `headcount_id` | The headcount. Only with `answer_headcount` |
| `subject` | The plan's name, or the headcount's question |
| `when` | The plan's start as the push writes it for this phone ("Sat, Nov 28 · 9 PM", or "Sat, Nov 28"). Only with `answer_plan`, and missing when the push doesn't know the time (an `event_nudge`) |
| `kind`, `notification_id`, `group_id` | As today. `kind` is `event_new`, `rsvp_nudge`, `event_nudge` or `crew_message` |

- **iPhone (B):** the push is the same notification as today with `aps.category` set to the `buttons` value. Register two categories with exactly those names. The data keys arrive in `userInfo` beside `aps`.
- **Android (C):** the push is data alone, with no notification, at high priority. Its words are two more data keys, `title` and `body`. Firebase draws nothing; the app has to, closed or not. Use `notification_id` to tell one from another. A `crew_message` row sends one push per message, so several headcounts can share a `notification_id`: tell those apart by `headcount_id`.
- A push without `buttons` is exactly as it was, on both phones.

### What a press sends

`POST <SUPABASE_URL>/rest/v1/rpc/answer_from_push`, with the headers the app's own calls carry: `apikey` (the app's publishable key), `Authorization: Bearer <the person's access token>`, `Content-Type: application/json`.

| Button | Body |
| --- | --- |
| Going, Maybe, Can't | `{"answer": "going"}`, `"maybe"` or `"no"`, with `"sent_to": <user_id>` and `"event_id": <event_id>` |
| I'm in, Can't | `{"answer": "in"}` or `"out"`, with `"sent_to": <user_id>` and `"headcount_id": <headcount_id>` |

### What comes back

Status 200 and one object. A key is there only when it has a value.

| `outcome` | Means | Also |
| --- | --- | --- |
| `saved` | The answer is saved, as if made in the app | `answer`, `title` |
| `cancelled` | The plan was cancelled. Nothing changed | `title` |
| `past` | The plan is over. Nothing changed | `title` |
| `closed` | The headcount is closed. Nothing changed | `title` (its question), and `event_id` when it became a plan |
| `gone` | It isn't there, or the person no longer reaches it. Nothing changed | |
| `other_account` | The notification was sent to someone else. Nothing changed | |

Anything that isn't 200 means the answer didn't go through. A 401 is a stale sign-in: refresh once, as `act-0` did, and send it again. No sign-in on the phone at all is the phone's to say. An outcome the phone doesn't know should be shown as "didn't go through".

### If the iPhone draws the opened notification itself

Caleb chose buttons that go across on the iPhone (Dec 25, in the boards thread), which means Rounds draws the opened notification with Apple's custom notification content instead of the system's list of buttons. Nothing on the server changes for it, and Decided 9 stands: the answer is still sent with the person's own sign-in.

- **The push is the same.** `aps.category` is still `answer_plan` or `answer_headcount`: those are the two names the drawn notification has to be registered for. Everything it needs to draw is in `userInfo`: `subject`, `when`, `buttons`, and the ids.
- **The press is the same call,** with the same headers, the same body and the same outcomes as above. The server can't tell, and doesn't care, whether the app or the piece that draws the notification sent it.
- **That piece is its own program, not the app.** A press there doesn't start the app, so nothing in the app can send the answer for it. It needs three things of its own: the Supabase address, the app's publishable key, and the person's sign-in. `act-0` read the sign-in from the app's own Keychain item, inside the app. A separate program can only read that item once the two are set up to share it. That is Part B's to build, and it has to be proven on a real phone, locked and after a restart, as `act-0` did for the app.
- **A stale sign-in is the part to get right.** The piece has to refresh it once and write the new sign-in back to the same Keychain item before it does anything else, so the app finds it the next time it opens. Supabase forgives the app coming back with the sign-in from just before the latest refresh, and nothing older (its sessions guide, "refresh token reuse detection"). A piece that refreshed twice without writing back would sign the person out of Rounds the next time they opened it.
- **If it can't write the sign-in back, it must not refresh.** Then it can answer only while the sign-in it read is still fresh, and otherwise has to say "open Rounds to answer". That would make most presses fail, since the sign-in goes stale about an hour after Rounds was last open, so treat it as a reason to stop and ask, not as a way to ship.
- **Not tried anywhere yet.** `act-0` proved the system's buttons, handled inside the app. Reading and writing the sign-in from a separate program is unproven until Part B tries it on a phone.

### For the Join

- **An Android push with buttons has no notification part,** so with the app open `pushArrivalOf` in `lib/core/pushes/firebase_push_messages.dart` finds no words for the in-app banner. They are in the data as `title` and `body`.
- **A tap on a notification the app drew** doesn't come through `onMessageOpenedApp`. Part C has to hand the tap's data to the Dart side itself, with the same keys `PushTarget` reads.
- **Nothing clears delivered notifications at sign-out today.** A3 makes a leftover button harmless; clearing them would also stop the "sent to someone else" answer from being reached.
- **The version is the only switch.** `dev` is still 1.6.0, so no phone gets buttons until the version becomes 2.0.0. If 2.0.0 were ever built without Parts B and C in it, Android phones on it would be sent pushes for new plans and nudges that nothing draws, and would show nothing. In that case `push_buttons_min_app_version` has to be raised by a migration first.
- **Raising or lowering the version** is one `update` of that `app_config` key in a new migration.

## Known bugs and rough edges

- **A cancel in the same instant as a press** is caught by the answers table's own check and answered `cancelled`. That path can't be reached in a single-connection database test; the check it relies on is tested where it was built.
- **A headcount closed in the same instant** answers `closed` without the plan's id, even if it became a plan.
- **Not runnable here:** `supabase db lint`, the security advisors and the seeds' tests. CI runs them.

## Done-when checks

| Line | Result | How |
| --- | --- | --- |
| Each button works with the app closed and the phone locked, on a real iPhone and a real Android phone | Not this part | Parts B and C, then the close |
| The answer shows for everyone else as if made in the app | Server side passed | `answer_from_push_test.sql`: the same row, read by another member; guests kept or dropped as in the app; counted against the same limit |
| A wrong tap can be changed in the app as today | Passed | `answer_from_push_test.sql` |
| A phone on 1.6 gets the plain notification | Passed | `send_pending_buttons_test.ts`: 1.6 and a phone with no version get the same message as before, byte for byte |
| Builds 5: a cancelled or past plan says so and changes nothing | Passed | `answer_from_push_test.sql`, for someone with no answer and someone with one |

## Phone steps

None for this part alone: nothing reaches a phone until Parts B and C. For the close, on staging with push secrets set: make a plan as one person and check the other's 2.0 phone shows the buttons and a 1.6 phone doesn't; cancel a plan, then press a button on its old notification.

## Checks

- `python3 scripts/check_all.py`: clean (names, references, 2,246 Dart files, release guards, push words, 234 boards, 9 tour stops).
- Database tests, on a scratch Postgres 16 with pgTAP built from every migration (no Docker in this session): 0 of 112 files failed. `answer_from_push_test.sql`: 93 of 93.
- `deno test` in `supabase/functions/send-push`: 196 passed, type-checked; `deno lint` clean.
- `flutter analyze` and the Flutter tests: not run here, no Dart file changed. CI runs them.
- `supabase db lint`, the security advisors and the seeds' tests: not runnable here. CI runs them.
- **Access audit** (`rls-auditor`, Dec 25), on a copy of the built database, as a member, a member outside the plan's circle, one who left, another group's member, someone with no group, someone with no profile, signed out, and a one-off's host and claimed guest: nothing to fix. Nobody wrote an answer that wasn't their own or to something they don't reach; no answer said anything the person couldn't already read; a real id out of reach and a made-up id read the same; cancelled, past and closed changed nothing; `sent_to` is checked before anything is read; the new `app_config` key can't be written from the phone. Not tested by it: two presses at the same instant, PostgREST itself, Realtime, a hosted project.
