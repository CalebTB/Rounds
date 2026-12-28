# Rounds v1 feature spec

> Mirror of the claude.ai doc "Friends App — v1 Feature Spec" (revision 46, copied Dec 6, 2026).
> The doc is the source. Don't edit this file by hand: when the doc changes, replace this file with a fresh copy.
>
> Written in October. Its data model, stack and sign-in rows were brought up to date on Dec 6, 2026. Its build order is not current: where it disagrees with the sprint plan or the screen plan, they win.

Oct 25, 2026 · Caleb

## Vision & scope

A private app for one friend group to plan events, remember birthdays, settle up, and run Friendsgiving and Secret Santa without the group chat. v1 is one group, mobile-first, built in Flutter on Supabase. Target: a working build in friends' hands by Friendsgiving (late November 2026), Secret Santa draw working by early December.

The bar for every v1 feature: a friend can join from a link and RSVP to an event in under a minute. Anything that makes that slower waits.

## v1 Core

Nine features ship in v1. Build order follows the table: invites and one event end-to-end first, everything else layers on top of events.

| # | Feature | What it does | Notes |
| --- | --- | --- | --- |
| 1 | Login | One email with a link and a 6-digit code, or Sign in with Apple. No passwords | Friends who hit a signup form bounce |
| 2 | Group & invites | One group. Invite via link/code. Profiles: name, birthday, Venmo / Cash App / Zelle handles | Multiple groups wait for v2 |
| 3 | Events & RSVP | Create, edit, cancel. RSVP yes / no / maybe with +1 count. Location with map link. Recurring (monthly game night) | Cancel is a status, not a delete |
| 4 | Find a date | Dates × people yes/no grid before the event exists; host picks the winner and it becomes the event | Where plans start, not just where they're recorded |
| 5 | Event chat | Flat comment thread per event, no threading or reactions. Deleted 7 days after the event ends (30 in a group with Rounds+), or immediately when the event is cancelled or removed | "Chat clears 7 days after the event", or 30, shown under the thread |
| 6 | Birthdays | Pulled from profiles onto the shared calendar. Month/day required, year optional. Countdown on home screen |  |
| 7 | Reminders | Push notifications: 1 week / 1 day / 2 hours before, configurable. "3 people haven't RSVP'd" nudge to the host. Sunday week-ahead digest |  |
| 8 | Calendar feed | Read-only ICS URL per user so events land in Google / Apple Calendar | One endpoint, big stickiness |
| 9 | Money | Expenses attached to an event, split evenly across "going." Balances tab nets per person: *You owe* / *Owed to you*, pay button deep-links to the other person's Venmo or Cash App with the amount filled; Zelle is copy-to-clipboard. Either side can mark paid; other side gets a push. "Remind" sends a nudge | Even-split-per-event only — no uneven splits, no debt simplification, no dispute flow |

## v1 Stretch

Two small features instead of a full event-template system. Both are deadline-driven and each is a day or two of work once events exist.

| Feature | What it does | Needed by |
| --- | --- | --- |
| Sign-up slots | Host adds a list to any event ("turkey, two sides, dessert, drinks"); members claim one each. Covers Friendsgiving potluck, carpools, "bring a game" | Friendsgiving, late November |
| Secret Santa draw | Host sets a budget and exclusion pairs (couples). Server-side random draw; each person sees only their own assignment. Optional anonymous wish list per person | Early December |

A proper template system (custom event types with their own fields) waits until these two have been used once and you know what people actually want.

## Essentials that aren't features

None of these are exciting; all of them come up in the first week with real users.

- [ ] **Home screen** — next 3 events, next birthday, balance badge. This one screen decides whether the app feels useful
- [ ] **Event changes** — host edits time or cancels → push to everyone who RSVP'd. A cancel deletes the chat and the bring list at once; expenses stay until they are settled
- [ ] **Notification settings** — per-user toggles: event reminders, RSVP nudges, chat replies, balance reminders. Without this the first person who gets five pushes in a day mutes the app
- [ ] **Admin basics** — remove a member, transfer ownership, leave group, delete account
- [ ] **Invite landing page** — tapping the link on a phone without the app opens a web page that explains the app and links to the store / web build
- [ ] **Expense guard** — an event with unpaid shares can't be deleted (block it; don't orphan "$14 for ???" rows)
- [ ] **Name and domain** — pick early; it's in the invite links, the ICS URL, and the push sender

## Later / out of scope for v1

Each of these is reasonable on its own; together they double the build. They wait until v1 has been used for a few events.

| Feature | Why it waits |
| --- | --- |
| Multiple groups / circles | Adds a permissions layer and group-switching UI; start with one group |
| Event templates (custom types with fields) | Slots + Secret Santa cover this year; build the general system once you've seen two real uses |
| Uneven splits, cross-event debt netting, partial payments | This is Splitwise; even-split-per-event covers 90% |
| Photos / event album, "one year ago" | Storage, moderation, and a whole upload flow |
| General polls (restaurant, movie) | Find-a-date is the one poll that matters; generalize later |
| Group chat | Don't compete with iMessage / Discord; event threads only |
| Shared lists, packing lists, trip planning | Slots cover the common case |
| Gift wishlists, group gift chip-in | Nice for birthdays; not needed to ship |

