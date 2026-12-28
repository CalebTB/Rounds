# Photos piece 2 · Part A · The ask in the event chat

Built Dec 27, 2026 on `photos-2/chat-ask`, from the approved `docs/sprints/photos-plan.md` with Amendment 1 (Caleb, Dec 27, 2026), piece `photos-2`, Part A. Cut from the groundwork branch `photos-2/more` at `ccbf898`, with `dev` at `118b2dc` merged in (raised limits, the bordered menus). No pull request: the Join's, "Photos 2 · More from the photos", carries it into `dev`.

The close folds this note into the piece's own note.

## What was built

- **The ask** (`V2ChatPhotoAsk`). At 10 AM on the morning after an event, in the event's own zone, its chat gets one card from Rounds: "Got photos from last night?", with Add photos. Only in a group with Rounds+, only when at least two people were going, once per event. Add photos opens the event's own Add photos sheet, so the photos go to the event and nothing goes in the chat.
- **The count** (`V2ChatPhotoCount`). Once the event has photos the same card says "Photos from last night", how many from whom, the newest four, Add photos and See all. It changes in place while the chat is open and never posts again. Motion 57: the question fades into the count, the row of photos opens, each new photo pops into its spot; Reduce Motion only fades.
- **The push** (one, with the ask): "Got photos from last night? Add them for everyone." It opens the event's chat. There is a row for it in Notifications too.
- **The month.** An event's chat in a group with Rounds+ clears 30 days after the event; a free group's stays at 7. The photos are never touched.
- **The last call** (`V2ChatClearsSoon`). Three days before that, the chat posts "This chat clears on Nov 16", how many photos stay, and asks for the last ones. No push.
- **The line at the top of the chat** counts the 30 days in grey and turns to the countdown's yellow for the last three.

A free group sees none of it, and nothing says Rounds+ to anyone.

Every file this part touched is in its row in the plan, but these:

| File outside the row | Why |
| --- | --- |
| `lib/core/pushes/push_kind.dart`, `push_target.dart`, `chat_on_screen.dart` | A push's kind, where it opens, and no banner over its own chat are decided here, not in `push_taps.dart` |
| `lib/features/chat/event_chat_days.dart` (new) | The one answer to "how long is this chat kept", so the chat, the phone's copy and the past event page agree |
| `lib/features/chat/chat_words.dart`, `chat_notice_row.dart` | The line at the top turns yellow only for the last three days of a month |

## What was left out, and why

- **The goldens, the board shots and `docs/built-boards.json`:** the Join's, as the plan says.
- **The spec's lines** about the 7 days: `docs/spec/` needs Caleb's own yes. See "What the Join and the close need".
- **Photos still uploading** aren't on the card. The Photos page shows them.
- **The tour:** no change.

## Schema changes

One migration, `supabase/migrations/20261227230000_photo_ask.sql`. No new table.

