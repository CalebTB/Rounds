# send-push

Sends every row of `notifications` with no `pushed_at` to the person's phones, through Firebase Cloud Messaging. The database wakes it: the insert trigger and the every-minute `pg_cron` job call `kick_send_push()`, which posts here through `pg_net` with a shared secret.

Each wake:

1. Claims up to 100 unpushed rows at a time by setting `pushed_at` in one update that only takes rows still unpushed, so two wakes at once never send the same row. A claimed row counts as handled, so a push goes out at most once.
2. Decides each row by one rule (notify-1), in this order:
   1. Does the person still reach it? Someone who has left its group (`group_id`, else the event's), no longer reaches the one-off, or is outside the plan's circle gets nothing.
   2. Is it on the always list (`always.ts`)? Then it is sent. The list is a mention (`chat_mention`, in an event chat or the crew chat), and a change or cancel (`event_changed`, `event_cancelled`) of a plan the person said Going or Maybe to, read from `rsvps` as the push is sent, and the birthday person's own card (`birthday_card`, bday-1), and only for a batch with a change or cancel in it. Can't or no answer keeps the usual rule. A cancelled date poll's voters have no answer, so it is never on the list.
   3. Otherwise it sends nothing when the person has muted that group (`memberships.muted`; a `birthday` row only when every group they share with the birthday person is muted) or the one-off (`event_guest_reach`'s `muted`), turned nudges down for it (`memberships.nudges_off`), or has the push switched off in `notification_prefs` (`event_reminders` for reminders, `rsvp_nudges` for the RSVP, Secret Santa and poll nudges, `chat_messages` for chat, `balance_reminders` for the balance nudge, "paid you back" and a split of the Rounds+ pass).

   The always list doesn't get past the phone's own settings or Focus, blocking (a blocked sender's mention is never written), or the crew chat's app version gate below. How often a mention may break through is the database's: `notify_people` writes a mention already pushed when it would only reach the person through the always list and the same sender mentioned them in the same chat in the last `app_config.mention_breakthrough_minutes` (10). Someone who muted nothing gets every mention. A one-off's mute no longer writes a mention, change or cancel already pushed; send-push decides those.
3. Writes the title and body from the push words, with times in each phone's own zone, and sends one push per phone in `device_tokens`.
   A nudge (`rsvp_nudge`, `event_nudge`, `poll_nudge`, `santa_nudge`, `balance_nudge`) from a group with Rounds+ whose owner picked a voice has it in `data.voice` (plus-2, `voice.ts`): `playful` or `dry` picks the body's key with `Playful` or `Dry` on the end. No voice, or one this build doesn't know, reads as today. The title never changes. The database writes the voice as it writes the row (`voice_nudge`), so a nudge keeps the voice it was sent in, on every app version.
   A `chat_message` row is the bell's one row for a chat, so it sends one push per message in its `data.sending`, which the claim itself fills (the database's `claim_chat_pushes` trigger moves `pending` there). It reads each message's words as it sends, through the SQL function `push_message_texts` (an event chat's or a crew chat's message, or a headcount's or poll's question), cut to 200 characters and 1,000 bytes, whichever comes first, so the push stays under FCM's 4,096 bytes; a message deleted since is skipped. A muted chat's row has nothing in `sending`, so it sends nothing.
   A `chat_reaction` or `chat_mention` row (chat-1) is a push only, which the phone can't read, about the one message in its `data.message_id`: it is sent once, with that message's words read the same way, and not at all when the message has gone. A reaction follows the `chat_messages` switch; a mention is on the always list. The push data adds the `message_id`.
   A `crew_message` row (chat-2) is a `chat_message` row for a group's crew chat: no event, its group in `group_id`, titled with the group's name (`data.group_name`). A pending item with a `card` (`headcount`, or `poll` in either chat) is worded as one ("Priya asked who’s free: …", "Priya started a poll: …"). A crew push, a headcount's, a poll's, and a reaction or mention on a crew message go only to phones whose `device_tokens.app_version` is at or above `app_config.crew_pushes_min_app_version` (`versions.ts`): a 1.5 phone, which never sends its version, gets none of them.
   The birthday plan's pushes (bday-1) are `birthday_heads_up` ("Priya’s birthday is in 2 weeks"), `birthday_last_call` ("Priya’s card goes out tomorrow", with `data.signed_count` of `data.group_size`), `birthday_card` (to the birthday person: their own name in `data.person_name` and the group's in `data.group_name`) and `birthday_today` ("It’s Priya’s birthday", with the card's sentence when `data.sent`, counting `data.note_count`). Each carries `data.plan_id`, which the push data adds so a tap opens the plan (the card's, Home with the envelope up). They go only to phones at or above `app_config.birthday_plan_min_app_version`, a gate of their own; a phone below it gets the card's push worded "… Update Rounds to open it." (`pushBirthdayCardUpdate`) and none of the friends' pushes, since the database still writes the week-ahead `birthday` push for it. The card's push is on the always list; the friends' follow the group's mute, and the birthday person's switch is the database's (it writes no friends' rows with it off).
   An ask for photos (photos-2) is `photo_ask`, titled with the event's name: "Got photos from last night? Add them for everyone." (`pushPhotoAsk`), or "… from yesterday? …" (`pushPhotoAskDay`) unless `data.night`, an event that started at 5 PM or later. Its tap opens the event's chat. It goes only to phones at or above `app_config.photo_ask_min_app_version` (2.0.0), follows `chat_messages`, and someone who muted that chat has none waiting: `post_photo_asks` marks their row pushed as it writes it.
   A split of the Rounds+ pass (`pass_split`, plus-3: "Sam split Rounds+ among 7 of you. Your share is $3.57.", titled with the group's name) goes to everyone in the split but the buyer. Its row has no event: `data` holds `group_name`, `expense_id`, `amount_cents` (the whole charge), `people_count` and `share_cents` (that person's own). The push data adds the `expense_id` and the buyer's `actor_id`, so a tap can open Settle up with them. It goes only to phones at or above `app_config.pass_split_min_app_version` (2.0.0), a gate of its own; a phone below it gets nothing. A split taken back takes its rows with it, so one not yet sent never is.
   Buttons (act-1, `buttons.ts`): a new plan (`event_new`), a nudge to answer (`rsvp_nudge`, and an `event_nudge` whose `asks` has `answer`) and a crew chat's open headcount carry answer buttons, only on a phone whose `device_tokens.app_version` is at or above `app_config.push_buttons_min_app_version` (2.0.0). Who gets the push is decided as above; the buttons only change how such a phone is sent it. Its data adds `buttons` (`answer_plan`: Going, Maybe, Can't; `answer_headcount`: I'm in, Can't), `user_id` (who it was sent to: a press answers only for them), `subject` (the plan's name or the headcount's question), `when` (a plan's start as that phone's push writes it, when the row names one) and a headcount's `headcount_id`. An iPhone's push names the buttons in `aps.category`. An Android phone's goes as data alone, with the words as the data's `title` and `body` and no notification, so the app draws it and its buttons itself. A press calls the SQL function `answer_from_push` as the person signed in on the phone; the push carries nothing that can answer for anyone. A phone below the minimum, or with no version, and every phone while the minimum isn't set, is sent the push as before.
