# For the source docs on claude.ai

What to carry back to the claude.ai docs so they and the repo agree. Part of the hand-off: `/handoff` adds to it, and a line goes once Caleb has made the change and the copy in `docs/plan/` or `docs/spec/` is refreshed.

From Photos piece 2:

- **Spec:** in `docs/spec/v1-feature-spec.md` on Caleb's yes, to copy to the claude.ai spec: the two new `event_photos` columns (Dec 27), and the six lines on how long an event's chat is kept, 30 days with Rounds+ (Dec 28). Not in it yet: the `app_config` keys `plus_chat_keep_days` (30), `photos_ask_hour` (10), `photos_ask_min_going` (2), `photos_last_call_days` (3) and `photo_ask_min_app_version` (2.0.0), the notification kind `photo_ask`, and the two system lines `photos_ask` and `photos_last_call`.
- **Build notes** (`docs/plan/v2-screen-build-notes.md`) have no set for these screens. The behavior is in the part notes: the ask and the last call (A1 to A13), the collage (B1 to B10), covers (C1 to C17).
- **The canvas** Rounds · Photos holds these boards until `/board-shots` runs after 2.0. The app differs from them in the five ways `photos-2-join.md` lists, and `V2FreePastCoverLocked` and the switch on `V2FreePastCover` aren't built (C1).
- **Notion:** updated once this close is merged.

From Search piece 1:

