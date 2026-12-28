# Decisions not yet in the plan

What was decided while building that a later sprint must know and the source docs don't say yet. Part of the hand-off: `/handoff` adds a sprint's new ones, and takes one out once the source doc has it.

From Photos piece 2 (the plan's Decided list with amendment 1, Caleb's calls of Dec 25, 27 and 28, and the decisions in `docs/sprints/photos-2.md`):

- **An event's cover is free for every group; other photos are Rounds+.** A free group has one picture on an event (`event_photos.free`), replaced and deleted with the cover. It is never counted as a photo or listed in the album until the group has Rounds+ (C17). Anything new that counts or lists photos leaves the free ones out the same way.
- **Everything that shows a cover uses `EventCoverPicture(eventId)`,** and everything that sets one calls `pickEventCover` (`lib/features/photos/cover/`). All covers come in one read, `eventCoversProvider`. A screen of cards waits for `eventCoversKnownProvider`, which gives up after three seconds (Z1), so covers never hold a screen back.
- **How long an event's chat is kept has one answer,** `event_chat_keep_days` on the server and `eventChatDaysProvider` on the phone: 30 days with Rounds+, 7 without. Nothing else counts the days itself.
- **Rounds' own cards in a chat** are system lines with a shape held by a check, at most one of each per event (`photos_ask`, `photos_last_call`). An app that doesn't know one leaves it out.
- **A notification kind is added to the newest list.** Two migrations each wrote the whole list and the later took the other's kind out, with no conflict in Git. Start from `20261228040000_photo_ask_and_pass_split_kinds.sql` or whatever is newer.
- **A guest from outside the group has no photos,** so nothing asks them for any (Z5). `event_audience` has guests in it; join `group_members` when a message is only for people who can act on it.
- **The app needs `event_chat` in what `group_limits` answers,** so 2.0's migrations are live before its app is.
- **The scratch Postgres misses ownership errors:** renaming a policy on `storage.objects` passes there and is refused by Supabase. A migration that touches storage or auth is tried on a real local Supabase, which runs in a cloud thread (`dockerd`, then `supabase start`).

From Search piece 1 (the plan's Decided list with amendment 1, Caleb's calls of Dec 25 and 27, and the decisions in `docs/sprints/search-1.md`):

- **Search is one server function,** `search_group(group_id, query)`. It runs with the owner's rights, so every rule about who sees what is written inside it. A new rule that hides an event, a message or a place from someone is added there too, in the same migration, with a line in `supabase/tests/search_test.sql`. It refuses a group without Rounds+ (RD105), after checking the caller is in the group.
- **What search will look at next needs its own index** and its own yes: event notes, poll questions, one-offs and search across groups are out (the plan's "Not yet").
- **The glass is `SearchGlass`** (`lib/features/search/`), shown where `hasSearch` says so. It hides and shows like every other thing only Rounds+ gives.
- **A chat can open on any message,** not only its newest: `showAround(messageId, wanted: …)` on the thread, reached through `FoundMessageOpener`. `wanted` says whether anyone is still waiting, and a caller always passes it (Z1). Whoever opens a chat at its newest calls `openedAtNewest()` (Z2).
- **A chat can be "in the past"** (`state.past`): an old stretch is laid out, nothing is marked read, new messages wait for today, and every live change reads that stretch again (Z3). Anything new in the chat has to work in both places.
- **`chat_thread_controller.dart` (957 lines) and `chat_body.dart` (926) are at the 1,000-line limit.** The next feature that adds to either splits it first; reading the past is the natural piece to move out.
- **A test can run the app's own repositories against the local stack:** `test/local_stack/`, tag `local_stack`, skipped by a plain `flutter test`. Start the stack with `supabase start`, reset it with `supabase db reset`, then `flutter test --run-skipped --tags local_stack test/local_stack/search_local_stack_test.dart`.

From Hidden piece 1 (the plan's Decided list, Caleb's calls of Dec 27, and `docs/sprints/hidden-1.md`):

- **A free group never sees Rounds+ outside the Buy screen** (Caleb, Dec 27: "stay hidden, only the buy screen of Rounds+ will show what it has to offer"). What it can't use isn't there: no lock, gap, grey row or word. The way in will be one plain Rounds+ row in Group settings (`plus-1`). There is no shared locked state any more, and nobody builds one.
- **A group whose Rounds+ ended is told only where something of its own stopped or is about to go:** the plain line over its photos, with no button (Caleb, Dec 27), and the crew chat's two grey lines.
- **Every sentence that says Rounds+ or Renew is on a list** in `test/l10n/rounds_plus_words_test.dart`, with the files that may show it. A new one is added there on purpose, in the change that writes it, and `test/features/rounds_plus/free_group_sees_nothing_test.dart` walks a free group's screens looking for them.
- **Something only Rounds+ gives shows and hides like the App icon row:** `WhileShown` round it, and `groupHasPlusProvider`, which answers from what the phone remembers, so nothing pops in late.

From Raised limits piece 1 (the plan's Decided list with amendment 1, Caleb's calls of Dec 27, and the decisions in `docs/sprints/limits-1.md`):

- **A free group is never told what it doesn't have** (Caleb, Dec 27): no line, lock, card or hint about Rounds+ at a limit, and nothing for a screen reader either. At a limit Add just goes. What only a Rounds+ group has, such as the seventh reaction spot and search's glass, is hidden, not locked. The two grey crew chat lines are the one exception, and only a group whose Rounds+ ended sees them.
- **A limit is asked for in one place.** On the server `group_limit(group_id, key)` reads `app_config`'s key, or its `plus_` key while `group_has_plus` says yes; a new raised limit adds a `plus_` key and reads through it. On the phone it is `lib/core/config/group_limits_providers.dart`: `groupLimitsProvider(groupId)` for the numbers, `groupHasPlusProvider(groupId)` for "show what only Rounds+ has" (it answers first from what the phone remembers), and `WhileShown(listen: liveGroupLimitsProvider(groupId))` round any screen that uses either. With no group (a one-off, someone in no group) read the `app_config` providers as before. Nothing reads `with_plus`.
- **When Rounds+ ends, nothing is taken away at once:** limits go back, what is over them stays and can't be added to, and a screen over its limit loses only Add. Crew messages older than a year lock and open again on renewal; they are deleted 60 days after the pass ended and never sooner than 14 days after the `chat_clearing` line. A later paid thing follows the same shape.
- **Lists fold at the free numbers** (C1): a poll's card past six choices, a wishlist past ten links, Everyone's answers past five days. The shared pieces are `FoldLine` (`lib/core/widgets/button/fold_line.dart`) and `MovesAlong` (`lib/core/widgets/motion/moves_along.dart`).
- **A sheet can pin its title:** `showAppSheet(pinnedHeader: true)` keeps the header put and hands the scrolling to the content (C2). New poll is the only caller so far.
- **A size motion under Reduce Motion takes its new size at once, by a curve that jumps,** never by a zero duration, which fails a check inside Flutter: `ReduceMotion.plan(...)`, then `curve: grows.moves ? grows.curve : const Threshold(0)`. The bring list's Add tile had the zero and was fixed at the close (Z4).
- **A widget that fades between two looks keeps one wrapper in both,** or keeps the fade's state with a key, as `ChatEmojiSpot` does since the close (Z1). Changing the wrapper's type starts the child afresh and the fade never plays.
- **The phone's emoji keyboard is behind one interface,** `EmojiKeyboard` (`lib/features/chat/chat_emoji_keyboard.dart`): a hidden text field on iPhone (`ios/Runner/EmojiKeyboard.swift`, public calls only), Google's `emoji2-emojipicker` as a view on Android. Tests use `test/support/fake_emoji_keyboard.dart`. The test font has no emoji, so a golden can't show one.
- **`openRoundsPlus`** (`lib/features/photos/locked/open_rounds_plus.dart`) has one caller since `hidden-1`, the crew chat's locked line, which is over the tabs. From a screen that covers the tabs it goes to the group's settings and doesn't push (J1). `plus-1` B points it at the Buy screen and can move it.
- **Trying a paid rule on staging:** `set_test_plus('<group id>', 'lapsed')` is a group whose Rounds+ ended; `'off'` is a group that never had it, and its year-old crew messages are cleared that night like any free group's.

From Menus piece 1 (the plan's Decided list, Caleb's calls of Dec 27, and the decisions in `docs/sprints/menus-1.md`):

- **Choices in a sheet or a menu are rows in one bordered list** (Caleb, Dec 27: "Yes, everywhere"): `AppMenuList` round `AppMenuRow`s, in `lib/core/widgets/sheet/`, with the text field's 2px `fill` edge, no ground, plain `text-muted` icons and a 1px `border` line between rows. Never a stack of separate filled boxes. `AppSheetActions` is the same list for a plain ··· menu. A row's end is a tick, a count or a switch (`end`), or a button with its own tap (`endButton`, `AppMenuRowButton`); a row that can't be picked now passes `disabled`; someone's own words pass `titleMaxLines`, and everything else wraps.
- **Colored marks stay, plain icons lose their box** (Decided 2 to 5): a group's letter, a circle's mark, the one-off ticket, the date on Which event? and a pay way's letter keep their tile, and ticks, circles and switches stay as they were. A picked row gets no fill; only the group menu's row fills for a moment as the app switches (Motion 18).
- **Side-by-side boxes on a sheet are `surface` with the same 2px `fill` edge, and `plum`, edge and all, once picked** (`AppPickTile`, `TileInk.at`; boards approved by Caleb, Dec 27). A tick or an icon sits on the title's row, never on a row of its own (his canvas comments, Dec 27). A stepper on a sheet has the same edge and `fill` buttons. The pick tile's `pill` and `card` looks, on a screen, are unchanged.
- **A design file with Caleb's yes is changed by script,** in one commit that starts "Design:", because the edit hook refuses `design/` either way (A11). The close did the same for the lines its review found (Z2), on his "Yes, both" of Dec 27.
- **The boards for this look are on the canvas only** ("Rounds · Events and RSVP", Planned: `V2LookMenu`, `V2LookRepeats`, `V2LookRepeatsCustom`, `V2LookNew`, `V2LookTransfer`, `MotionTileLook`). Every screen it changed had shipped, so the goldens decide (`docs/board-shots.md`), and `design/` keeps the old pictures until `/board-shots` runs after 2.0.

From Photos piece 1 (the plan's Decided list, Caleb's calls of Dec 24 and 25, and the decisions in `docs/sprints/photos-1.md`):

- **Photos are Rounds+ only and are never messages** (Caleb, Dec 24; Decided 1 and 4): a photo is a row in `event_photos` and two files in the private bucket `event-photos`, tied to its event. `public.group_has_plus` decides adding, in `start_event_photo` and again in Storage's own rule. Seeing follows the event: active members of its group who can open it, less the people they blocked. Once Rounds+ has ended photos can be seen and saved, and adding stops. Nobody writes `event_photos` or the bucket's files except through `start_event_photo`, the upload and `finish_event_photo`; only `clear-photos` deletes files.
- **An event is two pages, Details and Photos** (Caleb, Dec 25; Motion 60): nothing new is added to the event's scroll by default. `EventPages` holds both, and who gets a Photos page is one rule, `lib/features/photos/event/event_photos_access.dart`. An upcoming event in a group that never had Rounds+ looks as it did before.
- **Everything that draws a photo uses the shared tile and grid** (`lib/features/photos/shared/`), reads through `lib/features/photos/data/photo_reads.dart`, and opens a photo with `openPhoto(tile, photo)`; a `PhotoPlacesScope` round the tiles is what lets the photo fly from and back to its tile (Motion 53). Pulling to close is one move, with no stop between the drag and the return (Caleb, Dec 25): the same holds for any later drag to close.
- **Adding goes through one app-wide queue,** `photoUploadsProvider`: it makes each photo smaller (2048 and 480 pixels on the long side, JPEG), uploads two at a time, waits offline and drops everything when someone else signs in. `photos-2`'s ask card, collage and cover add through it; a cover from a new photo waits for its key on `landed`, then calls `set_event_cover`.
- **A status pill sits on the title's line,** never on a row above it (Caleb, Dec 25): `PastEventHeading` and the locked card have it. The date poll's "Picking a day" pill follows in its own fix.
- **A sheet takes its dimming from the screen that opened it** (J4, `lib/core/widgets/sheet/app_sheet_route.dart`), so a screen that keeps dark, as the open photo does, gets the dark scrim on a light phone.
- **The older screens' board shots draw a group that never had Rounds+** (J1, `FakeEventPhotos.free()`), so shipped goldens don't gain the switch, the Album card or the Album row. `FakeEventPhotos()` alone gives every group Rounds+. A later Rounds+ piece does the same for what it adds.
- **The way to the Buy screen is one function,** `openRoundsPlus` in `lib/features/photos/locked/open_rounds_plus.dart`: `plus-1` points it at the Buy screen. Since `hidden-1` nothing on photos or app icons calls it.
- **Error codes:** photos took RD100 to RD104, `limits-1` RD105; RD097 to RD099 were left free. The next free code is whatever the latest migration says, not this piece's header.
- **Each piece's boards and board shots end the same five files** (`design/INDEX.md`, `design/index.json`, `docs/built-boards.json`, `test/board_shots/board_shots.dart`, `lib/l10n/app_en.arb`), so two open pieces always conflict there. Keep both, `dev`'s first, and key motions by their file, not their number.

From 1.6.0's release prep (Dec 23):

- **Release prep merges `main` into its branch,** keeping `dev`'s side, when a website hotfix has gone into both as separate commits. Otherwise the release pull request conflicts. First check that `dev` has everything `main` does. Merge the prep with a merge commit, not a squash, or the conflicts come back.
- **`AppConfig.versionName` drops a zero patch:** "1.6" for 1.6.0, "1.6.1" for 1.6.1. The server is told the installed version, not this.
- **1.6's What's new cards** are React and reply, Crew chat, Plans from a message and A card for every birthday. Nudge became an Also new line, "Mute the crew chat on its own" went, and the @ line says mentions get past a mute (`notify-1`).

From Chat piece 7 (Caleb, Dec 19 to 22, and the decisions in `docs/sprints/chat-7.md`):

- **The open chat owns its cards** (`ChatRoomCards`, held by `ChatThreadController`): a page of messages is read together with its cards, and waits for new ones at most `LoadingTiming.quietFor`. Anything new that shows as a card in a chat is read there, not by its own widget, so nothing swaps in after the chat opens. The cards go when the chat closes.
- **A grey line's page opens over the chat** (Motion 52; Caleb, Dec 19, in place of his Dec 15 call): the bring list and a cost sit under the event chat's own path, and Back returns to the chat. A later line that opens a page does the same (`overEventChat`).
- **Only the bring list glows** when opened from a grey line; a cost doesn't (Caleb, Dec 22, in place of the plan's Builds 13).
- **Opening a card into its event stays as built,** keyboard up included: Motion 50 was drawn and not taken (Caleb, Dec 19).