- `app_config`: `plus_chat_keep_days` 30, `photos_ask_hour` 10, `photos_ask_min_going` 2, `photos_last_call_days` 3, `photo_ask_min_app_version` 2.0.0.
- `event_messages`: two new system lines in `data`, `{line: photos_ask, night}` and `{line: photos_last_call, clears_at}`, held to their shape by a check, and at most one of each per event by a unique index. An app that doesn't know them leaves them out.
- `notifications`: the kind `photo_ask`.
- New functions: `event_chat_keep_days` (how long one event's chat is kept) and `post_photo_asks` (posts both cards and writes the pushes), run by cron every 15 minutes. Neither can be called from the app.
- Made again: `clear_old_chats` (each event's own days) and `group_limits` (a new `event_chat` part, with the month and its last-call days).
- `send-push`: the kind's words, its Chat messages switch, and its own version gate.

## Decisions made along the way

All are defaults, waiting on Caleb.

- **A1. "Last night" only when the event started at 5 PM or later;** any other says "yesterday". No board draws "yesterday".
- **A2. The push goes to the people who were Going,** and only they get the row in Notifications. Someone who muted the chat gets the row and no push, and Chat messages switched off stops it.
- **A3. Phones below 2.0.0 get no push,** because their app has no card to open. The gate is its own setting.
- **A4. The last call also needs two people going,** and makes no sound.
- **A5. Cards are posted up to two hours late,** if the server was down, and after that not at all. An ask at 4 PM would read wrongly.
- **A6. When Rounds+ ends,** events already over by then keep their month, so no chat disappears early. No new ask or last call is posted. Cards already there show the photos and See all, without Add photos; an ask with no photos disappears, since nobody could answer it.
- **A7. The cards are nobody's message:** they can't be held, reacted to or replied to.
- **A8. "This chat clears on" names the last day it can be read,** so it agrees with "Chat clears in 3 days" at the top.
- **A9. The count names people as the Photos page does** ("6 photos from Riley and you").
- **A10. See all, or a tap on a photo, opens the event's Photos page, and Back goes to the tab,** not to the chat. Every link from the chat to an event page works this way today; the chat covers the tabs, and the router can't stack a tab's page on top of it.
- **A11. The buttons are the app's pill-shaped ones.** The boards draw them with squarer corners. Past ordinary text sizes they go one under the other.
- **A12. The ask doesn't ring the bell,** it only gives it the dot, as chat messages do. Its row has the camera for a picture.
- **A13. While the group's limits can't be read,** a chat counts the free 7 days, unless the phone remembers the group having Rounds+. Then it says nothing, rather than something wrong.

## Names added or changed

In `docs/names.json`: the functions `event_chat_keep_days` and `post_photo_asks`, and the notification kind `photo_ask`. Strings: `photosAsk…`, `inboxPhotoAsk`, `inboxPhotoAskDay`, `pushPhotoAsk…`, `pushPhotoAskDay…`.

## What the Join and the close need

- **`lib/features/chat/chat_body.dart` is also `search-1` Part C's.** This part changed one read there (the days, from `eventChatDaysProvider`) and its import. The second of the two to merge keeps both. Tried on Dec 27 against pull request 195 (`9d53462`): it clashes in `chat_body.dart` (one block, the notice's days beside search's change), in `app_icons.dart` (the groundwork's star beside search's glass) and in `app_en.arb` with the generated strings (each part's words at the end). Pull request 194 and `dev` at `0ff411a` merge clean.
- **Every phone needs the server first.** The app now expects `event_chat` in what `group_limits` answers, and treats an answer without it as an error. The migration goes out with the release, before the app, as always.
- **Goldens to make:** `V2ChatPhotoAsk`, `V2ChatPhotoCount`, `V2ChatClearsSoon`, light and dark.
- **Goldens to make again, six that this part changes on purpose:** `V2PollCardTwelve`, `V2PollCardTwelveOpen` and `V2PollCardTwelveLarge`, light and dark. They are an event's chat in a group with Rounds+, so the line at the top now says "Chat clears 30 days after the event", as their boards draw it; the goldens still say 7. Nothing else in them changed. List them under "Look changes".
- **`openEventPhotos` in `lib/features/events/event_navigation.dart`** says in its comment that the chat's ask uses it. It can't (A10); the comment wants a word changed.
- **Spec lines to change with Caleb's yes:** the event chat's row and its lifetime ("Deleted 7 days after"), the `event_messages` row, the Scheduling row, and a dated line for the new kind and the two system lines.

## Done-when checks

| Line | Shown by |
| --- | --- |
| The ask posts once per event | `supabase/tests/photo_ask_test.sql`; the unique index |
| Only in Rounds+ groups | The same test: free, lapsed and one-off events get none |
| The chat clears on day 30 | The same test, and `past_event_chat_test.dart`, `chat_copy_clearing_test.dart` on the phone |
| The photos remain | `photo_ask_test.sql`: the photo is there after the clear |

## Phone steps

For the close's list, on a real iPhone and a real Android phone, in a group with Rounds+:

1. The morning after an event two people went to, the push arrives at 10 AM and opens the chat on the card.
2. Add photos from the card: they land on the event, the card turns into the count, and the chat has no new message.
3. On a second phone with the chat open, watch the photo pop into the card.
4. See all opens the event's photos.

## Checks

Run on this branch, Dec 27, 2026, with Flutter 3.50.4:

- Database: all 116 test files on a scratch Postgres; the new `photo_ask_test.sql` has 66 checks. Before this part, 115 files passed.
- `send-push`: `deno test`, 208 passed.
- `python3 scripts/check_all.py`: clean. `flutter analyze`: no issues.
- `flutter test` on `test/core`, `test/l10n`, `test/theme`, `test/docs`, and the features `chat`, `chat_cards`, `chat_plan`, `chat_poll`, `chat_suggest`, `inbox`, `event`, `photos`, `headcount`, `home`, `notify`, `poll_form` and `one_offs`.
- `test/board_shots`: every screen already built still matches its goldens but the six above, which wait for the Join.
- Not run: the rest of the Flutter suite, and `test/local_stack`, which needs the Supabase stack. The full suites run on GitHub with the Join's pull request, since a branch with no pull request gets no CI.
