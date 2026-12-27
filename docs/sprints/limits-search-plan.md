# Raised limits and search · the plan, with amendment 1

**Approved by Caleb on Dec 25, 2026** ("approved of all plans", project chat, 2:48 PM Central), with the Decided lists as written. Part of `2.0-plan.md`.

**Amended Dec 27, 2026** (approved by Caleb, 4:27 PM Central): a free group never sees Rounds+ outside the Buy screen. See `hidden-plan.md`.

**Amendment 1, approved by Caleb on Dec 27, 2026** (card "Approve it", 11:22 AM Central), with the Decided list as written. It follows his calls that morning and the boards he approved at 11:13 AM.

**Depends on:** `plus-1` Part A in `dev` (done, PR 165).

## What amendment 1 changes

1. **No limit mentions Rounds+ to a free group.** The "more with Rounds+" lines are gone, with no lock and no hint in their place. At a limit Add just goes, as it does today. (`limits-1` Builds 4, Part C.)
2. **The spot for any emoji only shows with Rounds+.** A free group's hold menu is the six, as today, and the "pick any emoji" text is gone. (`limits-1` Builds 3, Part B.)
3. **Two grey lines in the crew chat stay,** only for a group whose Rounds+ ended, because its old messages are about to be deleted.
4. **Search is Rounds+ only, and hidden until a group has it.** It was for everyone. (`search-1` Goal, Builds 1 and 5, Decided 2.)
5. **A new server part for search.** The search already in `dev` (PR 164) answers every group. `search-1` Part A2 makes it ask for Rounds+.
6. **A phone test before the emoji part,** on a real iPhone and a real Android phone. Android's picker is a library from Google; Caleb's yes covers adding it.
7. **A small groundwork part,** G, so the parts can run side by side: the phone's one place to ask what a group has, and the approved boards copied into the repo's `design/`.
8. **Opening an old message is its own part,** `search-1` C. Today a chat can only reach back 2,000 messages, and search will find older ones.
9. **The files each part owns,** which the plan left for after the boards.

Merged and unchanged: `limits-1` Part A (PR 166) and `search-1` Part A (PR 164).

## Caleb's words

| When (Dec 27, Central) | What he said |
| --- | --- |
| 10:58 AM | "so for the limits i dont want to force the rounds+ down peoples throats and let them know they dont have it. [...] i dont need widgets saying only unlocked with rounds+" |
| 10:59 AM | "same with the search, it shouldnt be there but unclickable, i would want it to be out of sight like hidden as a whole then when rounds+ is gotten then it appears" |
| 11:08 AM | "get rid of the pick any emoji text, doesnt need to be there" |
| 11:10 AM | "get rid of anything like this", on the line "Rounds+ groups can offer up to 10 days." |
| 11:13 AM | Approved the redrawn boards ("Approve all of it"), which keeps the two grey crew chat lines |

## Piece `limits-1` · Rounds+ opens the limits

**Goal:** the limits the app has today stay for free groups, and a Rounds+ group gets more. A free group is never told what it doesn't have.

| Limit | Free (as today) | Rounds+ |
| --- | --- | --- |
| Crew chat | Clears after a year | Kept while the group has Rounds+ |
| Reactions | Six | Any emoji |
| Wishlist | 10 links | 30 |
| Chat poll | 6 choices | 12 |
| Find a date | 5 days | 10 |

The event chat's month is in the photos plan (`photos-2`), because it exists to gather photos.

**Boards:** approved by Caleb on Dec 27, 2026. Each has a dark twin (`Dark` before its name), on the Planned page of its canvas.