From Birthday piece 3 (the plan's Decided list, Caleb's yes on Dec 17, and the decisions in `docs/sprints/bday-3.md`):

- **A chip-in is the server's secret from the birthday person,** like the plan it hangs off: `birthday_chip_ins` and `birthday_chip_in_shares` are read only through `sees_birthday_plan`, and written only through `start_chip_in`, `chip_in`, `undo_chip_in`, `change_chip_in` and `cancel_chip_in`. One per plan; whoever starts it is the organiser, and only they change it, or cancel it while nobody else has marked paid (`RD090` to `RD093`; the next free code is `RD094`).
- **Rounds never moves the money and the chip-in never touches Money:** nothing is written to `expenses`, `expense_shares`, balances or the bell. Friends pay the organiser through the organiser's current pay links (money-1's pay way tiles); a share is only ever marked paid, and the total is the sum of the shares. Over the target the bar stays full.
- **A wish is the chip-in's gift when their links match** (Decided 8, C2: trimmed, lower-cased, without `http://`, `https://`, a leading `www.` or trailing slashes): `plan_wishlist` gives it the state `chip_in`, ahead of a claim, and `claim_wish` refuses it with `RD089`.
- **The chip-in fills and pops** (Caleb, Dec 18, on the simulator; PR 131): the amount and its line share one line, the bar grows to every new total, and reaching the target plays a pop with the card's confetti, once, only on the open chip-in and never with Reduce Motion. Motion 33 on the canvas doesn't draw the pop.

From Birthday piece 2 (the plan's Decided list, Caleb's yes on Dec 17, and the decisions in `docs/sprints/bday-2.md`):

- **All of Birthday autopilot ships in 1.6.0, with 1.6.1 for Android** (Caleb, Dec 18): it is the last thing 1.6.0 takes; then work turns to Rounds+ for 2.0.
- **A wishlist is one per person, for every group,** separate from Secret Santa's (Decided 2), up to `wish_links_max_count` links with Santa's link and name rules. Friends read it only through `plan_wishlist`, during a plan they see (`sees_birthday_plan`); it is not on a member's profile the rest of the year.
- **Claims belong to a plan** (one group, one birthday), and are the server's secret from the owner: `plan_wishlist` gives each wish as `open`, `taken` or `yours`, never who. Nobody writes `wishlist_claims` from the phone; only `claim_wish` and `unclaim_wish`. A leaver's claims in that group go; removing a wish takes its claims, telling nobody.
- **Golden-failure images are never committed:** `.gitignore` ignores `**/failures/` (the close).

From Birthday piece 1 (the plan's Decided list, Caleb's yes on Dec 17, and the decisions in `docs/sprints/bday-1.md`):

- **A birthday plan is the server's secret** (Builds 2): the birthday person never reads `birthday_plans` or `birthday_card_notes`, before or after the day, only their sent cards through `birthday_cards()`, less notes by people they blocked. Friends read through `sees_birthday_plan` (and `seen_birthday_plans`, which names authors who have since left). Nobody writes either table from the phone. `bday-2` and `bday-3` hang their rows off the same plan and the same rule.
- **The day is the server's:** `queue_birthday_plans` works out each plan's stage in the plan's zone, fixed when it opens (Decided 4, A6, A10); Home's cards follow `stage`, not the phone's clock.
- **The birthday card ships in 1.6.0** (Caleb, Dec 18, after the close): `20261224040000_birthday_plan_in_1_6.sql` sets `birthday_plan_min_app_version` to "1.6.0".
- **The birthday pushes have their own version gate,** `birthday_plan_min_app_version` ("1.7.0" in the committed migration, "1.6.0" from 1.6.0's release prep): phones at or above get the heads-up, last call and day's pushes and lose the week-ahead `birthday` push; phones below keep the week-ahead push, get none of the new ones, and the card push says "Update Rounds to open it". The screens don't check the version.
- **The Birthdays switch is the birthday person's own** (A2, as Sprint 11): with it off their plan still opens and the card still goes, but friends get no birthday pushes and the crew chat no line. The card push is on the always list.
- **The envelope is the after-Home gate's first show** (`order` 0, ahead of the tour's 10 and What's new's 20), remembered per person and plan on the phone (`birthday_envelopes.<personId>`); a return to the app or a push tap brings it up once Home is on top (`BirthdayEnvelopeWatch`).
- **Motion 49 is the one card motion;** Motion 27 stays in `design/` marked replaced, not built.
- **The plan page's rows are one list** (`lib/features/birthday/plan/plan_rows.dart`): `bday-2` and `bday-3` add a row each. A crew chat draft can be offered to a room through `ChatDraftOffers`.