- **Spec:** the two `app_config` keys, `search_results_max_count` (20) and `search_query_max_length` (100), are in `docs/spec/v1-feature-spec.md` (Caleb's yes on Dec 25, Part A); copy them to the claude.ai spec, with `search_group` and its RD105 `plus_only`.
- **Build notes** (`docs/plan/v2-screen-build-notes.md`) have no set for search. The behavior is in the part notes: the page, its states and the place's sheet (B1 to B19), the glass in the crew chat, a found message and the arrow (C1 to C16).
- **The canvas** Rounds · Search holds these boards until `/board-shots` runs after 2.0. Where the app differs from them: the toast's picture (C7), day lines without the weekday (C10), a cancelled event's tile (B9), and "clears 30 days after the event" on `V2SearchFoundEvent`, which is `photos-2`'s.
- **Notion:** done once this close is merged.

From Hidden piece 1:

- **Build notes and spec:** neither describes the locked states, so nothing to take out. If the photos, app icons or themes get their set in the claude.ai build notes, a free group has none of them and no word of it.
- **The canvases:** Rounds · Photos, Rounds · Rounds+ and Rounds Themes lost their locked boards on Dec 27, before this piece merged. `design/` follows for the two boards it had.

From Raised limits piece 1:

- **Spec:** the `app_config`, `message_reactions` and `group_messages` rows are in `docs/spec/v1-feature-spec.md` (Caleb's yes on Dec 25, Part A); copy them to the claude.ai spec, with the ten functions, RD105 `plus_only` and the `chat_clearing` line. The `wishlist_items` row still says up to 10 links.
- **Build notes** (`docs/plan/v2-screen-build-notes.md`) have no set for these screens. The behavior is in the part notes: the seventh spot and the two phones' pickers (B1 to B15), New poll, the poll's card, the wishlist, Find a date, Everyone's answers and the crew chat's lines (C1 to C17).
- **The plan** (`limits-search-plan.md`, committed, so not edited): Builds 7's "Tapping it opens the Buy screen" is Group settings until `plus-1` B; Part B's note about the board's small line under the open spot is gone with Caleb's call.
- **The canvases:** Rounds · Chat, Birthdays and Find a date hold these boards on their Planned pages until `/board-shots` runs after 2.0. Where the app differs from them: a single emoji's badge has no "1" (B4), Who reacted keeps its shipped look (B5), date tiles on the ten-day boards (C11), two totals on `V2DaysTenGrid` (C14), the day lines on `V2CrewChatLocked` read without the weekday, and "clears 30 days after the event" on `V2PollCardTwelve` is `photos-2`'s. The 19 boards that named `on-mint` on a rose avatar name `on-rose` now, here and in `design/` (G10; Caleb's yes, Dec 27).
- **`docs/SOURCES.md`** has the Rounds · Search canvas since the Join. The Rounds · Photos and Rounds · Rounds+ canvases still have no row.
- **Notion:** done by this close. The piece's calls are in 5 Decisions, its open questions in 6 Open questions, and its rows in 3 Features and 7 Sprints read as built.

From Menus piece 1:

- **Design system** (the claude.ai copy of `design/system/`): the Sheet rules and two lines of the system rules changed with Part A (the plan's "The design rules" table), and the Tile grid paragraph, three more lines of the system rules and the Sheet's preview page with the close (`docs/sprints/menus-1.md`, Z2; Caleb's yes, Dec 27). Carry both sets back together. One line the close left as it found it: the system rules say the remove badge on a tile is `raised`, and the app draws it `fill` (`lib/core/widgets/tile/app_link_tile.dart`).
- **Build notes** (`docs/plan/screen-build-notes.md`, set 3, and the v2 notes wherever a picker is described): "the same stack" of tiles is now one bordered list, and the side-by-side boxes' tick sits beside the title, not in the corner. The behavior is unchanged.
- **`design/tokens.json`:** the `outline` note still lists "an action tile in a sheet". Drop the four words when `themes-1/engine`'s change to that file lands.
- **The canvases:** the 19 changed screens' boards are 1.6.0's screenshots and show the old boxes until `/board-shots` runs after 2.0. Motion 19 on the Motion page is the old draw; `MotionTileLook` beside it is the new one.
- **Notion:** done by this close. The piece's calls are in 5 Decisions, its open questions in 6 Open questions, and its rows in 3 Features and 7 Sprints read as built.

From Photos piece 1:

- **Spec:** the rows for `event_photos` and `event_photo_trash`, the two `reports` columns and the three `app_config` keys are in `docs/spec/v1-feature-spec.md` (Caleb's yes on Dec 25, Part A); copy them to the claude.ai spec, with the errors RD100 to RD104 and the `clear-photos` function.
- **Build notes** (`docs/plan/v2-screen-build-notes.md`) have no set for the photo screens. The behavior is in the part notes: the event's two pages and who gets a Photos page (B2 to B5), adding and its states, the open photo (C1 to C21), the album (D1 to D13), locked and lapsed (E1 to E10).
- **The plan** (`photos-plan.md`, committed, so not edited): Builds 3's "say so if one fails" is met on the Photos page only; Decided 12's Group settings stand-in is in place; Done when 7's size is 0.5 MB, from sample pictures.
- **The canvas** Rounds · Photos: the app differs from six boards in small ways (`photos-1-join.md`). Redraw them, or leave them until the boards become the app's screenshots. The boards for `photos-2` are approved on the canvas and not yet in `design/`.
- **Notion:** done by this close. Photos piece 1's calls are in 5 Decisions, its open questions in 6 Open questions, and the Features and Sprints rows read as built. The Rounds+ deep dive stays on the hub until the last 2.0 piece closes.

From the write limits (Dec 24, after the 1.6.0 audit):

- **Spec:** `app_config` gains `rate_event_edits_max_count` (30), `rate_groups_max_count` (10), `rate_links_max_count` (20), `web_guests_per_event_max` (200), `guest_answer_pushes_max_count` (10), `email_codes_target_max_count` (5) and `email_codes_all_max_count` (30); `rate_counts` gains the kinds `event_edits`, `groups`, `links`, `email_codes_target` and `email_codes_all`; RD080 `too_many_guests`. A poll now counts as an event and an RSVP as an answer. `known_time_zone` is new. Other people's photos open by name but don't list.

From the Money nudge fix (Caleb, Dec 24):

- **Build notes, sets 2, 4 and 7:** Nudge on a balance (Money, Home, a member's profile, an expense you paid) sends at once; it no longer opens Owed to you. A tap on the row opens it, or Settle up when you owe. Set 7's "Pay and Nudge on Home and on a member's profile open these screens" is now true of Pay alone.
- **ListRow README:** a balance's row is tappable though it has a button, with no chevron.

From Chat piece 7:

- **The canvas** Rounds · Chat: Motion 52 (`MotionChatLineOpens`, and its copy in `design/motion/`) still draws the glow on a cost's page, which Caleb took out on Dec 22. Redraw it, or leave it until the boards become the app's screenshots.
- **The committed plan** (`chat-7-plan.md`) says the same in Builds 13 and Done when 8. The change lives in `docs/sprints/chat-7.md` (B5).
- **Chat has seven pieces now,** where the deep dive has six.

From Birthday piece 3:

- **Spec:** the rows for `birthday_chip_ins` and `birthday_chip_in_shares` are in `docs/spec/v1-feature-spec.md` (Caleb's edit with the plan, Part A); copy them to the claude.ai spec. The chip-in's link now takes `wish_link_url_max_length` (2,000), not `pay_link_max_length` (Caleb, Dec 23): change it in the `birthday_chip_ins` row and in the "Updated Dec 18" line above the tables.
- **Sprint plan, Sprint 23:** Birthday autopilot is built whole, in three pieces (`bday-1` to `bday-3`, PRs 124 to 130), and ships in 1.6.0.
- **The canvas** Rounds · Birthdays: Motion 33 doesn't draw the pop at the target or the amount on one line (Caleb, Dec 18); `V2BdayChipInNew` is built as a full screen that slides in from the right (Caleb, Dec 24), which the plan's Builds 2 calls a sheet (B1). Redraw, or leave it until the boards become the app's screenshots.
- **Notion:** done by this close. The Birthday autopilot deep dive moved to "9 Archive" on Dec 18, with its calls in 5 Decisions and the Features rows as built.

From Birthday piece 2:

- **Spec:** the rows for `wishlist_items` and `wishlist_claims` are in `docs/spec/v1-feature-spec.md` (Caleb's edit with the plan, Part A); copy them to the claude.ai spec.
- **Sprint plan, Sprint 23:** the release line can say Birthday autopilot ships in 1.6.0 (Caleb, Dec 18), not after it.

From Birthday piece 1:

- **Sprint plan, Sprint 23 · Birthday autopilot** (`docs/plan/sprint-plan.md`): the deep dive (Dec 16) ships it as three pieces, `bday-1` to `bday-3`, with twelve new boards, Motion 49 in place of Motion 27, the tables `birthday_plans` and `birthday_card_notes`, four push kinds and the version gate. The approved plans are `docs/sprints/bday-1-plan.md` and the two beside it.
- **Spec:** the rows for `birthday_plans` and `birthday_card_notes`, the four push kinds and the four `app_config` keys are in `docs/spec/v1-feature-spec.md` (Caleb's edit with the plan, Part A); copy them to the claude.ai spec, with `group_name` and `created_at` on the plan (A9).
- **The canvas** Rounds · Birthdays: the boards were copied into `design/` at `1797482077-6c8d` (G1). "1 OF 2" on a second envelope (Decided 11) isn't drawn; draw it there, or leave it until the boards become screenshots.

From Sprint 18:

- **Sprint plan, Sprint 18 · The website** (`docs/plan/sprint-plan.md`): the entry is still the Dec 6 one. The approved plan (`docs/sprints/sprint-18-plan.md`) adds "Keep this for the app", the app's claim, Android's link, Google Play behind a constant, the token out of URLs and profiles with no birthday, the tables `email_codes` and `event_guests.proven_email`, and Done when 5 to 9. Copy them in, with the link preview showing the event's name only.
- **The committed plan** names Part A's second migration `20261213074800_profiles_birthday_optional.sql`; it merged as `20261216235100_profiles_birthday_optional.sql` (and the first as `20261216235000_…`).

From Tour piece 1:

- **The committed plan** (`tour-1-plan.md`) names the Reply stop's anchor as "the first Coming up row still showing Reply"; it is the first plan on Home still waiting on you, Up next included (D1). The change lives in `docs/sprints/tour-1.md`.
- **The offer's timing** (PR 122, Caleb, Dec 18): Motion 47 (`MotionTourOffer`) and the plan's Builds 3 and A1 have the offer rise a beat after "You're in" has gone; it now rises 1.5 s after Home shows, over the toast, which slides away under the blur. Redraw Motion 47 on the Rounds · Onboarding tour canvas, or leave it until the boards become the app's screenshots.

From What's new piece 1:

- **The committed plan** (`whats-new-1-plan.md`) still has the beat and rise at a cold start (Builds 3 and 9, Decided 8, Done when 1 and 10); Caleb changed it on Dec 16. The change lives in `docs/sprints/whats-new-1.md`. The canvas Rounds · What's new has a note on its Motion page; the board waits for a redraw or the screenshots.
- **Notion:** the What's new preview deep dive can say piece 1 is built and merged (PRs 110 and 112, Dec 16) and closed, waiting on phones; every release gets cards.

From Notifications piece 1:

- **Spec:** `app_config`'s `mention_breakthrough_minutes` is in `docs/spec/v1-feature-spec.md` (Caleb's yes with the plan, Dec 16); copy it to the claude.ai spec.
- **Notion:** the Notification settings deep dive can say piece A is `notify-1`, built and merged (PR 111, Dec 16), waiting on phones; B to D are `notify-2` to `notify-4`.

From Chat pieces 4, 5 and 6:

- **The committed plans** (`chat-4-plan.md`, `chat-5-plan.md`, `chat-6-plan.md`) predate Caleb's Dec 15 and 16 calls: event chats offer only Add to bring list and Split it; Make an event and Start a date poll are crew chat only, also from its +; a called-off poll's card says Cancelled. The project's copies of the plans have the Decided lines; the repo's committed plans stay as approved, so the changes live in the piece notes.
- **The Chat canvas** has the redrawn boards (Dec 16); `design/` waits for a "Design:" commit (open questions).
- **Spec:** the made line's `data` shape and `chat_card_events` belong in the chat section of `docs/spec/v1-feature-spec.md` and the claude.ai spec; `date_poll_votes` is in Realtime; `events_host_going` makes the host Going.
- **Notion:** the Chat deep dive and the Features and Sprints rows can say pieces 4 to 6 are built and merged (PRs 100, 101, 102, 107, Dec 15), waiting on phones.

From Nudges piece 1:

- **Spec:** `events.auto_nudge_*`, `memberships.nudges_off`, `nudges.via` and the `bring` kind, and `app_config`'s `auto_nudge_max_count` and `auto_nudge_hour` are in `docs/spec/v1-feature-spec.md` (Caleb's yes with the plan, Dec 14); copy them to the claude.ai spec.
- **The nudges-1 plan's tables line** says `nudges` gains an `automatic` mark; it is `via` (`one`, `all`, `auto`, A1). And `nudge_all` takes `asks` (Caleb, Dec 14). The plan is committed, so both live here and in `docs/sprints/nudges-1.md`.
- **Build notes, set 6 (`V2NudgeDown`):** the Nudges switch is on Group settings under Mute this group; the board draws the Settings tab retired on Dec 8. `V2NudgeSent`: No answer yet reads "Asked today" after a nudge.
- **Notion:** the Nudges row and its Decisions row can say it's built and merged (PR 99, Dec 15), with these decisions.

From Money piece 1:

- **Spec:** `events.cost_per_head_cents` and `events.split_offer_closed_at` are in `docs/spec/v1-feature-spec.md` (Caleb's yes with the plan, Dec 14); copy them to the claude.ai spec.
- **The money-1 plan's motions line** says Not this time and a split take the card away with the fast crossfade; it is Motion 12 · Approve a request (Caleb, Dec 14). The plan is committed, so the change lives here and in `docs/sprints/money-1.md`.
- **Build notes, the past event (`MvpEventPast`):** a cost you still owe reads "Sam paid $48 · you owe $12" and opens the pay sheet (Caleb, Dec 14). The board still draws "$8 each".
- **Notion:** the Money in the event row and the Decisions row can say it's built and merged (PR 96, Dec 15), with these decisions.

From Chat piece 2:

- **Spec:** the crew chat, headcount and poll tables and `device_tokens.app_version` are in `docs/spec/v1-feature-spec.md` (Caleb's yes with the plan, Dec 13); copy them to the claude.ai spec.
- **The chat-2 plan's Done when 9** says "its asker as host"; whoever makes the event hosts it (Caleb, Dec 13). The plan is committed, so the fix lives here and in `docs/sprints/chat-2.md`.
- **The Chat deep dive doc and Notion:** whoever makes the event hosts; no grey line on close; the headcount folds away once it's an event; the crew chat's event card opens the event in the Crew tab.
- **Build notes, the Crew tab (`V2CircleCrew`):** circle tiles are New circle's height, the name over "3 people", with no faces (Caleb, Dec 14). The board still draws the faces.

From Chat piece 1:

- **Spec:** the `message_reactions` row and `event_messages.reply_to_id` are in `docs/spec/v1-feature-spec.md` (Caleb's yes, Dec 13); copy them to the claude.ai spec.
- **The Chat deep dive doc and Notion:** the hold lifts the message in place (Caleb, Dec 13); a mentioned name is `coral-ink` and the reply bar's edge `outline`, as the boards draw them; piece 2 now also carries piece 3 and polls (`chat-2`).
- **Build notes, set 5 (chat):** the phone's message menu is replaced by Rounds' hold menu.

Decisions to carry back, so the docs and the repo agree:

- **Sprint plan, Sprint 18 · The website:** its home page was built in Sprint 17.6 (`docs/sprints/sprint-17.6-plan.md`); Sprint 18 keeps the create flow, the host's page, Your events, the One-offs band and confetti. Add a 17.6 row to the plan's table.
- **Build notes, Settings (Sprint 17.6 Part C, decision C3):** "Terms and privacy are one row" now reads three rows: Help and contact, Privacy policy, Terms.
- **Delete group (Caleb, Dec 10):** the spec's Admin basics gains "delete group (owner, once nothing is owed)", and set 6's build notes its row and sheet. No board draws them; a `MvpManage` redraw with the row is Caleb's call. The two server functions (`delete_group`, `group_has_unpaid_shares`) go in the spec's list.

- **Sprint plan, Sprint 17:** name the tables (`event_guests`, `event_links`); "the guest's share of the cost" on the guest event page waits for Sprint 21; the Secret Santa question and compact tiles were built in 16.6. **Spec:** the data model rows were added here on Dec 9 (Caleb's edit); copy them to the claude.ai spec.
- **Sprint plan, Sprint 13, and `MvpCrewInvite`:** Invite to group has no Link row and no Text it (Caleb, Dec 9); Share stands alone, plum and full width. The board still draws both.
- **V2 build notes, set 2:** the guest token, web guests claiming from the bring list, Make it a round moving the one-off into the group, and the More button if Caleb keeps it.
- **V2 build notes, "A guest gets the app":** a guest link with a token asks "Join Maya’s housewarming?" before "You’re in" (audit fixes for 1.6.0). It has no board: it follows the invite link’s "Join The Usuals?".

- **Sprint plan (the V1.5 re-plan):**
  - paste the 16.5 and 16.6 entries and the v2 table rows from `docs/sprints/v1.5-entries-draft.md`;
  - take the Secret Santa question (its build line, Motions 35 to 37 and its "Done when" line) out of Sprint 17;
  - take circles out of Sprint 24, which keeps carpools;
  - say the first release is 1.5.0;
  - then refresh `docs/plan/sprint-plan.md`, and delete the draft.
- **Sprint plan, 16.6's Builds and "Done when":** the question shows under the RSVP after any answer and stays until the draw; the Secret Santa card sits above Who's coming, once you're in or to the host; and every tab goes back to its root after 30 minutes away (Sprint 16.6's decisions 5 and 8 to 10). Motions 35 to 37 no longer apply as drawn.
- **Build notes, the event page:** the question shows on the event page only, not on Home's RSVP; the Secret Santa card's place and who sees it (decision 9); the whole Who's coming card opens the guest list (decision 11).
- **Build notes, the Secret Santa screen:** no "Are you in?"; a Secret Santa nudge opens the event page (decision 10).
- **Build notes and boards, set 9 (the bring list, Sprint 16.6's decisions 12 to 16):** rows, each its own card, against set 9's "Don't use rows or tags for them"; the small Claim and Undo; a claim that rises and pops (Motion 20 draws one crossfade); the event page card's four, then "N more"; Add pinned at the bottom above the tabs from an empty list on, against `MvpBringEmpty`'s open field; new things growing in under the rest (Motion 15). `MvpBring`, `MvpBringEmpty` and `MvpEvent`'s Bring list card draw the old tiles.
- **Build notes, the event page:** once picked, I'm in is `mint` and Not this year `danger`, while the RSVP's pick stays plum (decision 12).
- **Boards:** `MvpSantaEventAsk`, `MvpSantaEvent`, `MvpSanta` and `MvpSantaIn` draw the old flow. `design/` is read-only here; a redraw is Caleb's call.
- **Sprint plan, 16.5's Builds:** "two-per-row tiles with the round mark" should read "with their faces", as `V2CircleCrew` draws it.
- **Spec, data model (Sprint 16.5):**
  - the `circles` and `circle_members` rows and `events.circle_id` are in (Caleb, Dec 8); fix the missing space before `creator_id` in the copy;
  - still to add: RD048 to RD051, `circle_name_max_length` in `app_config`, `can_see_event` as the one event access check, and `event_audience` for who an event reaches.
- **V2 build notes, set 8:**
  - Who's it for hides when you're in no circle, and on Edit;
  - circle marks rotate mint, sunny, coral and lavender;
  - a circle's events open inside the Crew tab.
- **Design, set 8:** the three undrawn states (Delete circle, a circle with nothing planned, a circle that's gone) want boards, if Caleb keeps them.

- **V2 Screen Plan and boards, set 1 (Sprint 16):** there is no Settings tab. `V2ManageMute`'s "This group" rows move into Manage group (Mute above Leave), and its "You" rows stay in the profile with a new Your groups row. The boards were redrawn on four tabs with the profile circle on Dec 8 (PR 53, canvas `1796785455-df43`); the V2 Screen Plan's words, and set 2's one-off Settings tab, still need a new home.
- **V2 build notes, set 1:** Your groups opens a group's settings over the list, without switching; and every switch, wherever it starts, plays Motion 18.
- **Sprint plan, Sprint 16:** Mute lives in Manage group, not a Settings tab. Its Done-when line 3 now reads: one group still shows the selector, whose menu offers Start or join a group (Sprint 16.6's decision 18).
- **V2 build notes and boards, set 1:** the selector shows with one group; `V2SelectorHome` and Home's one-group boards draw the wordmark (decision 18).
- **Spec, data model:** `memberships.muted` (private to its owner), `notifications.group_id` (a birthday takes the oldest shared group), `my_groups()`, `set_group_muted`, and the per-group money and poll overloads.
- **Design, Avatar README:** colours are picked from the account id, out of fifteen (already in the README since Dec 7). Group tiles rotate lavender, sunny-tint, mint-tint and coral-tint by place.

- **Build notes, final pass (Sprint 15):**
  - the version check lets the app through when the server can't say;
  - Try again stays on No connection while it checks;
  - Home's offline banner shows over live plans too;
  - "Back online" lasts 2 seconds.
- **Spec (Sprint 15):** Home's last load is kept on the phone per person, dropped at sign-out, Delete account and leaving the group.
- **Sprint plan, Sprint 15:** the entry's "Done when" line 3 needed Home's saved plans, which the entry didn't list; add them to the entry's Builds.
- **Design, OfflineBanner:** the README's `space-3` against `MvpHomeOffline`'s `space-2`; and the one-line saved time dropping under the title when it doesn't fit.

- **Spec, data model (Sprint 14.5):**
  - RD047 `too_many_writes`;
  - the `app_config` keys `rate_*_max_count`, `rate_window_minutes`, `invite_code_address_misses_*`, `photo_folder_max_count`, `chat_clear_lookback_days` and `cron_runs_keep_days`;
  - one open report of a person per reporter;
  - the session in the Keychain and Keystore;
  - the Turnstile token on email and password sign-in, and not on Apple's.

  (`rate_counts` is already in, Caleb, Dec 6.)
- **Build notes and spec, the calendar feed (Sprint 14.5, decision 22):** on the domain, `/ics/*` is a 302 redirect to the `ics` function, since Pages can't proxy to another domain. The link stays `<domain>/ics/<token>.ics`.
- **Sprint plan, Sprint 14.5 (Sprint 14.5's note):**
  - decision 4 came out the other way: Apple sends no token, and the password sign-ins do;
  - "the email step sends a Turnstile token" also covers resend, the reviewer's password and Sign in as;
  - the limits' values (1);
  - not counting device re-registers, polls, the repeats job and retries (6, 7).
- **Build notes, set 5 (chat):** pages of 100, older loading before the top, and the New line within the first page (14, 15). Copies without a clear day are dropped at start-up (16).

- **Build notes, the launch (Sprint 14's decisions 13 to 21):** what "ready" means; the iPhone card being native; the bell dot and New chip not built; one circle opening for both; Home's cascade order; `AppConfig.loadInAfter`.
- **Sprint plan and build notes, against "no switch inside Rounds":** Settings has Appearance (Automatic, Light, Dark), kept on the phone (Caleb, Dec 5; decision 9). A board for it is wanted.
- **Sprint plan, Sprint 1's decision 1:** Home's Invite buttons now open Invite to group over Home, not on the Crew tab (Caleb, Dec 5; decision 10).
- **Build notes, Sprint 11's decision 28:** an unpicked reminder time has its words in the middle, as `MvpSettings` draws it, with the tick's room opening as it pops in (Caleb, Dec 5; decision 11).
- **Sprint plan, Sprint 14 (Sprint 14's note):** the switch at once with no cross-fade (2); the Android navigation bar see-through, its buttons following the theme (3); the contrast test's pairs taken from the boards (6); the web legal pages left light (left out).
- **Build notes, dark mode pass:** Motion 2's mark landing in Home's own colours on a dark Home (4); photos needing nothing, since the boards' light island wraps a stand-in (5).
- **Design system, from Sprint 14:** the text field's `plum` ring at about 3.1 to 1 in dark (open question); "Make a new link" underlined, not on the board.

- **Sprint plan, Sprint 13 (Sprint 13's note):**
  - the six decisions before the build: build now with the domain as one setting, Apple on iPhone only, the preview as drawn with a cap, expired showing only who to ask, `rounds://`, the other-group screen;
  - the domain `roundsapp.net` and Cloudflare Pages (11);
  - Android on hold (13);
  - Join or start filling in an opened invite's code (16);
  - the Start early item "the domain" is done (Dec 4).
- **Spec, data model (Sprint 13):** `invite_preview` and its columns; RD046; `app_config`'s three `invite_preview_misses_*` values. (`invite_preview_misses` is already in, Caleb, Dec 4.) Deep links: `rounds://` beside the domain's links.
- **Build notes, set 1:**
  - Share carries the link and the code, and Text it the link (12);
  - the sign-in email's design (14);
  - Continue with email matching Apple's title size (15);
  - the expired, other-group and too-many-tries words (18).
- **Design system, from Sprint 13:**
  - Apple's button title is 43% of its height, bigger than the boards' text stand-in (15);
  - the QR's sizing (19);
  - no board for the joining place, the other-group state or the email.

- **Sprint plan, Sprint 12 (Sprint 12's note):**
  - the eight decisions made before the build (1 to 8): one order for everyone with the host claiming like anyone, Add turning into the field in place, your own open things getting the ×, asking first only for a friend's claim, switching off keeping the things, `slot_removed` always sending, 40 characters and 30 things, anyone in the group claiming whatever their RSVP;
  - claims freed when someone leaves, the things they added kept (12); the next repeat copying the switch but no things (14);
  - the card before Secret Santa, and not on the past-event page (30).
- **Spec, data model (Sprint 12):** `events.bring_list_on`; `slots` with its columns and one claim per person per event; `create_event` and `update_event` gaining `bring_list_on`; the `slot_removed` kind with `data.label`; `app_config`'s `slot_label_max_length` and `slots_max_per_event`; RD039 to RD044.
- **Build notes, the bring list:** the toasts (20); the way-back pages for off, cancelled and not found (25); the remove sheet's words, including when the claimer left (24); the cancel sheet mentioning the bring list (32).
- **Design system, from Sprint 12:**
  - `MvpBringHost` and `MvpEvent` draw claimed things first, against the one order (1, 16);
  - the face's pop scales an initial, against rule 6 (28);
  - "You're bringing" lowercases the label, and the foot names an open thing (21, 22);
  - the card's bottom padding, `space3` on the board (17);
  - no board for the remove sheet (4), the push and bell words (15), or the empty state's foot placement (26).

- **Sprint plan, Sprint 11 (Sprint 11's note):**
  - the nine decisions made before the build (1 to 9): the domain as one config value with the feed on the function's address until then, Caleb deploys `ics`, delete account as one server function with the profile kept scrubbed, Balance reminders covering paid-you-back, Birthday reminders meaning "tell my group" a week before, photos on every face, the development sign-out gone, the help address empty for now, Turn on asking the phone first;
  - the group card opens Group settings over Your profile, and the owner's sheet opens it over Settings (17);
  - a tab left on Your profile comes back on its root screen (38);
  - what an owner who is the group's only member does on Delete account (the open question).
- **Spec, data model (Sprint 11):** `profiles.avatar_url`, `ics_token`, `ics_birthdays`, `deleted_at`; the `profiles` foreign key to `auth.users` dropped; the `profile-photos` bucket; `notifications.data.days_before` on the birthday push; the feed's contents (11).
- **Build notes, set 8 (You):** Sign out's words without Apple (23); the owner's sheet (24); Delete account's order, photo first (25); Settings with choices that can't be read, and offline (26); the Google Calendar caption (31).
- **Design system, from Sprint 11:**
  - no board draws the owner's "transfer first" sheet (24), the problem toasts (35), or Edit's saving state;
  - `MvpYou` draws the top bar's avatar plum, where the build uses your colour from the join order (19);
  - `MvpCalFeed`'s inline "Make a new link" against a 44-point reach (33);
  - an unpicked reminder tile keeps room for its tick (28);
  - a setting row's second line shrinks a too-wide word (21).

- **Sprint plan, Sprint 10 (Sprint 10's note):**
  - the ten decisions made before the build (1 to 10);
  - Nudge in a list opens Owed to you (50);
  - Add expense in the event's More menu (44);
  - Home's Balances shows up to three rows (41).
- **Spec, data model (Sprint 10):** `app_config` gains `expense_amount_max_cents`, `expense_note_max_length`, `pay_link_max_length`; the notification kinds `expense_new`, `balance_paid`, `balance_nudge`; a payer left out of the split charges the leftover cents to nobody (13).
- **Build notes, set 1:** Pay links is setup's step 2 of 3 for everyone until invite links (Sprint 13).
- **Build notes, set 7:** change mode and Delete (24); the pay links sheet asked once per phone (27); "All square" only when nothing is owed either way (31); the captions by the links given (34).
- **Design system, from Sprint 10:**
  - no board draws the payer's Expense screen before anyone pays (21), change mode (24), Settle up's nothing-left state (33), a past event's unpaid costs (46), or the member profile offline;
  - `MvpInbox`'s nudge row names an event a nudge doesn't have;
  - `MvpMoney` mixes link and non-link Activity rows; the ListRow README's one-line rule against Settle up's wrapping rows (39);
  - Motion 16's plain-ease fade has no curve token;
  - the sheets' close buttons, which the boards leave off (28).

- **Sprint plan, Sprint 8, and build notes set 6 (Caleb, Dec 2):** birthdays in the next 30 days show on the Events tab's Upcoming, and Home's birthday row shows only within 30 days. Crew keeps the next three.
- **Sprint plan, Sprint 9 (Sprint 9's note):**
  - the five decisions made before the build (1 to 5): a cancel deletes and leaves one grey line, one bell row per chat, `connectivity_plus` and the saved waiting messages, chat on polls, the 15-minute clear and the 1,000-character cap;
  - a muted chat keeps its bell row (8);
  - a chat push opens on Home (11).
- **Spec, data model (Sprint 9):**
  - `event_messages.data` for a grey line's snapshot (6);
  - `reports.message_id` references `event_messages`, set null on delete;
  - `app_config` gains `chat_message_max_length` and `chat_keep_days`;
  - the notification kind `chat_message`;
  - the clear runs every 15 minutes, not nightly (5).
- **Build notes, set 5:**
  - a cancelled chat reads without a message box (15);
  - runs within 5 minutes (16);
  - the New line's rule (18);
  - only waiting messages go when the phone is back, and failed ones wait for a tap (20).
- **Design system, from Sprint 9:**
  - the grey lines' words beyond "moved the time", and the day in it (12);
  - no board draws a cancelled chat (15), the past event before its clear (25), the Chat card on a poll (26), or the countdown's today form (13);
  - the phone's own menu against the drawn bubble, with Delete not red (24);
  - Motion 21's avatar pop and its plain ease (27, and the note's "left out");
  - the Delete and Report boards have no close button (28);
  - the chat icons at 12, 14, 16 and 20 have no size token.

- **Sprint plan, Sprint 8 (Sprint 8's note):**
  - the four decisions made before the build (1 to 4): Report's sheet then toast, the push at 09:00 local, live removal, `image_picker` and a private bucket;
  - removing someone ends the invite code (5);
  - Group settings opens from Crew's sliders button (10);
  - Home's birthday row is extra to Coming up's two, and shows only with something coming up (11);
  - the birthday push and its row open Crew (12);
  - reports are resolved in the dashboard, and a message's report waits for chat (15).
- **Spec, data model (Sprint 8):** `reports.resolution`; `profiles.birthday_reminders`; `groups.photo_url` holds a storage path; the `group-photos` bucket; the notification kind `birthday`.
- **Build notes, set 6:** the blocked menu shows Report only (14); your own row opens nothing until Sprint 11 (7); the birthday strip's sunny tile and ties (17).
- **Design system, from Sprint 8:**
  - `MvpMemberBlock`'s last sentence: the build says "You can unblock from Jordan's profile any time.", pointing at `MvpMemberBlocked`'s banner, not the menu (Caleb, Dec 1);
  - EmptyState, ListRow and Sheet READMEs: a word wider than its line shrinks the title rather than break (Caleb, Dec 1);
  - Group settings' working state: "Removing" on Remove, the loader in place of a row's chevron (19);
  - `MvpManageRemove` and `MvpManageLeave` mention chats and money, which don't exist yet (6);
  - `MvpCrewInviteNew`'s inline link, against a 44-point reach (18);
  - no board draws the Report sheet, the rename sheet, the Transfer button before a pick, or the banner's fold (8, 14);
  - the Block and Make a new code sheets have no close button on their boards (21).

- **Sprint plan, Sprint 7 (Sprint 7's note):**
  - the host starts Can on every day and can change their votes (decision 1);
  - polls lead Upcoming and Coming up, never Up next (2, 20);
  - Cancel only on a poll's More (3);
  - a poll whose days have passed stays open, and Pick shows on days still to come (4, 8);
  - "Asked 2 days ago" counts from the poll's sending (5);
  - a cancelled poll is in no list (11).
- **Spec, data model (Sprint 7):** `app_config` gains `poll_min_days`; `nudges.kind` already had `poll`; the notification kinds `poll_new`, `poll_nudge`, `poll_picked`.
- **Design system, from Sprint 7:**
  - no board draws the host voting (decision 1), a cancelled poll, or the poll card's state after a vote (19);
  - the poll card's "Picking a day" is the details line, not a chip (19);
  - the grid's names shrink together at large text (22);
  - `MvpPollPick` has no close button (27);
  - the sheet's 20-point icons, the grid's tick and cross, and the 16-point chevron have no size token (26).

- **Sprint plan, Sprint 6 (Sprint 6's note):**
  - the six decisions made before the build (1 to 6): `permission_handler`, who gets reminders, day-only reminders, push words in the strings file, asked once per phone, up to the send;
  - who each push goes to (7);
  - nudges per person, kind and event, with a Secret Santa kind (9).
- **Spec, data model:** `nudges.kind` gains `santa`; `notifications.data`'s fields (decision 7 and the note's schema section).
- **Build notes, set 8:** "moved" rows give the day and time; reminder rows' calendar tile; only the first Reply coral (19).
- **Build notes, set 1:** Not now is final until Settings (14).
- **Design system, from Sprint 6:**
  - Motion 9's banner: the Rounds mark for the face, `radius-md`, the lift's length (18);
  - the dots' sizes, and the pop's timing (21);
  - Motion 12's Nudge plane on `durationSlow` (22);
  - Button README: a one-word label shrinks to fit (23);
  - no board draws a reminder row, the Nudged guest row, or Notifications' error state.

- **Sprint plan, Sprint 5 (Sprint 5's note):**
  - how a series works and what a cancel does to one (decisions 1 and 2);
  - cancel refused after the draw (3);
  - Cancel in both More and Edit (9);
  - past means the day is over (8);
  - Add to calendar through the phone's own screen (10);
  - Do it again's fill (11 and 26).
- **Build notes, set 3:**
  - the cancel words wait for pushes, chat and the bring list (5, 15);
  - start time only (6);
  - iPhone's maps sheet and Android's long-press copy (7, 24);
  - Coming up shows 2 (20).
- **Design system, from Sprint 5:**
  - Chip README: your answer's chip can be tapped (25);
  - Motion 5's chip pop scales the pill, not the words (29);
  - Motion 19's stepper starts at 1 (13);
  - `MvpEditCancel` has no close button (16);
  - the Repeats tile's tick room (28);
  - no board draws a member's More menu, a cancelled Up next, a cancelled past event or an empty Past (17 to 19, 23).
- **Spec, data model (Sprint 4, decision 19):** add `invite_code_attempts`, as the repo's copy now has it.
- **Sprint plan, Sprint 4 (Sprint 4's note):**
  - the words say "code" until Sprint 13 (decision 1);
  - Apple and Google are groundwork with no buttons, and Google sign-in is new to the plan (decision 2);
  - no Terms line (decision 4);
  - the guess limit (decisions 5, 15, 16);
  - a lapsed session shows `MvpSysSignedOut` (decision 6);
  - code timing (decision 7);
  - the reviewer's password path (decision 10);
  - Sign out in development builds only until Sprint 11 (decision 18).
- **Sprint plan, Sprint 13:** bring back the boards' link words, and add Google beside Apple if wanted. That needs a board.
- **Build notes, set 1:** the code-only words, and a resend inside the minute counting down (decision 20).
- **Design system, from Sprint 4:**
  - Motion 4's code boxes close their gaps at the smallest widths (decision 21);
  - the Welcome mark (168) has no size token;
  - `MvpSysSignedOut` links Log in, but the build goes to Welcome (decision 23);
  - Motion 4 draws a push after a right code, but the build fades into setup (decision 24);
  - `MvpLogin`'s field is drawn unfocused, but the build focuses it.

- **Sprint plan, Sprint 3 (Sprint 3's note):** the host answers and keeps a wish list below setup (decision 8); no Nudge until pushes (decision 9); everything locks at the draw, the gift limit included (decisions 1, 12); a leaver keeps their pair (decision 5).
- **Build notes, set 9:** the gift limit typed in place (decision 15); a third pick replaces the first (decision 16); your wish list after the draw is its own screen (decision 17); a late answer says names were just drawn (decision 25).
- **Design system, from Sprint 3:**
  - `MvpSantaHost`'s gift-limit chevron, against a limit typed in place.
  - Motion 8's board is older than its screens (hex colours, a coral back face); the build follows `MvpSantaMatch` and `MvpSantaRevealed` for the look.
  - Motion 24's linear turn has no token (decision 21).
  - The RSVP's tick: `MvpSantaEvent` against `MvpEvent` (decision 24).
  - Avatar README: a plum face on a plum ground needs a ring (decision 23).
  - Tile README: the remove badge is `raised` in the README, `fill` on `MvpSantaIn`; the link icon (14) and remove cross (12) have no size token.
  - `MvpSantaDraw` has no close button (decision 22).

- **Design system:**
  - The icon approach: board SVGs, drawn with `flutter_svg`.
  - Waits that aren't motion are allowed, like the toast lifetimes: the 300 ms before a skeleton, Copy's 1.6 s reset and the 10 s give-up (decision 30).
  - Picture-size tokens for the empty and error states.
  - At the largest text, what doesn't fit gives way rather than break a word: a row's end part goes under its words, a one-word title shrinks to fit (decision 28 and the sprint note's choices within the rules).
- **Sheet component:**
  - Scrim only.
  - A close button on every sheet; the `MvpSettingsSignOut` board has none.
  - The preview's padding should match the screen boards (`space-6` and `space-4`).
  - The README's motion (ease-settle) should match Motion 10.
- **Toast component:**
  - The README's motion (ease-pop, 300 ms) should match Motion 12.
  - Motion 12's Undo label is coral; the README says `on-plum`.
  - Motion 23's toast arrives on Settle (decision 18), so the README should name the two entrances.
- **Loading README:** the pull-down loader is labelled "Refreshing", as the motion boards have it.
- **Button README:** "width does not change while loading" holds for a button that can load. A button that never loads is its label and padding, as the boards draw Invite, Invite more and Start. A working button's loader goes over its label once a word won't fit beside it.
- **EmptyState README:** its spacing against `MvpCrewSolo`'s (the open question above).
- **Motion 11's text field** scales the label. The build crossfades it instead.
- **Sprint plan, Sprint 1:**
  - Invite to group is a pushed screen, not a sheet.
  - Codes are 6 characters.
  - Two step dots in December.
  - Join's field label is "Invite code" until the invite link comes.
- **Screen build notes, set 1:** Join has no back arrow on a cold start (decision 17).
- **Sprint plan, Sprint 2 (Sprint 2's note):** an event has a start time only (decision 1); Secret Santa's switch is a `secret_santa` row from Sprint 2 (decision 2); Sprint 2's columns only (decision 3); no Upcoming | Past switch until Sprint 5 (decision 8); Cancel asks first (decision 22); the phone picks the event's id (decision 23); `animations` dropped for a token-built Motion 14 (decisions 13, 26).
- **Build notes, set 2:** Up next with nobody going puts the chip beside the title (decision 34); Up next shows at most three faces, as `MvpHome` draws it.
- **Design system, from Sprint 2:**
  - DateTile README: "the top of an event" against `MvpEvent`, which has no tile (decision 25).
  - TextField README: one line, against Note to guests of several lines (decision 29).
  - ListRow README: the one- and two-line caps, against settings rows wrapping in full (decision 30).
  - Chip README: the check on Going, which the Events cards' board leaves off.
  - Avatar README: four faces, against Up next's three and Who's coming's five.
  - Toast README: a problem toast with no Retry, for what can't be retried.
  - Motion: every Reduce Motion crossfade keeps its `duration-fast` with the phone's setting on (decision 24); the wheels rise like a sheet.
- **Sprint plan, Sprint 2, and the build notes (decision 31):** on iPhone, dates are picked on one month, day and year wheel and times on an hour, minute and AM/PM wheel, for the event's day and time and, from Sprint 2, Your profile's birthday. The wheels' text stops growing at the larger sizes. Decisions 5 and 23, Month from a list and Day and Year typed, now hold on Android only.

- **Screen build notes, the end of the file:** the open questions moved from `docs/HANDOFF.md` to `docs/handoff/open-questions.md` (Dec 9).
- **TopBar README and the V2 tab boards (`V2TabEvents`, `V2TabCrew`, `V2TabMoney`):** the "+", Group settings and profile buttons sit beside the group selector, as on Home, and the title is alone under them; the boards draw them beside the title (Caleb, Dec 24).