## Key decisions

Locked in planning on 2026-10-25. Revisit only with a reason.

| Decision | Choice | Why |
| --- | --- | --- |
| Platform | Flutter (iOS + Android), Supabase backend. Version 1 ships on iPhone; Android follows after v2 | One codebase, native push, Supabase covers auth / Postgres / realtime / scheduling |
| Groups | One group in v1 | Removes permissions and switching UI |
| Login | Email link or 6-digit code, or Sign in with Apple. No passwords and no phone codes | Lowest friction for friends joining |
| Event chat lifetime | Deleted 7 days after event end (30 in a group with Rounds+), or at once on cancel or removal | Keeps the app light; post-event chatter still has a window |
| Cancel vs delete | Cancel is a status; delete is blocked while unpaid shares exist | Keeps balances intact; the chat and bring list go when an event is cancelled |
| Money model | Even split across "going," per event | Covers 90% without becoming Splitwise |
| Marking paid | Either side can mark; other side gets a push; no confirm/dispute flow | Friends can text each other if it's wrong |
| Payment handles | Venmo + Cash App deep links with amount; Zelle copy-to-clipboard | Zelle has no public link scheme |
| Secret Santa | Server-side draw; row-level security so you only read your own assignment | Secrecy can't be enforced client-side |
| Birthdays | Month/day required, year optional | Some people won't share age |
| Time zones | Every time shows in the phone's own time zone, on events and on poll days. An event made for 8 PM Central reads 9 PM for a friend on Eastern time. A day with no time reads as the same date for everyone. | Friends in different zones each see their own local time (decided Nov 26) |
| Deleted accounts | The scrubbed profile keeps the first name on shares that stay on the books | "You owe Sam $12" still reads after Sam deletes the account (decided Nov 26) |

## Data model

Twenty-nine tables in Postgres, all with row-level security keyed on group membership. Every timestamp is `timestamptz`. Times are stored as exact moments and each phone shows them in its own time zone. The group is one row in v1, but every table reaches a `group_id`, directly or through its event, so v2 doesn't need a migration.

Updated Nov 26, 2026 to match the approved screens. Nine tables are new: `group_invites`, `blocks`, `reports`, `event_chat_state`, `nudges`, `notifications`, `ss_participants`, `ss_wishes` and `app_config`. A date poll is now an event with status `polling`, so the separate `date_polls` table is gone.

Updated Dec 6, 2026 to match what was built. Three tables were added to slow down guessing and bots: `invite_code_attempts`, `invite_preview_misses` and `rate_counts`. Two columns were added that the table doesn't list: `data` on `event_messages`, and `resolution` on `reports` (dismissed, or member removed). The migrations in `supabase/migrations/` are the exact record.

Updated Dec 13, 2026 for Chat piece 1 (`docs/sprints/chat-1-plan.md`): `message_reactions` is new, and `event_messages` gains `reply_to_id?` and, in `data`, `reply_to` (kept after the original is deleted) and `mentions`.

Updated Dec 13, 2026 for Chat piece 2 (`docs/sprints/chat-2-plan.md`): the crew chat's tables (`group_messages`, `group_message_reactions`, `group_chat_state`), the headcount's (`headcounts`, `headcount_answers`) and the chat poll's (`chat_polls`, `chat_poll_choices`, `chat_poll_votes`) are new, and `device_tokens` gains `app_version?`.

Updated Dec 15, 2026 for Nudges piece 1 (`docs/sprints/nudges-1-plan.md`): `events` gains the host's automatic nudge settings (`auto_nudge_answers`, `auto_nudge_payments`, `auto_nudge_bring`, `auto_nudge_every_days`), `memberships` gains `nudges_off`, `nudges` gains the `bring` kind and `via` (one / all / auto), `notifications` gains the `event_nudge` kind, and `app_config` gains `auto_nudge_max_count` and `auto_nudge_hour`.

Updated Dec 16, 2026 for Notifications piece 1 (`docs/sprints/notify-1-plan.md`): `app_config` gains `mention_breakthrough_minutes`. No new table or column.