From Sprint 18 (the plan's Decided list, and the decisions in `docs/sprints/sprint-18.md`):

- **A profile may have no birthday** (Caleb, Dec 13): month and day both set or both empty (`profiles_birthday_whole`). Anything new that reads a birthday must allow none: birthday lists, tiles, reminders and the calendar feed skip that person, and the app sends them to Your profile before they land. A crew member with none reads month and day 0 with `CrewMember.hasBirthday` false.
- **A web guest keeps an answer by proving an email,** never by an account made on the web (Caleb, Dec 11). `event_guests.proven_email` is read only by server functions and the guest's own page; the host never sees it. The app claims proven rows after every sign-in (a confirmed email only) and through "Answered an invite on the web?".
- **The website's pages pick their Supabase project by address** (`web/js/config.js`): roundsapp.net the live project, any other https address (Pages' preview of `dev`) staging, plain http the local stack. The guest page and the `/e/*` Pages Function follow the same rule. Every page key there is a publishable one.
- **The guest token never rides in a URL a page requests:** the `guest` function reads it from `X-Guest-Token` or the POST body, and ignores `?token=` (the close).
- **Edge Functions reach staging with the merge into `dev`** (`supabase/config.toml` declares each, with `verify_jwt`); only their secrets are set by hand, per branch.

From Tour piece 1 (the plan's Decided list, Caleb's yes on Dec 17, and the decisions in `docs/sprints/tour-1.md`):