4. Deletes a token that FCM calls `UNREGISTERED`, or `INVALID_ARGUMENT` when FCM says it is the token that isn't valid. The same code for a push FCM can't take keeps the token.

Without `FIREBASE_SERVICE_ACCOUNT` it uses `LogSender`, which logs each push and sends nothing.

## The push words

They live in `lib/l10n/app_en.arb` as the `push*` keys. After changing one, run:

```sh
python3 scripts/export_push_words.py
```

That rewrites `push_words.json`. `python3 scripts/check_all.py` fails while the two differ.

## Turning it on for the live project (Caleb)

Deploying is yours: agents are not allowed to deploy functions.

1. Make one long random secret, for example with `openssl rand -hex 32`. It is used twice below.
2. Set the function's secrets:

   ```sh
   supabase secrets set SEND_PUSH_SECRET=<the secret>
   supabase secrets set FIREBASE_SERVICE_ACCOUNT="$(cat path/to/firebase-service-account.json)"
   ```

   `FIREBASE_SERVICE_ACCOUNT` is the Firebase project's service account key: the JSON file from Firebase console, Project settings, Service accounts, Generate new private key. Never put it in the repo. Until it is set, pushes are only logged.
   The Edge runtime sets `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` itself.
3. Deploy it. `verify_jwt = false` comes from `supabase/config.toml`, because the database calls it without a JWT:

   ```sh
   supabase functions deploy send-push
   ```

4. In the live database's SQL editor, store the two Vault secrets that `kick_send_push()` reads:

   ```sql
   select vault.create_secret('https://<project-ref>.supabase.co/functions/v1/send-push', 'send_push_url');
   select vault.create_secret('<the secret>', 'send_push_secret');
   ```

   Until both exist, the database writes the bell's rows and wakes nothing.

The APNs key goes into Firebase (Project settings, Cloud Messaging, Apple app configuration), not here.

## Trying it locally with LogSender

Starting the local stack with the Edge runtime on downloads its image the first time.

1. Make a local secret and serve the function with it:

   ```sh
   echo "SEND_PUSH_SECRET=$(openssl rand -hex 24)" > supabase/functions/.env.local
   supabase functions serve send-push --env-file supabase/functions/.env.local
   ```

   `.env.local` is for your machine only; don't commit it.
2. Store the Vault secrets in the local database only (never in a migration or `seed.sql`). From inside Docker the function is at `http://host.docker.internal:54321`:

   ```sql
   select vault.create_secret('http://host.docker.internal:54321/functions/v1/send-push', 'send_push_url');
   select vault.create_secret('<the same secret>', 'send_push_secret');
   ```

3. Do something that writes a notification: make an event in a group of two, or nudge someone. The function's log shows each push as `send-push (log only, nothing sent)`, and the rows get a `pushed_at`.
4. Remove the local Vault secrets afterwards:

   ```sql
   delete from vault.secrets where name in ('send_push_url', 'send_push_secret');
   ```

## Tests

```sh
deno test supabase/functions/send-push/
```

`*_test.ts` cover the wording and times, the settings, membership, the always list (`always_test.ts`, `send_pending_always_test.ts`), the birthday plan's pushes (`send_pending_birthday_test.ts`), a split of the pass (`send_pending_pass_split_test.ts`), the nudge voices (`voice_test.ts`), the buttons (`buttons_test.ts`, `send_pending_buttons_test.ts`), the secret check, the sender choice, the FCM message and its errors, the claim, and a chat row's one push per message. `send_pending_fakes.ts` is the in-memory database the sending tests share.