- [Chat](https://claude.ai/artifact/WCP23Azerp2ccZUAenej62), any emoji: `V2ReactMore`, `V2ReactMoreOwn`, `V2EmojiPick`, `V2EmojiPickDroid`, `V2EmojiLetters`, `V2EmojiReacted`, `V2EmojiYours`, `V2EmojiWho`.
- Chat, polls: `V2PollAskEight`, `V2PollAskTwelve`, `V2PollAskTwelveLarge`, `V2PollCardTwelve`, `V2PollCardTwelveOpen`, `V2PollCardTwelveLarge`.
- Chat, the crew chat: `V2CrewChatKept`, `V2CrewChatKeptEmpty`, `V2CrewChatLocked`, `V2CrewChatClearing`.
- [Birthdays](https://claude.ai/artifact/9Sd4DzpPUN3GwMS2qmAPG3): `V2WishMany`, `V2WishManyOpen`, `V2WishLapsed`.
- [Find a date](https://claude.ai/artifact/2jBKhR5gGFsGfaB8qzsPrt): `V2DaysFull`, `V2DaysTen`, `V2DaysTenLarge`, `V2DaysTenVote`, `V2DaysTenVoteLarge`, `V2DaysTenPick`, `V2DaysTenGrid`, `V2DaysTenGridEnd`, `V2DaysTenGridLarge`.

**Builds**

1. Each limit is read from one place on the server that knows whether the group has Rounds+, and the phone asks the server for the group's limits. (Server built, Part A.)
2. The crew chat's clearing job skips Rounds+ groups. (Built, Part A.)
3. **Any emoji, with Rounds+.** A seventh spot at the end of the hold menu's row opens every emoji: the phone's own emoji keyboard on iPhone, Google's emoji picker on Android. The six are still one tap away. Your own emoji sits lit in that spot, and tapping it takes it back. Without Rounds+ the spot isn't there.
4. **At a limit, Add just goes,** at the group's own number: 6 or 12 choices, 10 or 30 links, 5 or 10 days. Nothing says Rounds+ raises it.
5. **More room, drawn for more.** A poll with more than six choices shows six and "and 6 more choices", which opens the rest in place. Your wishlist past 10 links folds under "Show all 22 links". Ten days wrap five to a row in the form, and in Everyone's answers the names stay put while the days slide.
6. **The crew chat says what is kept.** With Rounds+: "Messages are kept", in the small line at the top and in the empty chat. Without: "Messages clear after a year", as today.
7. **When Rounds+ ends:** limits go back. Anything already over them stays as it is and can't be added to. Crew chat older than a year locks and opens again on renewal; it is deleted only if the group stays without Rounds+ for 60 days, after a warning in the chat. (Server built, Part A.) Only such a group sees two plain grey lines in the crew chat:
   - where the locked messages start: "Older messages are locked until Rounds+ is renewed. They're deleted on Thu, Jan 14." Tapping it opens the Buy screen.
   - 14 days before they go: "Without Rounds+, messages over a year old are deleted on Thu, Jan 14."

**Motions:** 74 (`MotionAnyEmoji`, Chat) and 75, in three boards: `MotionLimitChat` (Chat), `MotionLimitWish` (Birthdays), `MotionLimitDays` (Find a date).

**Tour:** no change.

**Not yet:** any line, lock, card or hint about Rounds+ at a limit. More than one reaction each. Any emoji in one-offs. A longer Secret Santa list. The event chat's 30 days (`photos-2`): boards draw that notice, and until then it reads as it does today.

**Done when**

1. Each limit holds on the server for free and Rounds+ groups. (Passed, Part A.)
2. Nothing a free group can do today is taken away.
3. The crew chat of a Rounds+ group keeps a message older than a year, in a test with the clock moved. (Passed, Part A.)
4. **A free group that never had Rounds+ sees nothing about it** in the hold menu, New poll, the wishlist, Find a date or the crew chat. A test opens each at its limit and looks for the word and the seventh spot.
5. When a group gets Rounds+, the phone's limits rise and the seventh spot shows without closing the app. When it ends, they go back.
6. On a real iPhone and a real Android phone, an emoji from the phone's own keyboard or picker lands on the message and shows for everyone else, and typing a letter sends nothing.
7. A group whose Rounds+ ended sees the two grey lines with the right day, and no other group does.
8. Someone else's emoji reaction to your message sends you a notification with the emoji in it.
9. Screens match their boards, light and dark, on a small and a large phone and at the largest text size.

## Piece `search-1` · Search

**Goal:** one search for a Rounds+ group's chats, events and places. A free group has no search and nothing in its place.

**Boards:** approved by Caleb on Dec 27, 2026, on the canvas [Rounds · Search](https://claude.ai/artifact/L1SnMn24ZVBngcdzsYrD24), Planned page, each with a dark twin.

- A free group, as today: `V2SearchHiddenEvents`, `V2SearchHiddenChat`.
- The two ways in, and the search page: `V2SearchFromEvents`, `V2SearchFromChat`, `V2SearchEmpty`, `V2SearchTyping`, `V2SearchLoading`, `V2SearchResults`, `V2SearchResultsChat`, `V2SearchAll`, `V2SearchMore`, `V2SearchNothing`, `V2SearchOffline`, `V2SearchFailed`, `V2SearchLarge`.
- Opening a result: `V2SearchFoundCrew`, `V2SearchFoundEvent`, `V2SearchPlace`, `V2SearchGone`.

**Builds**

1. With Rounds+, a magnifying glass on the Events tab and in the crew chat opens search. Without it there is no glass, no gap where it would be, and no mention.
2. It finds events by name or place, messages in the crew chat and in event chats that still exist, and places the group has used. (Server built, Part A.)
3. Results are grouped (Events, Messages, Places), newest first. A message result opens its chat at that message, briefly lit, however old it is. Back returns to the results where you left them.
4. It only ever finds what you could already open: your groups, your circles, your events. (Server built, Part A.)
5. **The server asks too.** A search in a group without Rounds+ is refused, not just hidden.

**Motions:** 76 (`MotionSearchOpen`) and 77 (`MotionSearchFound`).

**Tour:** no change. The glass isn't a stop: a free group doesn't have it.

**Not yet:** recent searches, search across groups, one-offs, event notes, poll questions, matching a missing accent or a typo, more than 20 of a kind.

**Done when**

1. A word typed finds matching events, messages and places within a second on a group with a year of history. (Server side passed, Part A.)
2. A person never gets a result from a circle or event they aren't in (RLS audit).
3. **A free group has no search:** no glass on the Events tab or in the crew chat, and the server refuses the call. The same once Rounds+ ends, its days of grace excepted.
4. In two groups, one with Rounds+, only that one has the glass.
5. When Rounds+ starts, the glass appears without closing the app.
6. A message result lands on the right message, also one more than 2,000 messages back.
7. Screens match their boards, light and dark, on a small and a large phone and at the largest text size.

## Decided

1. The crew chat is kept for Rounds+ groups (my reading of "longer chat history"; changes the Dec 16 call).
2. **Search is Rounds+ only and hidden until a group has it (Caleb, Dec 27).** Replaces "Search is free for everyone". It still searches one group at a time, the one you are in.
3. Search runs on the server with Postgres text search. No outside search service.
4. The numbers above (30, 12, 10) are mine.
5. Birthday card styles and the group's year in money are later.
6. Search is the first thing to leave 2.0 if it runs long, then reactions, wishlist and polls.

**Added by amendment 1. Caleb's calls, Dec 27:**

7. No limit mentions Rounds+ to a free group: no line, lock, card or hint.
8. No "pick any emoji" text.
9. A group whose Rounds+ ended still gets the two grey crew chat lines.

**Drawn on the boards' orange notes, so approved with them:**

10. One reaction each. A new emoji replaces your old one. If the keyboard opens on letters, typing one shows "That's a letter. Tap ☺ on your keyboard for emoji." and sends nothing.
11. When Rounds+ ends the seventh spot goes, and emoji already given stay. One-offs keep the six.
12. A long poll shows its first six choices, in the order they were written.
13. When Rounds+ ends every wishlist link is kept and friends can still claim them. Add comes back under 10. Nothing says why.
14. The magnifying glass goes when Rounds+ ends.
15. Search works from the second letter, shows three of each kind and then "Show all", up to 20 of a kind, and keeps no list of what you searched. From the Events tab events come first; from the crew chat messages do.
16. A place opens a small sheet with Directions and the latest event there.

**Defaults not drawn anywhere, approved with the amendment. Any can change:**

17. **The server refuses a search without Rounds+** with the code it already uses for emoji (RD105 `plus_only`), after it has checked that you are in the group. The app shows no message for it: if Rounds+ ends while search is open, search closes the way Cancel does.
18. **The phone remembers whether a group has Rounds+,** so the glass and the seventh spot are there at once when Rounds opens, and Motion 76's pop plays only when Rounds+ really starts. A phone that doesn't know yet shows the free look. It forgets at sign-out.
19. **An emoji reaction's notification** reads "Sam reacted 🥧: I'll bring the pie.", in the shape of today's "Sam loved: …".
20. **The emoji test decides Part B.** If either phone can't do it as drawn, this plan comes back to Caleb with what was found, and nothing else waits for it.
21. **If B is held up, the rest goes ahead.** The Join takes C alone, and B gets a pull request of its own later. It doesn't run beside `search-1` C, because both change the chat's files.
22. The same rule now covers the whole app (Caleb, Dec 27; `hidden-plan.md`). The two grey crew chat lines stay, for a group whose Rounds+ ended.

## What needs Caleb

| When | What |
| --- | --- |
| Done, Dec 27 | His yes to this amendment. It covers copying the approved boards into `design/`, and adding Google's emoji picker library (`androidx.emoji2:emoji2-emojipicker`) to the Android app |
| The emoji test | About ten minutes with his iPhone, and the same with a real Android phone |
| The Close of each piece | The phone steps |

## Parts

| Part | What it builds | Branch | Starts after | Done when lines |
| --- | --- | --- | --- | --- |
| `limits-1` A | The limits on the server | `limits-1/server` | done, PR 166 | 1, 3 |
| `search-1` A | The search index and function on the server | `search-1/server` | done, PR 164 | 1, 2 |
| G | Groundwork for both pieces. Own pull request | `limits-1/groundwork` | nothing, it can start now | |
| `search-1` A2 | Search asks for Rounds+. Own pull request | `search-1/plus-only` | nothing, it can start now | `search-1` 2, 3 on the server |
| `limits-1` T | The emoji test on real phones, and its note. Never merged | `limits-1/emoji-test` | nothing, it can start now | |
| `limits-1` B | Any emoji | `limits-1/reactions` | G pushed, T passed on both phones | 4 to 6, 8, 9 for reactions |
| `limits-1` C | Polls, wishlist, Find a date and the crew chat's lines | `limits-1/screens` | G pushed | 2, 4, 5, 7, 9 for the rest |
| `limits-1` Join | Merges B and C. One pull request "Limits 1 · Rounds+ opens the limits" | `limits-1/limits` | B and C pushed (Decided 21) | |
| `limits-1` Close | Full checks, review, phone steps | `limits-1/close` | the Join merged | all |
| `search-1` B | The glass on the Events tab, the search page, results, the place sheet. No pull request of its own | `search-1/screen` | G pushed | `search-1` 3 to 5, 7 |
| `search-1` C | The glass in the crew chat, and opening a message in its chat. One pull request with B in it, "Search 1 · Search" | `search-1/open-result` | B pushed; A2 and the `limits-1` Join in `dev` | `search-1` 3, 5 to 7 |
| `search-1` Close | Full checks, RLS audit, review, phone steps | `search-1/close` | C merged | all |

G, A2 and T start together. Then `limits-1` C and `search-1` B run side by side, with `limits-1` B beside them once T has passed. `search-1` C comes after `limits-1`, because both change the same chat files.

**How to read "Owns".** A part changes only its own files, their tests at the same path under `test/`, its board shots and goldens, and its part note in `docs/sprints/`. The strings file and `docs/built-boards.json` are the two every part adds to, each in one block of its own. Each thread checks its list against `dev` first and says if they differ. The lists were checked against `dev` at `b3bacaa`.

### Part G · Groundwork

- **Builds:** what `limits-1` B and C and `search-1` B all stand on. No new screen.
- **Owns:**
  - `docs/sprints/limits-search-plan.md` (this plan) and `docs/sprints/2.0-plan.md`, committed unchanged from the project files.
  - `design/`: the 49 boards above with their dark twins, the six motion boards, and `INDEX.md` and `index.json`. Copied by script from the canvases as they are then; nothing drawn by hand.
  - `lib/core/config/`: a group's limits (new files), read from `group_limits`.
  - In `lib/features/chat/`: `chat_providers.dart`, and the crew chat's keep days in `chat_thread_controller.dart` and `chat_body.dart`.
  - `test/support/`: the fake for a group's limits.
- **Gives the other parts:** one provider for a group's limits: whether it has Rounds+, any emoji, the three numbers, and the crew chat's keep days, `locked_before` and `clears_at`.
- **Notes:**
  - Read it again when `group_passes` changes live, when a screen that uses it opens, and when Rounds comes back to the front. A pass that runs out by time sends no change.
  - A one-off has no group, and neither does someone in no group: they keep reading `app_config`.
  - Don't use `with_plus` in the answer. It was for the lines that are gone.
  - **The crew chat's copy on the phone** is thrown away when it has no clear date. A kept chat has none (`keep_days` is null), so without a change every Rounds+ group would lose its offline crew chat. Messages at or before `locked_before` leave the copy too.

### `search-1` Part A2 · Search asks for Rounds+

- **Builds:** `search-1` Builds 5.
- **Owns:** one new file in `supabase/migrations/`, `supabase/tests/search_test.sql`, and the search checks in `supabase/tests/plus_limits_test.sql`.
- **Gives the other parts:** `search_group` answers as before for a group with Rounds+, its days of grace included. Otherwise RD105 `plus_only`. RD001 and RD006 still come first.
- **Notes:**
  - Start from `search_group` as `20261225234000_search_skips_locked.sql` has it, and change only this. The check is `group_has_plus`, asked after the membership check, so someone outside the group learns nothing.
  - Date the migration after every one in `dev` and in open pull requests. PR 174 has `20261226060000`.
  - The old tests search free groups. Give those groups a pass and keep every check they make; don't drop any. Add: free, on, grace, ended, refunded, another group's pass, and someone who isn't a member.
  - No released app calls `search_group`, so nothing breaks for people on 1.6.
  - Run `/rls-audit` on it.

### `limits-1` Part T · The emoji test

- **Builds:** a throwaway branch, as `act-0` was. Nothing ships from it.
- **Answers, on a real iPhone:** does the keyboard open on emoji straight away; what happens when the emoji keyboard is turned off in Settings, and with another company's keyboard; does one tap give exactly one emoji, for skin tones, flags and families too; is the keyboard's height known in time for the message to lift with it.
- **Answers, on a real Android phone:** does Google's picker show inside the app's sheet, scroll smoothly and follow light and dark; the same check on what one tap gives; how much it adds to the app's size.
- **Owns:** only its note, `/mnt/project-files/limits-1-emoji-test.md`: a yes or no for each question, and how to build it.

### `limits-1` Part B · Any emoji

- **Builds:** Builds 3, Motion 74, and the notification's words.
- **Boards:** `V2ReactMore` to `V2EmojiWho`.
- **Owns:**
  - In `lib/features/chat/`: every `chat_reaction*.dart`, `chat_reacting.dart`, every `chat_hold_*.dart`, `chat_held_message.dart`, `chat_held_rows.dart`, `chat_who_reacted_sheet.dart`, `chat_repository.dart`, `supabase_chat_repository.dart`, `supabase_chat_changes.dart`, and the reactions in `chat_thread_controller.dart`. New files for the picker.
  - `lib/core/theme/chat_reaction_amounts.dart`, `lib/features/whats_new/cards/react_reply_picture.dart` (it draws the same reactions), `test/support/fake_chat_repository.dart`.
  - The keyboard on iPhone (new Swift files in `ios/Runner/`, and the Xcode project) and the picker on Android (new Kotlin files, and one line in `android/app/build.gradle.kts`).
  - `reactionKey` in `supabase/functions/send-push/words.ts`, its test, and the words file made from the strings.
- **Leaves alone:** `chat_message.dart` and `chat_rows.dart` (`photos-2` A's), and `chat_body.dart`.
- **Notes:**
  - Send the emoji itself as `reaction`. RD105 means the group has no Rounds+: read the limits again and say nothing. 23514 means it isn't one emoji.
  - An event chat goes by its event's own group, not the selected one. A one-off's event has none, so it has the six.
  - Send an emoji as the keyboard gives it. A heart with and without its color mark are two texts: count them as one on the phone.
  - After Rounds+ ends, your own emoji can still be taken back or swapped for one of the six. The way in is the hold menu, where it shows lit until you do.
  - `act-1` B and C also change the Xcode project, `MainActivity.kt` and the Gradle file. The second to merge keeps both sides.
  - The test machine's font has no emoji, so the goldens can't prove how one looks. Say so in the note, and check it on a phone.

### `limits-1` Part C · The other limits

- **Builds:** Builds 4 to 7 on the phone, Motion 75.
- **Boards:** the rest of the list above.
- **Owns:**
  - `lib/features/chat_poll/`: `chat_poll_sheet.dart`, `chat_poll_choice_fields.dart`, `chat_poll_view.dart`.
  - `lib/features/birthday/wishlist/yours/`.
  - `lib/features/poll_form/`, `lib/features/poll_answers/`, and in `lib/features/poll/`: `poll_day_row.dart`, `poll_vote_card.dart`, `poll_pick_card.dart`.
  - In `lib/features/chat/`: `chat_line.dart`, `chat_line_words.dart`, `chat_notice_row.dart`, `crew_chat_empty.dart`, `chat_thread_view.dart`, `chat_body.dart`.
- **Leaves alone:** `chat_rows.dart` and `chat_message.dart` (`photos-2` A's), Secret Santa's lists, a friend's view of your wishlist, and the date poll's card in the chat, which already folds.
- **Notes:**
  - The wishlist's number is the person's own best from all their groups, and `group_limits` gives it for any of them.
  - The locked line's day is `clears_at` from the group's limits. The warning is a system message, `chat_clearing`, with its own `clears_at`; it stays after a renewal, so its words start "Without Rounds+".
  - Tapping the locked line calls `openRoundsPlus`, which PR 171 (photos) adds. If that isn't in `dev` yet, the Join wires it up. Until `plus-1` builds the Buy screen it opens Group settings.
  - `V2DaysFull` is a free group and looks as today: it is there to prove nothing was added.

### `limits-1` Join and Close

- **The Join owns** any conflict between B and C, `lib/l10n/generated/`, and the one pull request, with every golden it changes under "Look changes".
- **The Close** runs the full checks on `dev` and a `reviewer` pass against this plan, and writes the phone steps, the piece's note and `docs/HANDOFF.md`. On staging, `set_test_plus` turns a group's Rounds+ on and off to watch each limit follow.

### `search-1` Part B · The search page

- **Builds:** Builds 1 on the Events tab, Builds 2 and 3 but for opening a message, and Motion 76 from the Events tab.
- **Boards:** `V2SearchHiddenEvents`, `V2SearchFromEvents`, `V2SearchEmpty` to `V2SearchLarge`, `V2SearchPlace`.
- **Owns:** `lib/features/search/` (new: the glass, the page, its repository, the place sheet), `lib/core/navigation/app_routes.dart` and `app_router.dart` (the search route), `lib/features/events/events_screen.dart` (one line: the glass), its amounts and icon in `lib/core/`, `test/support/` (its fake).
- **Gives C:** the glass as a widget, and one call that opens a found message, a stand-in until C fills it.
- **Notes:**
  - What `search_group` gives is in `docs/sprints/search-1-part-a.md`, "For the other parts". Which words to mark is the phone's to work out.
  - `photos-2` C owns all of `lib/features/events/`. If it is being built at the same time, leave the line in `events_screen.dart` to C here.

### `search-1` Part C · Opening a message

- **Builds:** the rest of Builds 1 and 3, Motion 77, and Motion 76 from the crew chat.
- **Boards:** `V2SearchHiddenChat`, `V2SearchFromChat`, `V2SearchResultsChat`, `V2SearchFoundCrew`, `V2SearchFoundEvent`, `V2SearchGone`.
- **Owns:** in `lib/features/chat/`: `chat_jump.dart`, `chat_jump_glow.dart`, `chat_new_below_pill.dart`, `chat_top_bar.dart`, `chat_body.dart`, `chat_thread_view.dart`, `chat_screen.dart`, `chat_thread_controller.dart`, `chat_repository.dart`, `supabase_chat_repository.dart`; the chat routes in `lib/core/navigation/`; and everything B owned.
- **Notes:**
  - Today's jump reads back page by page and gives up after 20 pages of 100. A found message can be years back, so the chat opens on the messages around it and reads on in both directions from there.
  - The round arrow goes to the newest. A chat opened in the past must not mark everything as read, and must not replace the phone's copy of the newest page.
  - "Chat clears 30 days after the event" on the boards is `photos-2`'s. Until it is built the notice reads as today.

### `search-1` Close

The full checks on `dev`, `/rls-audit` over search again, a `reviewer` pass against this plan, a timed search on staging, the phone steps, the piece's note and `docs/HANDOFF.md`.

## What else changed with this

- `2.0-plan.md`: its features table, its Free column and Decided 11 said search is for everyone. Corrected Dec 27 to match. The Groundwork commits that file too if the repo's copy still has the old lines.
- `/sprint` looks for `docs/sprints/<piece>-plan.md`, and this plan holds two pieces. Hand each thread the path.