Updated Dec 18, 2026 for Birthday piece 1 (`docs/sprints/bday-1-plan.md`, Caleb's edit): `birthday_plans` and `birthday_card_notes` are new; `notifications` gains the kinds `birthday_heads_up`, `birthday_last_call`, `birthday_card` and `birthday_today`; the crew chat's `group_messages` gains the system line `birthday_today`; and `app_config` gains `birthday_plan_days`, `birthday_plan_after_days`, `birthday_note_max_length` and `birthday_plan_min_app_version`.

Updated Dec 18, 2026 for Birthday piece 2 (`docs/sprints/bday-2-plan.md`, Caleb's edit): `wishlist_items` and `wishlist_claims` are new. No `app_config` key: the wishlist takes Secret Santa's wish link limits.

Updated Dec 18, 2026 for Birthday piece 3 (`docs/sprints/bday-3-plan.md`, Caleb's edit): `birthday_chip_ins` and `birthday_chip_in_shares` are new. No new `app_config` key: the chip-in uses `event_title_max_length`, `pay_link_max_length` and `expense_amount_max_cents`.

Updated Dec 25, 2026 for Rounds+ piece 1 (`docs/sprints/plus-plan.md`, Caleb's edit): `group_passes` and `pass_tokens` are new, and `app_config` gains `plus_slots` and `plus_test_switch`.

Updated Dec 25, 2026 for Photos piece 1 (`docs/sprints/photos-plan.md`, Caleb's edit): `event_photos` and `event_photo_trash` are new, `reports` gains `photo_id` and `photo_group_id`, and `app_config` gains `event_photos_max_count`, `event_photos_uploading_max_count` and `rate_photos_max_count`.

Updated Dec 27, 2026 for Rounds+ piece 3 (`docs/sprints/plus-plan.md`, Caleb's edit): `pass_charges` is new, and `expenses` gains `group_id` and `pass_charge_id`, with `event_id` now optional. No new `app_config` key.

Updated Dec 27, 2026 for Photos piece 2 (`docs/sprints/photos-plan.md`, Caleb's yes on a card): `event_photos` gains `for_cover` and `free`, for event covers in every group. No new table or `app_config` key.

Updated Dec 28, 2026 for Photos piece 2 (`docs/sprints/photos-plan.md`, Caleb's yes on a card): an event's chat is kept 30 days in a group with Rounds+, and 7 in any other. No new table.

Updated Dec 27, 2026 for Rounds+ piece 2 (`docs/sprints/plus-plan.md`, amendment 2, Caleb's edit): `group_nudge_voices` is new. No new `app_config` key.

Updated Dec 27, 2026 for Rounds+ piece 1 (`docs/sprints/plus-1-nine-groups.md`, Caleb's edit): `app_config`'s `plus_slots` is 9, where it was 3. No new table, column or key.

Updated Dec 25, 2026 for Search piece 1 (`docs/sprints/limits-search-plan.md`, Caleb's edit): `app_config` gains `search_results_max_count` and `search_query_max_length`. No new table or column: search is one server function, `search_group`, over the tables already here.

Updated Dec 25, 2026 for the raised limits (`limits-1` Part A, Caleb's edit): `app_config` gains `plus_wish_links_max_count`, `plus_poll_choices_max_count`, `plus_poll_max_days`, `crew_chat_lapse_days` and `crew_chat_warn_days`; a reaction can be any emoji with Rounds+; and the crew chat is kept with Rounds+ and locks when it ends. No new table or column.

Updated Dec 25, 2026 for Act from a notification piece 1 (`docs/sprints/act-plan.md`, Caleb's edit): `app_config` gains `push_buttons_min_app_version`. No new table or column.

Updated Dec 27, 2026 for Places piece 1 (`docs/sprints/places-plan.md`, amendment 1, Caleb's edit): `app_config` gains `rate_place_searches_max_count`. No new table or column: address search is one check in the database, `allow_place_search`, and the server function `place-search`, which asks Geoapify. Nothing searched is stored.

Updated Dec 27, 2026 for Rounds+ piece 3, the split's notice (`docs/sprints/plus-plan.md`, amendment 2, Caleb's edit): `notifications` gains the kind `pass_split`, `pass_charges` gains `ask_declined_at`, and `app_config` gains `pass_split_min_app_version`.

Updated Dec 27, 2026 for Themes piece 1 (`docs/sprints/themes-plan.md`, Caleb's edit): `group_themes` is new. No new `app_config` key.

| Table | Key columns | Notes |
| --- | --- | --- |
| `profiles` | `id` (= auth user), `display_name`, `birth_month?`, `birth_day?`, `birth_year?`, `birthday_reminders`, `venmo?`, `cashapp?`, `zelle?`, `avatar_url?`, `ics_token`, `ics_birthdays`, `inbox_seen_at?`, `deleted_at?` | One row per auth user. A birthday is a month and a day with no time zone; each phone counts down to it on its own calendar. The month and day are set together or both empty: a host who signs up on the website gives a name only, is left out of birthday lists and the calendar feed until they give one, and the app asks for it at their first sign-in (Sprint 18). `ics_token` is the private calendar link and can be replaced. `inbox_seen_at` splits the bell's list into New and Earlier. Deleting the account scrubs the row down to the first name and `deleted_at`, so old balances still read. |
| `groups` | `id`, `name`, `owner_id`, `photo_url?` | One row in v1 |
| `memberships` | `group_id`, `user_id`, `role` (owner / member), `joined_at`, `left_at?`, `nudges_off` | RLS anchor: every other table checks for a row with no `left_at`. Leaving or being removed sets `left_at`, so shares still point at a person. `nudges_off` (Nudges piece 1) is the person's own "Nudges from this group" switch: nudges to them still count, but write no bell row and send no push. Only they read it, through `my_groups`, and only `set_group_nudges_off` changes it. |
| `group_invites` | `id`, `group_id`, `code`, `created_by`, `expires_at`, `revoked_at?` | One live invite per group. The link and the QR carry the same `code`. Good for 7 days; "Make a new link" revokes the old one. |
| `invite_code_attempts` | `id`, `user_id`, `attempted_at` | One row per wrong invite code. Nobody reads or writes it but `join_group`. After 10 misses in an hour, joining is refused until the oldest ages out. |
| `invite_preview_misses` | `id`, `address_hash`, `missed_at` | One row per invite-link lookup with an unknown code, keyed on a sha256 of the caller's network address. Nobody reads or writes it but `invite_preview`. After 10 misses from one address, or 200 from all, in an hour, every preview is refused until the oldest ages out. |
| `blocks` | `blocker_id`, `blocked_id`, `created_at` | Hides the blocked person's chat messages from the blocker only. Readable by the blocker alone. |
| `reports` | `id`, `reporter_id`, `reported_user_id`, `message_id?`, `message_body?`, `photo_id?`, `photo_group_id?`, `created_at`, `resolved_at?` | A reported message, member or event photo. A photo's report keeps the photo's file name in `message_body` and its group, not a copy of the photo. Keeps a copy of the message text, because chat is deleted after 7 days (30 with Rounds+). Read by the Rounds team only; a reporter can see which messages they reported, so those stay hidden. |
| `events` | `id`, `group_id?`, `circle_id?`,`creator_id`, `guests_on`, `host_muted`, `host_left_at?`, `title`, `note?`, `status` (polling / scheduled / cancelled), `starts_at?`, `starts_on?`, `ends_at?`, `time_zone`, `place_name?`, `address?`, `repeat_unit?`, `repeat_every?`, `series_id?`, `bring_list_on`, `cancelled_at?`, `cost_per_head_cents?`, `split_offer_closed_at?`, `auto_nudge_answers`, `auto_nudge_payments`, `auto_nudge_bring`, `auto_nudge_every_days` | No drafts. An event with a time stores the exact moment in `starts_at`, and every phone shows it in its own time zone. An event with a day and no time stores the date in `starts_on`, which reads the same for everyone. Both are empty while a date poll is open. `time_zone` is the zone of the phone that made the event; only the server uses it, to end the event's day (`ends_at`) and to keep a repeat at the same clock time across daylight saving. `ends_a``t` drives chat cleanup and when a repeat's next event is made. Can't be deleted while it has unpaid shares. A one-off (Sprint 17) has no group: its host and the guests who claimed their answer in the app see it, and `guests_on` is always true. `guests_on` on a group event lets guests answer by link. `host_muted` and `host_left_at` are the one-off host's Mute and Leave. `cost_per_head_cents` is the host's estimate per person (money-1), in integer cents: read with the event, set only by the host, never a cost. `split_offer_closed_at` is when the host's split offer closed: split, Not this time, or a cost added; only the server writes it. The `auto_nudge_*` columns are the host's automatic nudges (Nudges piece 1): all off by default, every 2 days (1, 2 or 7), set only through `set_auto_nudges`. |
| `circles` | `id`, `group_id`, `name`, `creator_id`, `created_at`, `deleted_at?` | A smaller set of people inside one group (Sprint 16.5). Read only by the people in it. Its creator edits or deletes it; deleting sets `deleted_at` and keeps its events, still seen only by its people. When the creator leaves the group, the person in it longest becomes creator. |
| `event_links` | `id`, `event_id`, `code`, `created_by`, `created_at`, `ended_at?` | An event's invite link for guests (Sprint 17). Eight characters, from the invite code's alphabet. At most one live link per event; making a new one ends the old. Read only by the host. |
| `event_guests` | `id`, `event_id`, `name`, `answer?` (going / maybe / no), `plus_ones`, `token_hash?`, `user_id?`, `link_id?`, `muted`, `left_at?`, `proven_email?`, `created_at`, `updated_at` | Someone outside the group on one event (Sprint 17). A web guest has a name, an answer and the SHA-256 of a private token kept in their browser; nobody can read the hash. Once they claim it from the app, `user_id` is set, the answer moves to `rsvps` and the token is cleared. `proven_email` is the email a web guest proved on the page with a code (Sprint 18), kept until the row is claimed or the event is deleted; the host never reads it. Read by anyone who can see the event. Written only by server functions. |
| `email_codes` | `id`, `purpose` (guest / account), `guest_id?`, `user_id?`, `email_hash`, `code_hash`, `tries`, `expires_at`, `created_at` | A 6-digit code emailed to prove an address (Sprint 18): for a web guest's row, or for a signed-in account claiming web answers. One live code per guest row or account, kept as hashes only. Nobody reads it from the app; only server functions. |
| `circle_members` | `circle_id`, `user_id`, `added_at` | Who's in a circle; the creator always is. An event with `events.circle_id` set is seen only by these people, and its costs can only be split among them. Leaving the group removes the rows. |
| `rsvps` | `event_id`, `user_id`, `response` (going / maybe / no), `plus_ones` (0 to 5), `updated_at` | Unique on (event, user). No row means no reply yet. |
| `date_poll_options` | `id`, `event_id`, `starts_at?`, `starts_on?` | 2 to 5 per polling event. Each option is the offered day joined with the poll's one time and stored as an exact moment, so a friend in another time zone votes on their own local time. A poll with no time stores plain dates in `starts_on`. The cap is `poll_max_days` in `app_config`, checked by a trigger. The place and note sit on the event. |
| `date_poll_votes` | `option_id`, `user_id`, `available`, `updated_at` | Unique on (option, user). |
| `event_messages` | `id`, `event_id`, `user_id?`, `kind` (text / system), `body`, `client_id`, `reply_to_id?`, `created_at` | System lines have no user. `client_id` comes from the phone, so a retried send can't post twice. Cron deletes messages 7 days after `ends_at`, or 30 when the group has Rounds+ or still had it when the event ended; cancelling the event deletes them at once. |
| `event_chat_state` | `event_id`, `user_id`, `muted`, `last_read_at?` | One row per person per chat: the mute bell, and where the "New" line starts. |
| `message_reactions` | `message_id`, `event_id`, `user_id`, `reaction` (like / love / dislike / haha / wow / question), `created_at` | One reaction per person per text message (Chat piece 1). Where the event's group has Rounds+, `reaction` can also be any one emoji, which stays if Rounds+ ends. Read by whoever can read the message, less people they blocked. Written only by server functions; goes with its message. |
| `group_messages` | `id`, `group_id`, `user_id?`, `kind` (text / system / headcount / poll / event), `body`, `client_id`, `reply_to_id?`, `data`, `created_at` | The crew chat (Chat piece 2): one per group, read by its active members less people they blocked. Written only by server functions. A message is cleared `crew_chat_keep_days` (365) after it was sent; deleting the group takes them all. With Rounds+ nothing is cleared. Once it ends, messages older than that are locked, open again if Rounds+ comes back, and are cleared after `crew_chat_lapse_days` (60), with a grey line in the chat at least `crew_chat_warn_days` (14) before. |
| `group_message_reactions` | `id`, `message_id`, `group_id`, `user_id`, `reaction`, `created_at` | As `message_reactions`, for crew messages, with its own `id` so a live delete names no person or message. |
| `group_chat_state` | `group_id`, `user_id`, `muted`, `last_read_at?` | One row per person per crew chat: its bell, and where the "New" line starts. |
| `headcounts` | `id`, `message_id`, `group_id`, `asker_id`, `question`, `day?`, `closed_at?`, `event_id?` | "Ask who's free" in a crew chat. Goes with its message; the event it became stays. |
| `headcount_answers` | `id`, `headcount_id`, `group_id`, `user_id`, `answer` (in / maybe / out), `updated_at` | One per person per headcount. `group_id` is a copy, so the phone hears its chat's answers live. |
| `chat_polls` | `id`, `event_message_id?`, `group_message_id?`, `event_id?`, `group_id?`, `asker_id`, `question`, `many`, `closed_at?` | A poll in an event chat or a crew chat (exactly one of the two messages). Not Find a date's date poll. Goes with its message. |
| `chat_poll_choices` | `id`, `poll_id`, `position`, `label` | 2 to 6 per poll, in order. |
| `chat_poll_votes` | `id`, `choice_id`, `poll_id`, `event_id?`, `group_id?`, `user_id`, `created_at` | One row per person per choice picked; one per poll when it isn't `many`. |
| `expenses` | `id`, `event_id?`, `group_id?`, `pass_charge_id?`, `payer_id`, `amount_cents`, `note`, `created_at` | Integer cents, never float. A cost is an event's (`event_id`) or a group's own (`group_id`), never both. Whoever adds an event's cost is the payer, and can change or delete it until someone pays a share. A group's own cost is one charge of its Rounds+ pass shared out (`pass_charge_id`, one cost per charge): made only by the pass's buyer with `split_pass_cost`, for what Apple charged, and taken back with `unsplit_pass_cost` while nobody else has paid. Its shares are paid back and marked paid like any share, and never unlock anything. |
| `expense_shares` | `expense_id`, `user_id`, `amount_cents`, `paid_at?`, `marked_by?` | One row per person who is in, the payer included; the payer's row is born paid and carries any leftover cent. Balances = unpaid rows grouped by the other person. Nothing is netted. |
| `nudges` | `id`, `from_user`, `to_user`, `kind` (balance / rsvp / poll / bring), `event_id?`, `via` (one / all / auto), `sent_at` | Once every 24 hours at most for the same pair, kind and event; the server refuses a second. `via` says how it was sent: one person, the host's Nudge all (once a day per host and event), or an automatic nudge (at most `auto_nudge_max_count` per person, kind and event). |
| `reminders` | `id`, `event_id`, `user_id`, `send_at`, `kind`, `sent_at?` | Scheduler scans `send_at <= now() AND sent_at IS NULL`. Rebuilt when the event's time or the person's lead times change. |
| `notifications` | `id`, `user_id`, `kind`, `event_id?`, `actor_id?`, `data`, `created_at`, `pushed_at?` | The list behind the bell. Every push writes its row here first, so the list fills even with pushes off. Rows hold exact moments, not written-out times; the phone formats them in its own zone. |
| `notification_prefs` | `user_id`, `event_reminders`, `rsvp_nudges`, `chat_messages`, `balance_reminders`, `lead_times[]` | All on by default. Lead times: 1 week, 1 day, 2 hours. |
| `device_tokens` | `user_id`, `token`, `platform`, `time_zone`, `app_version?`, `updated_at` | FCM tokens for push. `time_zone` is that phone's current zone, refreshed whenever the app opens, so a time written in a push matches the phone it lands on. |
| `slots` | `id`, `event_id`, `label`, `added_by`, `claimed_by?`, `claimed_by_guest?`, `claimed_at?` | The bring list. Anyone in the group adds. One claim per person per event. The adder can remove an unclaimed item; the host can remove any. Cancelling the event deletes the list. A guest on the web can claim one thing (Sprint 17); a thing is held by one person or one guest. |
| `secret_santa` | `event_id`, `budget_cents`, `drawn_at?` | One row per event that has it switched on. |
| `ss_participants` | `event_id`, `user_id`, `joined`, `answered_at` | "I'm in" or "Not this year", separate from the RSVP. Locked at the draw. |
| `ss_exclusions` | `event_id`, `a`, `b` | Pairs who can't draw each other. |
| `ss_assignments` | `event_id`, `giver`, `receiver` | Written only by the draw, a `SECURITY DEFINER` function. RLS: a giver reads their own row and nobody else can, the host included. |
| `ss_wishes` | `event_id`, `user_id`, `note?`, `links` (each a URL and an optional name) | Readable by its owner and, after the draw, by their Santa only. |
| `birthday_plans` | `id`, `group_id`, `person_id`, `birthday`, `time_zone`, `opens_at`, `sends_at`, `closes_at`, `sent_at?`, `opened_at?`, `group_name?`, `created_at` | A group's secret plan for one person's birthday (Birthday piece 1), one per group, person and birthday. The server opens it 14 days ahead (`birthday_plan_days`), in the birthday person's zone at the time (`time_zone`), with the date on their calendar (Feb 29 on Feb 28 in other years). Friends in the group read it until `closes_at`, 7 days after the day (`birthday_plan_after_days`); the birthday person never does. The card goes out at midnight on the day (`sent_at`) when anyone has signed, keeping the group's name as it was (`group_name`); `opened_at` is the birthday person's first opening. Only server functions write it. Leaving the group drops an unsent plan; a changed birthday moves it; a deleted account takes it. |
| `birthday_card_notes` | `id`, `plan_id`, `user_id`, `body`, `created_at`, `updated_at` | One note per person per plan, trimmed, up to `birthday_note_max_length` (200) characters. Friends read them with the plan; the birthday person only on the sent card, less notes from anyone they blocked. Changed until the card goes out; a first note on the day still goes in. Written only by `sign_birthday_card`. A friend who leaves keeps their note; a deleted account's goes with it. |
| `wishlist_items` | `id`, `user_id`, `name?`, `url`, `position`, `created_at`, `updated_at` | One person's wishlist (Birthday piece 2): one list per person for every group, separate from Secret Santa's `ss_wishes`. Up to `wish_links_max_count` (10) links, each an http or https link up to `wish_link_url_max_length` (2000) and an optional name up to `wish_link_name_max_length` (60), as Santa's links are; in the owner's order, newest at the end. The owner reads and writes their own; friends read it only through a birthday plan they see, while it is open and in its 7 days after (`plan_wishlist`). A deleted account takes it. |
| `wishlist_claims` | `plan_id`, `item_id`, `user_id`, `created_at` | A friend's claim on a wish, for one birthday plan: so one group and one birthday, one claim per wish per plan. Friends read through `plan_wishlist` whether a wish is taken, and by whom only when it is their own; the birthday person can never read one. Written only by `claim_wish` and `unclaim_wish`, and undone only by its claimer. Goes with its wish, its plan, a claimer who leaves the group, or a deleted account. |
| `birthday_chip_ins` | `id`, `plan_id`, `organiser_id`, `gift`, `link?`, `target_cents`, `created_at`, `updated_at` | A birthday plan's gift chip-in (Birthday piece 3), one per plan, started by its organiser for one gift with a target above zero. The gift is trimmed, up to `event_title_max_length`; the link up to `pay_link_max_length`; the target up to `expense_amount_max_cents`. Friends who see the plan read it; the birthday person never does. Rounds never moves the money and it is never an expense: it doesn't show on the Money tab or in balances. Only the organiser changes it, or cancels it while nobody else has marked paid. Written only by server functions. Goes with its plan, and with its organiser's deleted account. |
| `birthday_chip_in_shares` | `id`, `chip_in_id`, `user_id`, `amount_cents`, `paid_at`, `updated_at` | One person's part of a chip-in: the amount they chose and marked paid, above zero and up to `expense_amount_max_cents`, so the chip-in's total is what is marked paid. Friends who see the plan read them. Written only by `chip_in` and `undo_chip_in`. A friend who leaves keeps their share; a deleted account's goes with it. |
| `group_passes` | `id`, `group_id`, `buyer_id?`, `environment` (production / sandbox / test), `original_transaction_id?`, `slot?`, `plan` (yearly / monthly), `expires_at`, `grace_until?`, `renews`, `revoked_at?`, `apple_expires_at?`, `apple_signed_at?`, `created_at`, `updated_at` | Rounds+, the pass a group has. One row per Apple subscription and the group it was bought for, or one test pass per group. A group has Rounds+ while a pass isn't refunded (`revoked_at`) and now is before `expires_at`, or before `grace_until`, Apple's grace days. Every paid rule asks the one function `group_has_plus`. Any member can buy. If the buyer leaves or deletes their account the pass runs to the end of the paid period and then lapses. `slot` is which of the buyer's `plus_slots` subscriptions it is: Apple allows one live subscription per subscription group, so each slot is its own. Members read their group's passes, less Apple's ids. Written only by `record_plus_notice`, which the `apple-notices` function calls with what Apple signed, and by the test switch. Goes with its group. |
| `pass_tokens` | `id`, `group_id`, `buyer_id`, `created_at` | The id a phone hands Apple with a purchase, so Apple's notice says which group and which buyer it was for. One per person and group, made by `start_plus_purchase`. Nobody reads it through the API. |
| `pass_charges` | `id`, `pass_id`, `group_id`, `buyer_id?`, `environment` (production / sandbox / test), `transaction_id?`, `plan` (yearly / monthly), `amount_cents`, `currency`, `charged_at`, `period_ends_at`, `refunded_at?`, `signed_at?`, `ask_closed_at?`, `ask_declined_at?`, `created_at` | What Apple charged for one period of a pass: the first purchase and each renewal, one row per transaction of Apple's, to the cent in the currency Apple charged in, or a test charge from the test switch. The amount a buyer can share with the group, and no other. `ask_closed_at` is set once the buyer has been asked whether to split it, so a renewal asks once. `ask_declined_at` is set when the buyer said "Not this time": on a monthly pass, its later monthly charges start with the ask closed. A refund (`refunded_at`) removes the shares nobody has paid. Written only by `record_plus_transaction`, which the `apple-notices` function calls with what Apple signed, and by the test switch. Nobody reads it through the API: the buyer reads theirs through `pass_cost` and `pass_split_asks`. Goes with its pass and its group. |
| `group_nudge_voices` | `group_id`, `voice` (standard / playful / dry), `picked_by?`, `picked_at` | How a Rounds+ group's nudges are worded, one row per group that ever picked. Only the owner picks, through `set_nudge_voice`, and only while the group has Rounds+. The pick is kept when Rounds+ ends and doesn't count until it is back: `nudge_voice` answers the voice that counts now. Each nudge in the group gets the voice in its `notifications.data` as it is written, so it keeps the one it was sent in. Members read their group's; no row reads as standard. Goes with its group. |
| `group_themes` | `group_id`, `theme` (original / ocean / forest / sunset / mono), `picked_by?`, `picked_at` | The look a group's owner picked for it, one row per group and none until the first pick. Members of the group read it and hear it change live; nobody writes it directly. `set_group_theme` sets it, for the owner of a group with Rounds+ only. The pick is kept when Rounds+ ends, and the group shows the original look until it is back. Deleted with the group |
| `event_photos` | `id`, `event_id`, `user_id`, `width`, `height`, `is_cover`, `for_cover`, `free`, `created_at`, `uploaded_at?` | A photo on an event, apart from any chat. The phone makes the id, makes the photo smaller and uploads two files, the photo and a small copy, to the private Storage bucket `event-photos`; `uploaded_at` is null until both are up. Seen, row and files alike, only by active members of the event's group who can open the event, less the people they blocked. Adding needs Rounds+; seeing, saving and removing don't. Removed by its adder, the host or the group's owner. One photo at most is the event's cover (`is_cover`), and the host of an event in any group can add one, with or without Rounds+: `for_cover` marks a photo added to be the cover, which it becomes once it is up, and `free` one added while the group had no Rounds+. A `free` photo that is no longer the cover is deleted, or stays as an ordinary photo if the group has Rounds+ by then. Goes with its event, its group and its adder's account; stays when its adder leaves. |
| `event_photo_trash` | `path`, `clear_after`, `cleared_at?` | The files of photos that are gone: waiting to be deleted from Storage by the server function `clear-photos`, or deleted. A row stays, so a removed photo's id is never used again. The service role only. |
| `app_config` | `key`, `value` | Shared values: the oldest supported app version per platform, `poll_max_days`, the automatic nudges' `auto_nudge_max_count` and `auto_nudge_hour` (the event's local hour they go out), `mention_breakthrough_minutes` (how long after a mention has broken through someone's mute or switch the same sender's next mentions of them in the same chat don't push), and the birthday plan's `birthday_plan_days`, `birthday_plan_after_days`, `birthday_note_max_length` and `birthday_plan_min_app_version` (the first app version that opens its pushes). Rounds+ adds `plus_slots` (how many groups one person can buy a pass for at once, 9) and `plus_test_switch` (true only on staging and the local stack: lets a member set a test pass on their own group, with no purchase). A group with Rounds+ takes `plus_wish_links_max_count` (30), `plus_poll_choices_max_count` (12) and `plus_poll_max_days` (10) in place of the same keys without `plus_`; `crew_chat_lapse_days` (60) and `crew_chat_warn_days` (14) say when a lapsed group's locked crew messages go, and how long before that the chat warns. Search adds `search_results_max_count` (the most results in each of search's lists, 20) and `search_query_max_length` (search cuts a longer query to this, 100). Photos add `event_photos_max_count` (the most photos one event holds, 300), `event_photos_uploading_max_count` (the most one person has uploading to one event, 20) and `rate_photos_max_count` (the most one person starts in an hour, 300). Act from a notification adds `push_buttons_min_app_version` (the first app version whose notifications carry answer buttons, 2.0.0). The split of a pass adds `pass_split_min_app_version` (the first app version sent the push that the Rounds+ pass was split, 2.0.0). Address search adds `rate_place_searches_max_count` (the most address lookups one person makes in an hour, 100). Readable without signing in, so the update screen works. |
| `rate_counts` | `id`, `kind`, `user_id`, `address_hash`, `counted_at` | One row per counted write (messages, events, expenses, devices, reports) by person, and per wrong join_group code by a sha256 of the network address. Since Sprint 17 also per address for guests on the web: wrong event-link codes (guest_misses) and answers (guest_answers). Nobody reads or writes it but check_rate, join_group and the guest functions. |

Profile and group photos live in Supabase Storage; the row holds the URL.

Changes that involve more than one person run in server functions, not from the phone: join a group, make a new invite, pick a poll date, draw names, mark paid and undo, nudge, transfer ownership, leave or remove, and delete account.

## Stack & infrastructure

Flutter talks to Supabase directly for reads and writes (RLS does the authorization). Everything that must be trusted or scheduled runs server-side: a cron job in Postgres wakes an Edge Function, which sends push via Firebase Cloud Messaging.

| Concern | Choice | Notes |
| --- | --- | --- |
| Mobile | Flutter (iOS + Android). `supabase_flutter`, Riverpod for state, `go_router` for routes and deep links, `freezed` for models | No web build in v1; the invite landing page is a static page |
| Auth | Supabase Auth: one email with a link and a 6-digit code, sent through Resend from mail.roundsapp.net, and Sign in with Apple. A Turnstile CAPTCHA guards sign-in | No phone codes, so no SMS provider |
| Database | Supabase Postgres with row-level security on every table, keyed on `memberships` | Migrations live in the repo (`supabase/migrations/`) and apply via the Supabase CLI |
| Realtime | Supabase Realtime on `event_messages` and `rsvps` | Chat and RSVP counts update live |
| Push | Firebase Cloud Messaging for both platforms (APNs via FCM on iOS). Edge Function `send-push` calls the FCM HTTP v1 API with the Firebase service account stored as a Supabase secret | Firebase is used for messaging only; no Firebase database or auth |
| Scheduling | `pg_cron` + `pg_net` in Postgres. Every minute: due `reminders` → `send-push`. Every 15 minutes: delete `event_messages` of events that ended 7 days ago, or 30 with Rounds+. Also built: birthday pushes, the next event of a repeat, and clearing old job runs. The Sunday week-ahead digest was not built | One scheduler, five jobs |
| Deep links | `https://<domain>/join/<code>` and auth redirects via Universal Links (iOS) and App Links (Android) | Needs `apple-app-site-association` and `assetlinks.json` hosted on the domain |
| Calendar feed | Edge Function `ics` serving `/ics/<per-user-token>.ics` | Token is a random string on `profiles`, revocable |
| Secret Santa | `SECURITY DEFINER` SQL function does the draw; RLS lets a giver read only their own row |  |
| Payments | `url_launcher` opens Venmo / Cash App URLs with recipient and amount; Zelle handle copies to clipboard | Payment stays in their apps; nothing is processed here |
| Distribution | The App Store for iPhone, through TestFlight. Android follows after v2 |  |
| CI | GitHub Actions: `flutter analyze`, `flutter test`, migration check on every PR |  |

**As built, Dec 6, 2026**

- The domain is roundsapp.net. Cloudflare Pages serves the repo's `web/` folder from `main`: the home page, the invite page, the sign-in page, terms, help and delete-account. `/ics/*` redirects to the `ics` function.
- Sign-in email goes through Resend on mail.roundsapp.net.
- Three edge functions: `send-push`, `ics` and `apple-revoke`, which revokes Apple's token when an account is deleted.
- Bot defence: a Turnstile CAPTCHA on sign-in, and limits per account and per network address, counted in `rate_counts`.
- Version 1 is for iPhone only. Android is on hold until after v2.
- `main` is the release branch: every merge into it is a new build for users. Work merges into `dev`.
- CI on GitHub Actions runs the repo's own checks, analyze, the tests in eight parts, and the migrations with their access tests.

**Accounts and costs to set up before coding**

| Item | Cost | Why |
| --- | --- | --- |
| Apple Developer Program | $99 / year | Required for iOS push and TestFlight |
| Google Play Console | $25 once | Android distribution |
| Supabase | Free plan, or Pro at $25 / month | Free plan projects pause after a week of low activity ([Supabase docs](https://supabase.com/docs/guides/platform/project-pausing)); a friend group using it weekly should stay active, but Pro removes the risk |
| Firebase project | Free | FCM only |
| Domain | ~$12 / year | Invite links, deep-link files, landing page, ICS URLs |
| SMS provider (Twilio etc.) | Per message | Only if phone OTP is added later |

## Open questions

- [ ] App name and domain. Answered: Rounds, at roundsapp.net
- [ ] Email magic link only for v1, or phone OTP from day one (adds an SMS provider and per-message cost)? Answered: the email link and code, and Sign in with Apple. No phone codes.
- [ ] Chat grace window: 7 days, or shorter (3)? Answered: 7 days. With Rounds+, 30 (Caleb, Dec 25, 2026).
- [ ] Reminder defaults: 1 week / 1 day / 2 hours, or fewer out of the box?
- [ ] Recurring events in v1, or create them by hand for now? Answered: in v1, as Repeats.
- [ ] Who can create events — anyone in the group, or owner only? Answered: anyone in the group.
- [ ] Supabase Free or Pro for launch?
- [ ] Which friends are the first 3 testers for Friendsgiving?