- **The tour is one list,** `lib/features/tour/tour_stops.dart`, at most nine stops (Caleb, Dec 16), each an entry, two strings and one `TourAnchor` round a real control; `scripts/check_tour.py` holds it, and raising the cap is Caleb's call. Every plan has a "Tour:" line, and release prep runs the pick again (`docs/tour-pick.md`).
- **The tour only points** at a tab's first screen, the top bar or the tab bar, never inside a pushed screen, a sheet or a chat. Adding a stop never brings the tour back to anyone.
- **The memory is per person on the phone** (`tour_offer.<personId>`, `due` or `done`), owed only when a first group lands through `SetupGate.groupEntered`, done the moment the offer appears, forgotten on sign-out and delete account. No server table.
- **The after-Home gate has two doors,** `AfterHomeDoor.coldStart` and `afterSetup` (Home's first arrival after setup, 1.5 s after Home shows, `TourOfferTiming.afterHomeShows`, over "You're in" (Caleb, Dec 18, PR 122), with nothing open over Home). One show per open; the tour's offer is `order` 10, What's new 20. A later show (bday-1's envelope, `order` 0) takes the door and decides whether to rise.
- **`Tip`** is the 20th design-system component (`design/system/components/Tip/`, `lib/core/widgets/tip/`); the `Window` has an optional second, plain button (`WindowButtons`).
- **A tab bar item's `around`** wraps its icon and label, not the whole cell (the close); a tab stop's spot reaches `space-3` past them.

From What's new piece 1 (Caleb, Dec 16, and the decisions in `docs/sprints/whats-new-1.md`):

- **Every store release, hotfixes included, gets preview cards, for good** (Caleb, Dec 16, 12:31 AM Central). The release check fails a release whose notes have no `###` card under "Preview cards" or whose `whatsNewVersion` in `lib/features/whats_new/release_cards.dart` isn't `pubspec.yaml`'s. Release prep removes the last release's card strings and pictures with the new set.
- **At a cold start the deck is already in place as the launch lifts, with no beat and no rise** (Caleb, Dec 16, after the simulator walk); from Settings it rises. The plan's Decided 8, Done when 1 and Motion 46's launch half are replaced.
- **The after-Home gate** (`lib/core/after_home/`) shows at most one thing per plain cold start, lowest `order` first; What's new is 20. `tour-1` joins ahead of it with one line in `afterHomeShowsProvider`.
- **`whats_new_seen`** holds the last version shown, per phone, read before the first frame with `launch_seen`; a phone with `launch_seen` and nothing here counts as from before 1.6.
- **`Window`** is a design-system component (`design/system/components/Window/`, `lib/core/widgets/window/`) for something to read over the blurred app; a task stays a Sheet.

From Notifications piece 1 (the plan's Decided list, Caleb's yes on Dec 16):

- **The always list** (`supabase/functions/send-push/always.ts`) is the one place a push gets past a Rounds mute or switch: a mention, and a change or cancel of a plan the person said Going or Maybe to, read as the push is sent. A later always item is one entry there; `notify-2` and `notify-3` call `isAlways` before their switches and levels. Leaving the group or circle, a block, the phone's settings and the crew chat's app version still win.
- **A one-off's mute counts as a group mute** for its host and a claimed guest. Maybe counts as going.
- **The build's defaults A1 to A7 stand** (Caleb, Dec 16, 5:22 PM Central, "approved"): the Mute lines say "going" though Maybe counts too, and the mention limit counts from the sender's last mention of you in that chat, pushed or held.
- **The mention limit lives in `notify_people`,** because only the database knows a chat's mute: `mention_breakthrough_minutes` in `app_config`.

From Chat pieces 4, 5 and 6 (Caleb, Dec 14 to 16, and the decisions in `docs/sprints/chat-4.md`, `chat-5.md`, `chat-6.md`):

- **Event chats stay about their event** (Caleb, Dec 15): an event's chat offers only Add to bring list and Split it, in the hold menu and the chips; Make an event and Start a date poll are the crew chat's, by holding a message, a chip, or its + (Caleb, Dec 16). An event's chat + offers Poll alone. The committed plans still say otherwise; this wins.
- **A plan made in a chat is a `system` row** with `data {line, actor_id, actor_name, source_id, made_id}`, `line` one of `bring_added`, `cost_split`, `event_made`, `poll_started`, ids only (no title, label or amount), one per thing made. The crew chat's + writes it with no `source_id` (`mark_made_in_crew_chat`). Only the server writes these lines.
- **Cards only for things you answer:** an `event_made` or `poll_started` line becomes a live card where the reader can see the event (`chat_card_events`, at most 50 ids a call); bring list items and costs stay grey lines. No new message kind, so an older phone shows the line.
- **A called-off date poll's card reads "Cancelled. Nothing to vote on any more."** (Caleb, Dec 15).
- **The host is Going on every scheduled event they make,** however it's made, repeats included (Caleb, Dec 15; trigger `events_host_going`). A test that inserts the host's own reply after `create_event` must upsert. A date poll's host has no answer until the day is picked.
- **Reduce Motion** reads both the iPhone's flag and Android's (`ReduceMotion.isOn`, PR 105).
- **The Events list doesn't update live** when a friend makes something; it shows on the next load (Caleb, Dec 15: fine for now).
- **Error codes:** RD072 to RD077 (piece 4) and RD080 (piece 5); RD078, RD079 and RD081 to RD084 are free but were set aside. The next free code is **RD085**.

From Nudges piece 1 (Caleb, Dec 14 and 15, and decisions A1 to C9 in `docs/sprints/nudges-1.md`):

- **`nudge_all(event_id, asks)`** takes an optional list of `answer`, `pay`, `bring` (Caleb, Dec 14); its once a day counts per host and event whatever was asked. Chat piece 6's card calls it with `array['answer']`.
- **Waiting on shows from the moment the event is made** (Caleb, Dec 15), while anyone is on a list, host only, never on a cancelled event.
- **`nudges.via`** (`one`, `all`, `auto`) records how a nudge was sent; a pay nudge is kind `balance` with the event set.
- **Nudges off** (`memberships.nudges_off`, private like `muted`) keeps the `nudges` row but sends no bell row and no push, for every nudge kind; the host's screen never shows who turned them down.
- **A later push kind a 1.5 phone can't open** goes behind `crew_pushes_min_app_version`, as `event_nudge` does; a 1.5 phone gets an answer-only nudge as `rsvp_nudge`.
- **Automatic nudges** run hourly and send at `auto_nudge_hour` (9) in the event's zone, at most `auto_nudge_max_count` (3) per kind per person; `send_auto_nudges(at)` takes a moment so a test, or staging's SQL editor, can run it at any time.
- **Error codes:** none new; the next free is still RD071.

From Money piece 1 (Caleb, Dec 14, and decisions A1 to C10 in `docs/sprints/money-1.md`):

- **The estimate is written only by `create_event` and `update_event`** (a guard trigger refuses any other write). `update_event` reads null as keep, 0 as clear; `headcount_to_event` and the repeats take no estimate, and `eventFields()` never carries it.
- **The split offer is closed for good** by `events.split_offer_closed_at`: Not this time, a split, or any cost on the event. It lasts `split_offer_days` (3) in `app_config`.
- **Unpaid shares stay in Money until paid, whatever the event's age** (Caleb, Dec 14). Only the split offer card has a time limit.
- **A past event's cost you still owe** opens the pay sheet and reads "Sam paid $48 · you owe $12" (Caleb, Dec 14).
- **The offer card leaves as a join request does** (Motion 12 · Approve a request; Caleb, Dec 14): Not this time slides off and folds, a split folds.
- **An event's day on another phone** is its own day where it is (`splitOfferDay`), not the phone's.
- **For Chat:** piece 4 opens Split the cost with `AppRoutes.split(...)`; piece 5 opens the pay sheet with `showEventPaySheet(context, eventId:)`. Even shares come from `lib/features/money/even_split.dart`, which Add expense now reads too.
- **Error codes:** none new; the next free is still RD071.

From Chat piece 2 (Caleb, Dec 13 and 14, and decisions A1 to E15 in `docs/sprints/chat-2.md`):

- **The crew chat has its own tables** (`group_messages` and the rest), never `event_messages`, and the chat code takes a `ChatRoom` (an event's or a group's), so a later piece adds to both rooms at once.
- **A new card in an event chat is a grey line** (`kind system`, `data.line`), as the poll is, so 1.5 phones leave it out; the crew chat's cards have kinds of their own.
- **Pushes a 1.5 phone can't open are gated by version:** `device_tokens.app_version`, and `crew_pushes_min_app_version` (1.6.0) in `app_config`. A later kind that 1.5 can't open goes behind the same check.
- **Whoever makes an event from a headcount hosts it** (Caleb, Dec 13), not whoever asked.
- **Closing a headcount or poll writes no grey line** (Caleb, Dec 13).
- **A blocked person's mention is dropped without an error** (A7), in both chats.
- **The crew chat's event card opens the event in the Crew tab**, not over the chat: the event page's links are tab routes (Dec 14).
- **The Crew tab's circle tiles are New circle's height**, name over count, faces only on the circle's page (Caleb, Dec 14).
- **Error codes:** piece 2 used RD065 to RD070; the next free is RD071.

From Chat piece 1 (Caleb, Dec 12 and 13, and decisions A1 to E6 in `docs/sprints/chat-1.md`):

- **Chat is one feature, shipped in pieces** (`chat-<k>`), each with its own plan, part notes, note and phone steps, and no `sprint-<n>` tag. Each piece ships its light and dark boards together (rule 8).
- **Rounds draws its own hold menu** (rule 5): six Rounds reactions (painted, never emoji), Reply, Copy, Report or Delete. The message lifts where it sits.
- **Reactions:** `message_reactions`, one per person per text message, written only by `react_to_message` and `take_back_reaction`; a push to the writer only, the first time, never when muted or across a block, and no bell row.
- **Replies and mentions** ride on `send_message` (`reply_to_id`, `mentions`), whose 1.5 call still works. `data.reply_to` keeps a quote's place after its original goes.
- **A message kind the phone doesn't know** reads "Update Rounds to see this". Version 1.5 phones throw on an unknown kind in `event_messages`, so a later piece never adds one there; it uses a grey line (which 1.5 leaves out) or a table of its own.
- **Testing** (Caleb, Dec 13): full suites on GitHub; locally only the tests for what changed, analyze, the checks and goldens.

From Sprint 17.6 (Caleb, Dec 10):

- **The website's pages:** the privacy policy has its own page, `roundsapp.net/privacy`; the minimum age is 18; no analytics and no Google Fonts, so no cookie banner; no governing law or mailing address in the terms.
- **The home page went live in 17.6,** without the create flow, so Sprint 18 builds only what has data: Create an event, the host's page, Your events, the One-offs band and confetti.
- **The site's store links are named once,** in `web/js/site.js`, which the invite page (`web/join/`) reads too. Each badge shows only once its link is public and its official file is in `web/badges/`.
- **Every page shares one header and footer;** a new page takes `css/base.css`, `css/footer.css` and, for words, `css/doc.css`.
- **A web-only change goes into `main` on a `hotfix/` branch** with no release, and the same commit comes back into `dev` in its own pull request.

From Delete group (Caleb, Dec 10, `docs/sprints/sprint-17-delete-group.md`):

- **An owner can delete their group** from Group settings, with members still in, but not while any cost in it has an unpaid share: the row says "Settle up first." It takes Leave group's row and sheet, as no board draws it. Nobody is pushed.

From Sprint 17 (Caleb, Dec 9, and decisions 3 to 18 in `docs/sprints/sprint-17.md`):

- **A guest on the web is known by a private guest token** kept in the browser; only its hash is stored. The tables are `event_guests` and `event_links`.
- **No cost share on the guest page before Sprint 21,** and the guest pages go live with v2.
- **A claimed guest on a group event** reaches that event alone, under One-offs in their selector. Pay links reach a guest only on a one-off.
- **Web guests can claim from the bring list,** and nobody can answer after an event ends.
- **Settling money works per event** for one-offs and for guests on a group event.
- **Make it a round** moves the one-off into the new group, and its guests get no Do it again.
- **Invite to group has no Link row and no Text it** (Caleb, Dec 9): the code with Copy, the QR, and Share alone, plum and full width.

From the V1.5 re-plan and Sprint 16.5 (Caleb, Dec 7 to 8):

- **1.5.0 is the first release.** 1.0.0 is folded into it, and Sprints 16.5 and 16.6 come before Sprint 17.
- **Circles were pulled forward from Sprint 24,** without carpools.
- **The Secret Santa question moves from Sprint 17 to 16.6.**
- **Circle rules:**
  - Costs on a circle event stay inside the circle.
  - When the creator leaves, the person in the circle longest takes over.
  - The creator can delete a circle, and its events stay with its people.
- **Coming back to the app:** under 30 minutes away, it returns to the same screen. Longer, it opens on Home in the same group with any sheet closed. The 30 minutes lives in the app config.
- **New circle's people are white cards** with a plum edge once picked (Dec 8).
- **The Crew tile has no round mark,** as `V2CircleCrew` draws it.

From Sprint 16.6 (Caleb, Dec 8):

- **Build `1.5.0+1`.** A 1.0.0 submission is waiting for review in App Store Connect (Caleb, Dec 9). It becomes 1.5.0 once friends have tested 1.5.0 on TestFlight; nothing of 1.0.0 reaches people.
- **16.5's decisions 7 and 9 stay as built:** the three undrawn circle states, and circle chat reports going to the group's owner.
- **Coming back after 30 minutes or more** opens Home in the same group, with every tab at its root and sheets closed (`AppConfig.homeAfter`). A push tap or link while away wins.
- **"Join Secret Santa?"** sits inside the RSVP card (`AppChoice.below`) on the event page only. It shows once you've answered the RSVP, whatever the answer, and stays, changeable, until the draw: someone who can't come can still be in the swap.
- **The Secret Santa card** sits above Who's coming, and shows once you're in, or to the host.
- **The Secret Santa screen** is for who's in, the wish list and the reveal; "Are you in?" is answered on the event page only, and a Secret Santa nudge opens the event page.
- **The whole Who's coming card** opens the guest list.
- **Picked, I'm in is green (`mint`) and Not this year red (`danger`).**
- **A bring list claim rises and pops,** and nothing on the list jumps on a claim (Motion 20; decisions 13 and 14).
- **The bring list is rows,** each its own rounded card with a small Claim or Undo at its end; the event page card shows the first four, then "8 more" (decision 15). The old tiles and `AppButton.fillsWidth` were removed through `/prune` (the note's Removed).
- **The bring list's Add is pinned at the bottom, right above the tabs,** from an empty list on; new things grow in under the rest with a mint flash (Motion 15), and Add and the field crossfade both ways (decision 16).
- **The Crew tab's birthdays are compact tiles,** as PR 53's boards draw them: the date and face on one line, the next one on `sunny-tint` (decision 17).
- **The group selector shows with one group too** (decision 18), replacing Sprint 16's "one group: the wordmark, no selector".
- **Shared from 16.6:** `AppChoice.below`, `AppSectionCard.onTap`, `PinnedActionBody.contentTop`, and `Unfold`'s and `HeldUnfold`'s `openAfter`, `foldAfter` and `heightCurve`.

From Sprint 16:

- **No Settings tab** (Caleb, Dec 7). Four tabs and the profile circle stay. Mute is in Manage group, and Your groups is a profile row whose groups open over it without switching. The boards were redrawn on four tabs on Dec 8 (PR 53): the Settings tab board is now Manage group with Mute, and the profile gains Your groups and Settings rows.
- **Birthday notifications** name the oldest group shared with the birthday person, and the push stops only when every shared group is muted (Caleb, Dec 6).
- **One avatar colour per person** in every group, from the account id, out of fifteen (Caleb, Dec 7).
- **Group tiles** are tinted by the group's place among your groups (lavender, sunny, mint, coral) everywhere.
- **Every switch plays Motion 18,** and a switch that lands on a page slides it in after the tab.
- **The v1 functions stay** beside the group-scoped overloads, so the App Store build keeps working when v2's migrations reach live.
- **The test people's cases** load with `scripts/seed_cases.sh`, outside `seed.sql`.

From Sprint 15:

- **The launch gate:** connection, then version, then sign-in; any failure of the version check counts as clear (Caleb, Dec 6). The minimum is read once per start.
- **`APP_STORE_ID`** is a build-time setting (Caleb, Dec 6). Every release build needs it, or Update required's button can't open the App Store on iPhone.
- **Home's saved plans** were built in Sprint 15 for Done-when line 3 (Caleb, Dec 6). Sprint 1's decision 12 ("nothing is saved on the phone") no longer holds.
- **Packages:** `package_info_plus`, to read the installed version.

Carried from bootstrap:

- **Versions:** Flutter is 3.50.1 (Dart 3.14), with Riverpod 3.5, go_router 18 and freezed 4.
- **The Flutter SDK lives at `/Volumes/Coding/Code/flutter`** (Nov 28). The shell's PATH doesn't name it, so run `/Volumes/Coding/Code/flutter/bin/flutter`, or add it to your PATH.
- **Material and Cupertino** come from `material_ui` and `cupertino_ui` (flutter.dev), not `package:flutter/material.dart` or `cupertino.dart`, which Flutter 3.47 deprecated. The localization delegates are listed once, as `appLocalizationsDelegates` in `lib/l10n/app_locale.dart`, which `lib/app.dart` and the tests use. `lib/l10n/generated/` is left out of analysis because gen-l10n still names the old ones.
- **The file line limit** is 1000, not the 400 the plan suggests (`scripts/guard_config.json`).
- **Packages beyond the spec, approved:**
  - `flutter_localizations` and `intl` for the strings file;
  - `json_annotation` and `json_serializable` for models;
  - from Sprint 0, `flutter_svg` for the icons;
  - from Sprint 1, `share_plus` for the phone's share sheet;
  - from Sprint 3, `url_launcher` for opening a wish list's link in the phone's browser.
  - from Sprint 14.5, `flutter_secure_storage` (^11.2.0) for the session, and `cloudflare_turnstile` (^3.8.0, invisible) for the sign-in token. The second brings in `flutter_inappwebview` 6.1.5, whose iOS part comes through CocoaPods (Caleb, Dec 5).
- **The bundle ID** is `com.calebbyers.rounds` on iPhone and Android (Caleb, Dec 2), registered with Apple as an explicit App ID with Push Notifications. It replaced the placeholder `com.example.rounds`; Android's `MainActivity` moved to the new package. Firebase's two apps use it, and so does `FIREBASE_IOS_BUNDLE_ID`. It never changes once the app is in a store.
- **The test people** are Sam, Jordan, Alex, Riley, Casey, Morgan and Taylor, `<first name>@example.test`, with fixed ids ending 001 to 007 (`supabase/seed.sql`).
- **Build-time settings:** the app reads `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` and, for "Sign in as", `TEST_PEOPLE_PASSWORD` from `--dart-define-from-file=.env.json`, which is git-ignored. From Sprint 14.5, `TURNSTILE_SITE_KEY` too: the Turnstile widget's site key, which is public. With none set, no token is sent, so a build without it can't sign in once CAPTCHA is on. Cloudflare's always-pass test key `1x00000000000000000000AA` works for dev. Three files exist: `.env.json` (the local stack), `.env.android.json` (the local stack from the Android emulator, at `10.0.2.2`) and `.env.live.json` (live). The simulator build is `flutter build ios --simulator --debug --dart-define-from-file=.env.json`.
- **The theme generator** is `tool/generate_theme.dart`. A test fails when the generated files are older than `tokens.json`. Never run `dart format` on `lib/core/theme/generated/`: it changes the files, and that test fails.
- **The local stack** runs only what the December build uses: the database, auth, the REST API, its gateway and Studio. Each one turned off in `supabase/config.toml` comes back when it's needed:
  - `local_smtp` (local email): back on since Sprint 4. Sign-in emails land in Mailpit at `http://127.0.0.1:54324`.
  - `realtime`: on since Sprint 5 (RSVP counts), and Sprint 8 (removals).
  - `storage`: on since Sprint 8 (group photos).
  - `edge_runtime`: on since Sprint 6 (`send-push`).
  - `analytics` (logs explorer): only when debugging needs logs.
- **Docker Desktop** keeps its disk image on the external Coding drive (`/Volumes/Coding/Docker/DockerDesktop`). Plug the drive in before starting Docker.
- **The project's home** is `/Volumes/Coding/Code/Rounds`. `~/Code/Rounds` is the old copy until it's removed.

From Sprint 0 (details in `docs/sprints/sprint-0.md`):

- **Icons** are the boards' own SVGs in `assets/icons/`, drawn by `AppIcon`.
- **"Sign in as"** and the empty tabs are built from the design system with no board. Since Sprint 11 the avatar in every tab's top bar opens Your profile, and Sign out is in Settings in every build.
- **Motions 13 and 15** come with the first screen that shows them. Sprint 1 built Pull to refresh and Field error.
- **Sheets:** the scrim only, with no sink behind, and a close button on every sheet. Padding follows the 24 screen boards (`space-6` sides, `space-4` gaps), not the Sheet preview.
- **Toast lifetimes** (3 s and 5 s) are an allowed exception, named once in `lib/core/theme/timing.dart`.
- **Amounts with no token** (hairlines, motion amounts, gestures, component amounts, timings) are named once, with their source, in hand-written files in `lib/core/theme/`.
- **Where a component README and a motion board disagree,** the motion board wins (sheet and toast timing, and from Sprint 1 the "Refreshing" label). The text field's label crossfades instead of scaling.
- **The phone-size tests** load Roboto from the Flutter SDK, so text is measured at real widths.
- **Every migration** revokes the default privileges and grants back only what it needs, because new tables and functions get every privilege by default.
- **The live project** is `jyjgugcyfsbuqwtfzuqo` (Canada Central), linked in `supabase/.temp/`.
  - The app runs against it with `.env.live.json` (git-ignored). The local stack keeps `.env.json`.
  - Live has no test people: a read-only check on Dec 9 found none with the seed's ids or an `@example.test` email. They were there once and were removed before; `scripts/review/remove_test_people.sql` removes them from any project that has them. "Sign in as" in a debug build against live finds nobody; it is for the local stack, where `supabase/seed.sql` keeps `test-person-local`.
  - Since Dec 7, nothing is pushed to live by hand: a release merged into `main` applies its migrations and functions to live, and a merge into `dev` applies them to staging, the persistent branch `staging-dev` (`mzmephyzwvhkipmqjeql`). `docs/RELEASES.md` has the flow.
  - This Supabase CLI aims at the local stack by default. Deploying functions and resetting live are on the deny list.
- **Git:** `main` is the release branch since Dec 6 (Caleb): every merge into it is a new build for users. Nothing is pushed to `main` or `dev`. Work is pushed to its own branch (`sprint-<n>/<topic>`), cut from `dev`, and reaches `dev` through a pull request that Caleb merges. A release is a pull request from `dev` into `main`; a fix for the live app goes on `hotfix/<topic>`, cut from `main`, merged into `main` and then into `dev`. Only Caleb asks for either. `CLAUDE.md`'s "Never" list says so, along with the live-project rule above.
  - `.claude/hooks/pre_bash.py` enforces it. Before a command runs, it blocks a push that would update `main` or `dev`, a commit on either, a pull request with no base named, a sprint branch's pull request into `main`, and `gh pr merge`.
  - It reads compound commands, `cd`, `git -C`, `bash -c` and git aliases. `scripts/selftest.py` covers each case.
- **CI** (`.github/workflows/ci.yml`, Caleb, Nov 28): a push that changes only files under `docs/` and Markdown files runs the names and references checks and the Flutter tests that read `docs/` or `design/`, found by searching `test/` for those paths, but only when every check on the push before it passed (Nov 29); otherwise, or for anything else, or a push the runner can't compare with the last one, it runs everything. Every push's run finishes; a newer push no longer cancels an older one (Caleb, Nov 29). The Flutter tests run in eight parts, one runner each (four until Dec 1, when each part had grown to 12 minutes). The parts are balanced by each file's seconds in `scripts/test_times.json` (`scripts/test_shards.py pick`), and each part uploads a "test times part N" report; refresh the file with `python3 scripts/test_shards.py times <reports>`. A new test file counts as the median until then. Since Sprint 3 the database job also runs `supabase db lint --fail-on error` and `supabase db advisors --type security --fail-on error`, the guards job runs a gitleaks secret scan, and Dependabot (`.github/dependabot.yml`) opens one grouped pull request a week for actions and pub packages, majors on their own.

From Sprint 1: decisions 1 to 31 in `docs/sprints/sprint-1.md`, plus the choices made within the rules. The ones a later sprint must know:

- **On iPhone every date and time is picked on a wheel** (decision 31): month, day and year in the phone's region order, and hour, minute and AM/PM (or 24-hour, as the phone is set), with ‹ › and Done above. Their text stops growing at the larger sizes, as iPhone's own wheels do. Built in Sprint 2. Android keeps its own pickers. A birthday's Year column starts with "No year".

- **Nobody can read `profiles.birth_year`,** its owner included. Name your columns, because `select *` on `profiles` is refused. The owner reads their year through `my_birth_year()` (Sprint 11).
- **Every SECURITY DEFINER function sets `search_path = pg_catalog, pg_temp`.** An empty search path still lets a caller's temporary types run as the owner (`supabase/tests/definer_search_path_test.sql`).
- **Server errors are told apart by SQLSTATE,** never by message text: RD001 to RD006, listed at the top of `20261128163602_create_crew_and_invites.sql`. A new function picks the next free RD code.
- **Limits the app shows live in `app_config`,** read through `LimitsRepository`.
- **Sprint 4 must add a limit on wrong invite-code guesses** before friends get the build (decision 13). It must also remove the test people's groups before removing the test people, because an owner can't be deleted yet, and look at Supabase's leaked-password protection, which is off on live (the security advisor flags it).
- **Android** uses Gradle 9.5.0, the Android plugin 9.3.1 and Kotlin 2.4.20, Flutter 3.50's template versions (decision 14).
- **Dates follow the phone's region** (decision 22). Put a date in the strings file as a `DateTime` placeholder with an intl format, and `lib/l10n/app_locale.dart` formats it in the phone's English region. Tests pump through `appLocalizationsDelegates` too.
- **Every phone-size test runs at 1x, 2x and 3.1x** (`phoneTextScales` in `test/support/app_harness.dart`, decision 28).
- **Shared patterns from Sprint 1's fixes:**
  - `LoadView` for a screen's first load, give-up and pull down;
  - `PinnedActionBody` for a step with a pinned main button;
  - `AppSectionHeading` for a `title-2` section heading, and its skeleton;
  - `SkeletonList(holds:)` to size skeleton rows from a real row, and a skeleton holds the tallest shape that can land;
  - `TextAndEnd` for words with something at their end (a chip, a button, a tile, a circle): the end part goes over or under the words once a word wouldn't fit, so a word breaks only when it is wider than its whole box;
  - every phone-size test ends with `expectNoBrokenWords` (`test/support/reachable.dart`), at 1x, 2x and 3.1x;
  - an `AppButton` that can load gets its `loadingLabel`: only then does it keep room for the loader while it rests. A button that never loads is the boards' width.

From Sprint 2: decisions 1 to 35 in `docs/sprints/sprint-2.md`, plus the choices made within the rules. The ones a later sprint must know:

- **Testing:** the full suite runs on CI, not locally. Builders run only the tests for the files they change, plus `flutter analyze` and `check_all.py` (decision 32). CI splits the Flutter tests in eight (four until Dec 1), every run finishes (no concurrency group, decision 33), each test fails after 2 minutes (`dart_test.yaml`) and each job has a time cap.
- **Never change the process's time zone in a test.** Use `FakeTimeZone` through `phoneTimeZoneProvider`. Tests of the system zone itself carry the `system_tz` tag and run in CI's first part, one process per zone. A changed zone mid-run is what set off the endless midnight timer that hung CI.
- **Read time through `Clock` and `PhoneTimeZone`, ids through `IdMaker`.** Format `zone.wallClock(moment)`, never `toLocal()`. An event with a time is an exact moment (`starts_at`); a day-only event is a date (`starts_on`).
- **Events errors are read by SQLSTATE alone; signed out is `notFound`.** Read single rows as a list of one (`.limit(1)`), not `.maybeSingle()`, which loses the code. RD007 `event_not_found`, RD008 `event_id_taken` (the form retries once with a fresh id).
- **Motion keeps its length under the phone's Reduce Motion.** Controllers use `ReduceMotion.behavior`; routes use `KeepsMotionLength`; implicit animations use the `Kept*` widgets, never Flutter's own `Animated*` or `TweenAnimationBuilder`.
- **Wheels and forms:** a picker that fills a form goes through `pickEventDay`/`pickEventTime` (or `showBirthdayWheel`), inside a `WheelRoom`, opened from the row's own context. Only the parts of a page that read a form should listen to it.
- **Motion 14 is `CardOpenRoute`/`CardOpener`,** not the `animations` package (removed). A card-opened page sits on the tab's navigator; don't call `GoRouterState.of` inside it.
- **Reviewers, the access auditor and, since Sprint 4, the test writer run on Sonnet** (`model: sonnet` in their agent files). The builders and the schema architect stay on the main model.

From Sprint 3: decisions 1 to 27 in `docs/sprints/sprint-3.md`. The ones a later sprint must know:

- **Nobody reads a Secret Santa pair but its giver,** the host included, enforced by `ss_assignments`' one policy. A wish list reads for its owner and, after the draw, their Santa. Any change to these tables reruns `/rls-audit` and `secret_santa_secrecy_test.sql`.
- **Nothing changes after the draw:** answers, pairs, the gift limit and the Secret Santa switch are all refused with RD009. Only wish lists stay editable.
- **New errors** RD009 to RD013. Sprint 4 added RD014; the next free code is RD015.
- **Limits that change with a number** use `enforce_max_value`, the twin of Sprint 1's `enforce_max_length`.
- **Person and short-list tiles** are `AppTileGrid` with `AppPickTile` (Motion 19). Repeats (Sprint 5) and reminder times (Sprint 11) reuse them.
- **A paragraph whose widest word won't fit shrinks** (`WidestWordFits`, through `OneWordFits`) rather than breaking a word or taking a size-test exemption.
- **Links open through `LinkOpener`** (`lib/core/links/`), http and https only.
- **A face on a plum ground gets an `on-plum` ring** when its own colour is plum; nobody's colour changes.
- **Local-stack runs leave drawn swaps behind;** reset (`supabase db reset --local`) before `supabase test db`.

From Sprint 4: decisions 1 to 24 in `docs/sprints/sprint-4.md`. The ones a later sprint must know:

- **Sign-in goes through `EmailCodeSignIn`** (`emailCodeSignInProvider`). The router follows `sessionStateProvider` (signedIn, signedOut, lapsed) through `routeGateProvider`, never the person and the lapse side by side.
- **Sprint 13's link plugs in where `sendCode` says "Sprint 13".** The strings to change back carry "Sprint 13: link". Apple and Google are `SignInMethod`s switched off in `AppConfig`: a button shows only for a method that's on.
- **"Sign in as", the test people and `TEST_PEOPLE_PASSWORD`** sit behind compile-time `kReleaseMode` guards. `scripts/check_release_guards.py` fails a use outside them. A new use has to be added to its list with a guard.
- **A wrong invite code returns null from `join_group`;** RD004 is retired, never reused. RD014 `too_many_code_tries`; the next free code is RD015.
- **Wrong and expired codes look the same to Supabase** (`otp_expired`). The phone tells them apart with `CodeSends` and the `Clock`.
- **Code timing** is in two places that must agree: `SignInTiming` in `lib/core/theme/timing.dart`, and Supabase's `otp_expiry` (600) and `max_frequency` (60s), locally in `config.toml` and on live in the dashboard.
- **Live's email templates:** both Magic Link and Confirm signup need the code-only template from `supabase/templates/`.
- **The local stack:** `supabase/.temp/rest-version` pins a PostgREST image that doesn't exist. Move it aside for `supabase start` and resets, then put it back. The local-stack tests send six emails a run, against 30 an hour.
- **Apple's reviewer** is the address in `REVIEWER_EMAIL` at build time. It signs in with a password set on live. The password is never in the repo.

From Sprint 5: decisions 1 to 31 in `docs/sprints/sprint-5.md`. The ones a later sprint must know:

- **An event is past when `ends_at <= now`** (decision 8). The server sets `ends_at` as midnight after the event's local day in `time_zone`. Read Upcoming and Past by it, never by the start.
- **`update_event` replaces everything:** send the repeat and the zone on every edit, or the repeat becomes Never.
- **Cancel is a status.** RD015 `event_cancelled` refuses answers, edits and Secret Santa setup on a cancelled event. The next free code is RD016.
- **The next event in a series** is made by `make_next_repeats` on `pg_cron` every 15 minutes. Nobody but the owner can run it, and tests call it with a chosen `at`.
- **Live answers** come from Realtime on `rsvps` through `LiveAnswers` and `SupabaseAnswerChanges`. A screen listens inside `WhileShown`, which stops while it's hidden or the app is in the background. A change only signals; the screen reads again.
- **Maps and calendar** go through `MapsOpener` (`lib/core/maps/`) and `CalendarAdder` (`lib/core/calendar/`). The phone's time-zone name comes through `PhoneZoneName`.
- **Shared from Sprint 5:** `AppStepper`, `AppViewSwitch`, `Unfold`, `TapSlop`/`TapSlopScope` (a 44 pt reach that doesn't grow the layout), and `AppChip`'s `landing` and `easesTone`.
- **Parallel builders:** set the names and interfaces first, then run the builders in parallel worktrees and merge them (Caleb, Nov 30).

From Sprint 7: decisions 1 to 29 in `docs/sprints/sprint-7.md`. The ones a later sprint must know:

- **An event can be a date poll** (`status` `polling`): `Event.start` and `endsAt` are null while it has no day. Code that only sees dated events reads `Event.datedStart`, which throws for one with no day. `EventDetail.poll` carries the days and votes, kept after the pick.
- **Upcoming includes open polls,** first (`phoneOrder`) and at the head of This week; they are never Up next. A poll cancelled before its pick is in no list.
- **Poll writes go through `PollsRepository`** (`createPoll`, `vote`, `pick`); a poll is read as an event. `FakePollsRepository` sits on `FakeEventsRepository` (`addPoll`, `putVote`, `putPick`), and `pumpApp(..., polls:)` overrides it.
- **New errors:** RD018 `event_polling` (an answer, edit, Secret Santa step or RSVP nudge on a poll), RD019 `poll_closed`, RD020 `day_passed`. The next free code is RD021.
- **"Past" for a poll's day is whole days in the event's zone:** today can be offered and picked after its time has passed.
- **Only active members count** in a poll's counts, grid and Going.
- **Shared from Sprint 7:** `DateTile`'s `mostCan` tone, `AppChoice`'s `small` look, `showPlaceSheet`, `PollLimits`/`pollLimitsProvider`, `AppIcons.poll`.

From Sprint 6: decisions 1 to 26 in `docs/sprints/sprint-6.md`. The ones a later sprint must know:

- **Every push goes through one writer,** `notify_people(recipients, kind, event_id, actor_id, data)`. It writes the bell's row first, for active members only and never the actor, and the rows wake `send-push`. A new kind needs:
  - the kind in `notifications.kind`'s check;
  - a `PushKind`;
  - its `push*` words in the strings file (then `python3 scripts/export_push_words.py`);
  - its inbox sentence.
- **Push words are `push*` keys in the strings file,** exported to `supabase/functions/send-push/push_words.json`; `check_push_words` fails when they differ. An app string must not start with `push` (the banner's "now" is `inAppBannerNow`).
- **`notifications.data` holds snapshots:** `title`, `actor_name`, the start (`starts_at` or `starts_on`) and `time_zone`, plus `changed` or `lead`. It holds exact moments, never written-out times, and never a Secret Santa pair.
- **Reminders** are rows in `reminders`, rebuilt by triggers. `queue_due_reminders` runs on `pg_cron` every minute. Settings (Sprint 11) changes `notification_prefs.lead_times`, which rebuilds them, and `send-push` already reads the switches.
- **Firebase starts only with its build-time settings** (`FIREBASE_*` in `.env.json`). Without them the app runs on `NoPushMessages`. Phone-side push code depends on `PushMessages`, `PushPermission`, `NotifyAskStore` and `DeviceRepository` (`lib/core/pushes/`), so tests use fakes.
- **The test harness takes the push fakes** (`pushPermission`, `notifyAsk`, `devices`, `pushMessages`). Allow notifications is answered by default, so a set-up person opens on the tabs.
- **New errors** RD016 `nudge_too_soon` and RD017 `nothing_to_nudge`. The next free code is RD018.
- **Shared from Sprint 6:**
  - `NudgeButton` (Motion 12's Nudge, for Money and polls);
  - `AppPushBanner`;
  - `NewDot`'s `size`;
  - `AppIconButton`'s `iconMotion` and `dotMotion`;
  - `RowHairline`'s `endInset`.

  A one-word `AppButton` label shrinks to fit rather than break.
- **Agents' worktrees** live in the main folder's `.claude` worktrees folder, or an agent's scratchpad. The repo checks skip any folder that is another git worktree.
- **Agents read in ranges (Dec 2).** All five agent files in `.claude/agents/` now have a "How to read" section:
  - trust the brief;
  - `grep -n` to find a spot, then read only that range, never a whole file;
  - read each file once;
  - cut tool output short.

  A subagent's cost is its steps times its context. Sprint 10's largest builder reached 442k tokens of context and used 53.9M tokens, about $16 at API prices; the sprint's 14 agents came to about $73. So keep each builder's slice narrow, and put the contract and the decisions it needs in its brief.
- **CI's database job** starts the stack with `-x edge-runtime`.

From Sprint 8: decisions 1 to 26 in `docs/sprints/sprint-8.md`. The ones a later sprint must know:

- **Removing and leaving set `left_at`,** and every policy keys on `is_group_member`, so the person loses the group at once. A person always reads their own membership rows, and `memberships` is in Realtime: the phone listens in the tab shell (`live_membership.dart`) and moves to Join or start a group. Removing also ends the group's invite code.
- **The owner's and members' calls** are server functions (`rename_group`, `remove_member`, `leave_group`, `transfer_ownership`, `replace_group_invite`, `set_group_photo`); `groups`, `memberships` and `group_invites` are still never written directly.
- **`blocks` is read by the blocker alone.** Sprint 9 hides a blocked person's messages from the blocker with it, and fills `reports.message_id` and `message_body`.
- **Photos:** pick through `PhotoPicker` (`lib/core/photos/`), store through `GroupPhotoStore`; `groups.photo_url` holds a path in the private `group-photos` bucket, read through a signed link (`groupPhotoLinkProvider`). Sprint 11's profile photos can follow the same shape.
- **The birthday push** is written by `queue_birthday_pushes` on `pg_cron` every 15 minutes, at 09:00 in each recipient's zone, skipping anyone with `birthday_reminders` off. Sprint 11's Settings switches that column; `birthday_reminders_on()` reads it.
- **New errors:** RD021 `not_owner`, RD022 `owner_must_transfer`, RD023 `member_not_found`, RD024 `photo_not_found`, RD025 `report_not_found`, RD026 `report_resolved`. The next free code is RD027.
- **A too-wide word shrinks a shared title rather than break** (Caleb, Dec 1): `EmptyState` and `ErrorState`'s headings, a setting row's `AppListRow` title and `AppSheetPanel`'s title go through `WidestWordFits`. A size test no longer needs an exemption for those; a thing's row title still ends in "…".
- **Group settings' working state** watches `manageControllerProvider` (a `ManageWork`: the job, and the member for a Remove) and shows `ManageWorking` on the row.
- **Shared from Sprint 8:** `GroupMark` and `GroupCard`'s `mark`, `DateTileState.birthday`, `AppTileGrid`'s `columns`, `NextBirthday` and `upcomingBirthdays`, `AppIcons.block`, `flag`, `camera`, `leave` and `settings`. The test harness takes `blocks`, `reports`, `photoPicker` and `groupPhotos`.
- **The local data:** a reset leaves only the seven accounts. Sprint 8's local-stack test, run on a fresh reset, leaves Sam owning The Usuals with Jordan and Taylor, Game night on Jan 15, and Alex in no group: a good place to try the app on the simulator.

From Sprint 9: decisions 1 to 28 in `docs/sprints/sprint-9.md`. The ones a later sprint must know:

- **Chat writes go through server functions,** never directly: `send_message` (keyed by the phone's `client_id`, so a retry never posts twice), `delete_message`, `report_message`, `set_chat_muted`, `mark_chat_read` and `chat_summary`. `event_messages`' policy hides anyone the reader blocked, so Realtime and every read obey it.
- **Grey lines** come from `chat_follows_event`, a trigger on `events`. A change to an event's time, place, cancel or pick writes one, with a snapshot in `event_messages.data`. Word it through `chatLineText`.
- **A cancel deletes the chat at once,** and `clear_old_chats` (`pg_cron`, every 15 minutes) deletes it `chat_keep_days` after `ends_at`. Sprint 12's bring list goes on a cancel the same way. Its words go back into the cancel sheet beside "The chat goes with it."
- **The bell keeps one `chat_message` row per person per chat** until it is read (`notify_people` merges them), and each message still pushes once (`claim_chat_pushes`). Sprint 11's switch for all chats is `notification_prefs.chat_messages`, which `send-push` already reads.
- **Chats are kept on the phone** (`ChatThreadCopies`, `shared_preferences`, key `chat_copy:<person>:<event>`, the last 200 messages), replaced on every online read. A failed read never removes a thread on screen. Sprint 11's sign out and delete account should clear the copies, with the outbox.
- **Tab switches from inside a tab go through `TabSwitch`,** the tab bar's own path, not `context.go`.
- **Birthdays within 30 days** (`birthdaysSoon()`, `birthdaySoonDays`) show on Events' Upcoming and Home. Crew shows the next three however far (Caleb, Dec 2).
- **Online status:** read it through `isOnlineProvider` (`lib/core/connectivity/`, on `connectivity_plus`), treating "loading" as online. Sprint 10's Pay and Nudge are off offline through it. Tests take `online:` through `pumpApp`.
- **Waiting messages** are in `ChatOutbox` (`shared_preferences`, key `chat_outbox`), each with its `authorId`. An app-wide sender in the tab shell drains them when the phone comes back. Sprint 11's sign out and delete account should clear the outbox.
- **Screens over the tab bar** go on the root navigator through `AppTab.coveringRoutes`, as the chat does. A screen there needs its own `ToastHost`.
- **The phone's own menu** is `ContextMenuController` with `AdaptiveTextSelectionToolbar`. Its words stop growing at `phoneMenuTextScaleMax`.
- **A chat push gets the bell's dot only** (`BellMotion.ring(swing: false)`). Any other kind that doesn't need you should do the same.
- **New errors:** RD027 `message_not_found`, RD028 `not_your_message`, RD029 `not_reportable`, RD030 `client_id_taken`. The next free code is RD031.
- **Shared from Sprint 9:**
  - `ChatClearing` (the countdown, one count for every screen);
  - `OfflineBanner.offline(oneLine:)`;
  - the back button's optional name style;
  - `AppIcons.clock`, `bellOff` and `send`.

  The test harness takes `chat`, `chatOutbox` and `online`, and `FriendPhones` shares one chat.
- **The local data:** Sprint 9's local-stack test leaves two chat events, one cancelled. Reset first, and run Sprint 8's local-stack test to get back Sam owning The Usuals with Jordan and Taylor.

From Sprint 10: decisions 1 to 53 in `docs/sprints/sprint-10.md`. The ones a later sprint must know:

- **Money writes go through server functions,** never directly: `add_expense` (the phone's id; a retry returns the first row), `update_expense`, `delete_expense`, `mark_paid`, `undo_mark_paid`, `send_balance_nudge`, `set_pay_links`. The reads `money_balances`, `balance_items`, `money_activity` and `expense_people` run as owner so someone who left is still named.
- **Amounts are whole cents everywhere,** and every amount on screen goes through `MoneyWords` (`strings.amount`, `strings.amountWithCents`).
- **Nothing is netted:** `mark_paid(person, direction)` marks every unpaid share one way between two people; Undo sends back the `paid_at` it returned.
- **An event with unpaid shares can't be deleted** (`refuse_delete_while_owed`). Sprint 11's delete account must leave a person's shares on the books (the profile is scrubbed, not deleted).
- **Pay links:** `profiles.venmo`, `cashapp`, `zelle`, read by group-mates; written only by `set_pay_links`. The fields are `PayLinksFields` (`lib/features/pay_links/`), for Sprint 11's Edit form. Whether someone was asked is `PayLinksAskStore` (`shared_preferences`); Sprint 11's sign out should clear it with the chat outbox.
- **Balance nudges** are `nudges` kind `balance` with no event, once in 24 hours per pair (`NudgeTiming.onceIn`). Nudge in a list opens Owed to you (`MoneyNudgeLink`); only Owed to you's sends.
- **A push's `data` can carry `expense_id` and `actor_id`** (`send-push` reads `actor_id` since Sprint 10). `PushKind.needsYou` decides whether the bell rings.
- **Setup is three steps:** Your profile, Pay links (`/profile/pay-links`), Join or start (under it).
- **New errors:** RD031 to RD038. The next free code is RD039.
- **Shared from Sprint 10:** `BalanceRow`, `PayLinksCard`, `OfflineStrip`, `UnfoldingList`, `HeldUnfold`, `TileNameRoom`, `DateTileState.raised`, `AppTextField`'s `leading`, `AppTopBar.steps`' Skip, `NudgeButton`'s `opens`, `MoneyFace`. The test harness takes `money` (`FakeMoneyRepository`).
- **Parallel reads:** waiting on two requests with a record's `.wait` throws a `ParallelWaitError`; unwrap it (`SupabaseMoneyRepository._both`) so the error's code is read.

From Sprint 11: decisions 1 to 38 in `docs/sprints/sprint-11.md`. The ones a later sprint must know:

- **Your profile and its pages open inside the tab they came from:** `AppRoutes.youOn(tab)`, with Settings, Calendar feed and Group settings under it. A new tab adds `_youPage()` to its routes. Leaving a tab on any of them brings it back on its root screen, and the dropped pages go at once (`QuietTabReset`, read by `PushPage`), so only the tab's crossfade shows (Caleb, Dec 2).
- **Group settings takes its back label** (`ManageScreen(back:)`): Crew from the group card on Crew, Profile over Your profile, Settings over Settings.
- **Settings writes go through server functions:** `set_notification_prefs` (lead times stored once each, in the order week, day, hours), `set_calendar_birthdays`, `replace_calendar_link`, `set_profile_photo`. Read with `my_notification_prefs`, `my_calendar_feed`, `my_birth_year`.
- **Delete account** is `delete_account`: it refuses an owner (RD022), scrubs the profile to id and first name with `deleted_at`, removes the rest (RSVPs, votes, chat messages, wish lists, phones, reminders, settings, blocks, nudges), keeps costs and shares, and deletes the sign-in. `profiles` no longer cascades from `auth.users`; `refuse_deleted_account` blocks an old sign-in. The phone deletes the photo first.
- **Sign out clears the phone** (`SignOutFlow`): the push token, the person's outbox entries, saved chats (`ChatThreadCopies.clear`) and the pay links ask (`PayLinksAskStore.forget`). A failing clean-up step never stops the sign-out.
- **The calendar feed:** the link is `AppConfig.calendarFeedBase` plus the 48-hex token. Until the domain it is the Supabase function's own address (`/functions/v1/ics`). `calendar_feed(token)` runs for the service role only. Phone-side opening goes through `CalendarSubscriber`.
- **Photos:** `profile-photos` bucket, `profiles.avatar_url` a path, read through `profilePhotoLinkProvider` (a signed link, 7 days). `AppAvatar(personId:)` looks a photo up; the initial shows while it loads or if it fails. Invalidate `profilePhotoPathsProvider` after saving one.
- **The birthday push** goes 7 days before, only for someone with Birthday reminders on: that switch now means "tell my group about my birthday" (decision 5).
- **Balance reminders** gates `balance_nudge` and `balance_paid`; `expense_new` always goes (decision 4).
- **App config:** `versionName`, `webBase` (`WEB_BASE` at build time), `termsPage`, `calendarFeedBase`, `helpEmail` (empty, so Help and contact is hidden).
- **Shared from Sprint 11:** `showAppConfirmSheet`, `PayLinkRow`, `tabOfPage`, `AppSheetRoute`'s rule that a working sheet can't be dragged away, `AppIcons.help`, `document` and `trash`. The test harness takes `you`, `settings`, `account`, `helpMail`, `settingsLinks`, `calendarFeed`, `calendarSubscriber`, `profilePhotos` and `profilePhotoStore`.
- **No new error codes.** The next free code is still RD039.
- **The local data:** `you_local_stack_test.dart` deletes Taylor's account, so reset after it. A reset leaves only the seven accounts, and signing in goes through setup.

From Sprint 12: decisions 1 to 33 in `docs/sprints/sprint-12.md`. The ones a later sprint must know:

- **Every bring list change goes through a server function:** `add_slot`, `claim_slot`, `unclaim_slot`, `remove_slot`. Nobody writes `slots` directly; members read through `is_group_member`. One claim per person per event is a partial unique index, so a race has one winner (RD041 for the other).
- **Triggers:** `check_slot_count` (30 per event), `clear_slots_on_cancel` (a cancel deletes the list, beside the chat), `release_claims_on_leave` (on `memberships.left_at`, so leaving, removal and Delete account all free a claim).
- **`events.bring_list_on`** goes through `create_event` and `update_event` (`bring_list_on`, default false), and `make_next_repeats` copies it. A new event argument goes through all three.
- **The bring list in the app:** `bringListProvider` is the server's list; `BringController` lays claims, Undos, removals and adds over it while they save, and `shownBringListProvider` is what the screen and the card show. Tiles keep their places until a pull down (`BringList.sorted`); a list-changed problem reads the list again in place (`BringList.inPlaceOf`).
- **The route** is `AppRoutes.bringOn(tabRoot, eventId)`, on the Home and Events tabs (`_bringPage()` in `app_tabs.dart`). A new tab that opens events adds it.
- **`slot_removed`** opens the bring list from the push and the bell; its words are in `send-push/words.ts` and the strings file, checked by `check_push_words.py`.
- **Limits** come from `app_config` (`slot_label_max_length` 40, `slots_max_per_event` 30) through `bringLimitsProvider`.
- **Error codes:** RD039 to RD044 are the bring list's. The next free code is RD045.
- **Parallel builders** start their worktrees at `origin/dev` (`origin/main` before Dec 6), not the sprint branch: each brief names the contract commit to reset to. Two builders adding the same string merge into duplicate keys without a conflict, so check the strings file after merging.
- **The local data:** after a reset the local database has only the seven accounts. On Dec 4 it was seeded by hand for the simulator (The Usuals, Friendsgiving with six things); the database tests need a reset after the local-stack tests.

From Sprint 13: decisions 1 to 23 in `docs/sprints/sprint-13.md`. The ones a later sprint must know:

- **Links:** `InviteLinks` builds and reads every invite link; `WEB_BASE` switches them, the email link (`AppConfig.emailRedirect`) and Terms to `roundsapp.net` together. `rounds://` stays registered as the fallback, and Flutter's own deep linking is off (`app_links` hears links; `supabase_flutter` takes `rounds://auth` itself).
- **Getting in from an invite:** the pending invite (`PendingInvite`, kept on the phone, read in `main()`) sends someone with a profile and no group to the joining place (`AppRoutes.inviteJoining`). With it, Your profile shows no step dots and skips Pay links. It is forgotten once in a group, or on sign-out. The seen invite (`SeenInvite`) only fills in Join or start's code field.
- **Apple:** iPhone only. Its button keeps Apple's proportions (title 43% of the height). A large button beside it takes the same size and regular weight (`AppButton.matchesAppleTitle`).
- **Android is on hold:** to bring it back, see `web/README.md`'s "Android, on hold".
- **The secret scanner:** `.gitleaksignore` lists only the publishable key's one finding in `web/join/index.html` (decision 23). Editing that line makes CI flag it again, for a fresh look.
- **The launch cover** (`lib/core/launch/`) reads the first open in `main()` (`firstOpenProvider`). The native launch screens are plain plum, and iOS's status bar is light over them.

From Sprint 14: decisions 1 to 8 in `docs/sprints/sprint-14.md`. The ones a later sprint must know:

- **Two themes from one set of names.** `AppColors.light` and `.dark` are generated together. A widget reads `context.colors` and never asks which theme is showing (`check_dart.py`). A new colour token needs both values in `tokens.json`.
- **Light-only pieces** go in `KeepLight`: the launch cover, Welcome and the QR tile. Anything else stays themed.
- **The phone's own pieces** read `context.systemLook`: the bar icons over `bg`, and Apple's button style. A screen on another ground still puts its own `AnnotatedRegion` (`SystemBars.onPlum`).
- **A route with a scrim** uses the `ThemedScrim` mixin (`startScrim` in its constructor, `watchScrim` around its page), so the scrim follows a live switch.
- **The contrast test** lists the boards' text and icon pairs. A board that sets a new colour on its own ground fails it until the pair is listed and passes.
- **The launch:** `LaunchCover` (Motions 1 and 25) and `LoadInCover` (Motion 26) wrap the app in `lib/app.dart`. Anything that should wait for the cold start's opening reads `startUpArrivalProvider`'s cue (Home and the tab bar do, through `ArrivalCue` and `TabBarArrival.cue`). Home must call `homeReady()` once its first read lands, or the spin waits for the 10-second cap. A new way in from outside (like a push or a link) should call `broughtBackProvider.mark()`, so coming back doesn't play the load-in.
- **Appearance** is kept on the phone (`lib/core/appearance/`) and read in `main()`. The app root's `themeMode` comes from `themeChoiceProvider`, so anything that needs the theme reads `context.colors`, never the phone's brightness.
- **Invite to group** lives in Home and Crew (`AppRoutes.inviteOn`) and reads its tab with `tabOfPage`.
- **Dark boards are the light markup** with `data-theme="dark"`, apart from `DarkWelcome`, which is light. A new board check can compare against either.
