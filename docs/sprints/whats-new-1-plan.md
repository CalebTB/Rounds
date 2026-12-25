# What's new piece 1 · The preview after an update · the plan

**Approved by Caleb on Dec 16, 2026** ("approved" in the thread "Plan the What's new preview build", 12:33 AM Central), with the every-release change he asked for at 12:31 AM and the Decided list as written.

Written on Dec 16, 2026 (about 12:45 AM Central), in the thread "Plan the What's new preview build", from the Notion page "What's new preview deep dive" (Caleb's answers of Dec 12), the boards Caleb approved on Dec 16 at 12:24 AM Central on the canvas **Rounds · What's new** (https://claude.ai/artifact/9K6fDEjbjkzf516w3Y3uTo, Planned and Motion pages, version `1797402274-4738`), and the repo on `dev` at `fd279b0` (Chat pieces 4 to 6 closed, PR 109). Changes Caleb asked for since the deep dive:

- Dec 16, 12:04 AM: no bottom sheet. A window floats over the app, with the app blurred behind it.
- Dec 16, 12:16 AM: option B, a deck of windows, with the windows before and after peeking in at the sides. The heading must read well in light mode too, so the blur is tinted with the page's own background colour instead of the dark scrim.
- Dec 16, 12:24 AM: every window is as tall as the release's tallest card ("yeah I like it!").
- Dec 14, 10:52 PM: parts are built side by side rather than one after another (the Chat 4 to 6 pattern).
- Dec 16, 12:31 AM: "this whats new should be forever new build that is released to the app store or google store". Every store release gets a preview, fixes-only releases included, for good. This replaces the deep dive's Dec 12 rule that only a release that adds something shows one.

**Depends on no open pull request.** The only open one is PR 90 (Sprint 18, held), which touches `supabase/` and `web/` only. **It doesn't depend on `notify-1`** (`/mnt/project-files/sprints/notifications/notify-1-plan.md`, approved Dec 16 at 12:28 AM Central) either: the two can be built at the same time and share only the strings file. If `notify-1` is merged before Part C is built, its "Mentions get through a mute" line can go on the Also new card.

**It should merge before 1.6.0's release prep starts.** Otherwise 1.6.0 ships without a preview. Release prep then only checks the cards against the final release notes.

## The piece

**Goal:** after every update from the App Store or Google Play, Rounds shows a short deck of drawn cards once, over a blurred Home: up to four new features and one Also new card. A What's new row in Settings opens it again any time.

**Needs first:**

1. This plan approved. Approving it says yes to the "Design:" commit in Part G, which copies the approved boards into `design/` and adds the window as a design-system component (Appendix A), and to the `docs/SOURCES.md` row.
2. Nothing else. Chat, Money piece 1 and Nudges piece 1 are already in `dev`, and they are what the 1.6 cards are about.

**Screens** (as `design/INDEX.md` will list them under "What's new piece 1", each with its dark twin `Dark…`):

| Screen | Board |
| --- | --- |
| The deck, first card | `V2WhatsNew` |
| A card, with both neighbours peeking | `V2WhatsNewCard` |
| Also new, the last card, with Done | `V2WhatsNewAlso` |
| A release with one card (no peeks, no dots) | `V2WhatsNewOne` |
| Largest text size (no peeks, the window fills, the card scrolls) | `V2WhatsNewLarge` |
| Settings, the What's new row | `V2SettingsWhatsNew` |

The three option boards on the canvas's "Window options" page (`V2WhatsNewWindow`, `V2WhatsNewDeck`, `V2WhatsNewList`) are a record of the choice and are not copied.

**Builds**

1. **The memory.** The phone keeps the last release whose preview it has shown, as its whole version (`1.6.0`), in its preferences beside the first open's yes or no. Per phone, not per account. A reinstall forgets it.
2. **The rule.** One function decides at start whether the preview is due:
   - Due when the installed version is above the remembered one and the app has cards for exactly that version. Every store release has cards (Builds 13), so in practice every update shows once.
   - A new install (this start is the phone's first open) is never due. It records the installed version as seen.
   - A phone that has opened Rounds before but has nothing remembered (anyone updating from 1.5) counts as coming from before 1.6, so it is due.
   - A fixes-only update (only the last number changed) is due like any other, with its own cards. Someone who skipped versions gets only the newest release's cards.
   - The build number doesn't count: a new TestFlight or test-track build of the same version shows nothing new.
3. **One gate for "show something once Home has arrived", shared.** It opens on a plain cold start once the tabs are open, the launch cover is gone, Home's arrival motion has ended, and no push or link opened the app. It shows at most one thing per open, in a fixed order, so the tour (`tour-1`) can join it later with one line and go ahead of the preview. It lives in `lib/core/after_home/`, not in the What's new folder.
4. **Seen the moment it appears.** It is recorded as seen as the deck starts to rise, so a crash or a quick close can't bring it back. Opening it from Settings records it too.
5. **The window,** a new shared component (`lib/core/widgets/window/`, Appendix A): `surface`, `radius-xl`, `shadow-float` with the 1px `outline` edge, padded `space-4`.
6. **The deck** (`V2WhatsNew`, `V2WhatsNewCard`, `V2WhatsNewAlso`, `V2WhatsNewOne`):
   - Behind it, the app blurs (20) under a veil of `bg` at 70%, the same in light and dark.
   - On the blur: the coral overline "WHAT'S NEW IN 1.6" with its sparkle, the title "What's new", and the X.
   - One window per card. The ones before and after peek in at the sides at 94% size and 70% opacity. Every window is as tall as the release's tallest card; on a shorter card the words stay at the top under the picture and the space falls at the bottom.
   - Under the deck, the dots, then Next, and Done on the last window. No Back button: a swipe right goes back, a swipe left goes on.
   - The X, a tap on the blur, a swipe down and Android's back gesture all close it, on any window.
   - A release with one card shows one window with no peeks and no dots, and only Done.
7. **A card:** a drawn picture of the place the feature lives, with a coral ring around the new thing (the only pointing), then its title, one line, and an optional pin line saying where it is. No button that opens the feature. **Also new** is always the last window: "Smaller things in this update" and up to five lines, each with an icon.
8. **Largest text size** (`V2WhatsNewLarge`): when the tallest card doesn't fit between the heading and the button at full size, the neighbours step out of view, the window takes the full width and the space between the heading and the button, and its card scrolls inside it. The picture keeps its drawn size; the words grow.
9. **Motion 46 · What's new, card to card.** A beat (`duration-base`) after Home's arrival ends, Home blurs and frosts over while the heading fades in and the deck rises, all `duration-base` on `ease-settle`. Next slides the deck one window (`duration-base`, `ease-glide`) as the next window grows from 94% to full size. A swipe follows the finger. Closing drops the deck and clears the blur in `duration-fast`. Reduce Motion: the blur and the deck fade in and out in `duration-fast`, and each card crossfades in place. From Settings the same open plays, without Motion 25.
10. **Screen readers.** The deck is a dialog named "What's new". Each window reads "Card 2 of 5", then its title, line and where. The picture is one image with its own label. Focus moves to the heading on open and back to what opened it (the Settings row) on close.
11. **The Settings row** (`V2SettingsWhatsNew`): the first row of the group with Help and contact, Privacy policy and Terms, with a sparkle icon, "What's new" and "See what came in Rounds 1.6." It opens the same deck, from the first window, over Settings. It shows only when the app has cards for its own version.
12. **The 1.6 cards,** the first real set (Decided 14): four feature cards and an Also new card, with their pictures built from tokens so they follow light and dark, and their words in the strings file. A card can be marked for one kind of phone.
13. **The release steps, for every release from now on.** The notes template gains a "Preview cards" section. The release guide says the cards are written at release prep, next to What's new, for every release and every hotfix, with no opt-out. A fixes-only release gets at least one card, such as one that says what got fixed or smoother, and shows as the one-card window (`V2WhatsNewOne`). The release check fails any release whose notes have no cards, or whose app cards are for another version.
14. **Off in tests.** The preview is off until `main.dart` turns it on, as the launch's checks are, so no existing test or golden sees it.

**Tables:** none. Nothing on the server. No new server function, push kind or table, so `docs/names.json` doesn't change.

**Motions:** Motion 46 · What's new, card to card (new). Motion 25 · Starting up plays before it, unchanged.

**Not yet:** an opt-out for a release with nothing to say (Caleb, Dec 16: every release shows one); the server switch that holds the preview back (deep dive piece E, left for later by Caleb); cards fetched from the server or edited after a release; a history of past releases; a button on a card that opens the feature; arrows or tips over the real screen; video on a card; a push saying Rounds was updated; the tour (`tour-1`, which only joins the gate later).

**Done when**

1. A phone that had 1.5 and updates to a build with the 1.6 cards shows the deck once, on its next plain open, a beat after Home has arrived. It never comes back by itself.
2. A new install shows nothing, then or on any later open of the same version, and Welcome's intro plays as today.
3. A fixes-only update (1.6.0 to 1.6.1) shows 1.6.1's cards once. A phone that skipped versions sees only the newest release's cards. A new build of the same version shows nothing new.
4. An open by a push or a link shows nothing; the next plain open does. Coming back from the background never shows it.
5. It never shows over sign-in, setup, Allow notifications, Update required or No connection; it waits until the tabs are open.
6. Closing on the first card, or closing the app while the deck is up, counts as seen.
7. The deck matches `V2WhatsNew`, `V2WhatsNewCard`, `V2WhatsNewAlso` and `V2WhatsNewOne`, light and dark: the blur and veil, the heading, the peeks, one height for every window, the dots, Next and Done.
8. Next, both swipes, the X, a tap on the blur, a swipe down and Android's back gesture each do what Builds 6 says, on every window.
9. At the largest text size on a small phone the deck matches `V2WhatsNewLarge`, and nothing is cut off on any card. On a large phone it holds as drawn.
10. Motion 46 plays as its board, and Reduce Motion gets the crossfade. Text never changes size in the motion.
11. A screen reader hears the dialog, "Card 2 of 5", each title, line, where and picture label, and focus moves as Builds 10 says.
12. Settings shows the row as `V2SettingsWhatsNew`, light and dark. It opens the deck from the first window, and is hidden when the app has no cards for its version. Every Settings golden that changes is listed under "Look changes".
13. The 1.6 cards are as Decided 14, every title, line and Also new line inside its limit, with pictures in light and dark. A card marked iPhone only doesn't show on Android, and the dots count only what shows.
14. The after-Home gate is one place, used by the preview and proved by a test with a second, earlier show that takes the open instead.
15. The release check fails any release, a hotfix included, whose notes have no "Preview cards" with at least one card, and one whose app cards are for another version, and passes one that has both; `scripts/selftest.py` proves each.
16. No existing golden changes except Settings', the new boards are in `docs/built-boards.json` with their goldens, and `flutter analyze`, `scripts/check_all.py` and GitHub CI pass.

## Decided

Defaults I picked so the plan is complete. Caleb's yes to the plan says yes to these; any can be changed.

1. **Naming:** the feature is What's new, this piece `whats-new-1`, its plan `docs/sprints/whats-new-1-plan.md`, its branches `whats-new-1/<topic>`, its pull requests "What's new 1 · …". No sprint tag; it ships in 1.6.0. The deep dive's piece E (the server hold switch) would be `whats-new-2` if Caleb ever wants it.
2. **The look, from the canvas notes** (approved Dec 16): blur 20 (the chat hold menu's is 6) under `bg` at 70%; neighbours at 94% and 70%; dots and Next/Done; no Back button. These amounts have no token, so they go in a hand-written `lib/core/theme/whats_new_amounts.dart`, each named once with its board, as `ChatReactionAmounts.holdBlur` does. No change to `design/tokens.json`.
3. **The window is a new design-system component, `Window`** (Appendix A), not a Sheet. The Sheet page doesn't change.
4. **What's remembered:** the whole version (`1.6.0`), not the build number, under the preferences key `whats_new_seen`, read before the first frame in `main.dart` like `launch_seen`. Nothing is kept on the server.
5. **Updating from 1.5 counts as an update.** A phone with `launch_seen` already set and nothing under `whats_new_seen` is treated as coming from before 1.6 (the deep dive's last table row).
6. **It waits for a start that lands on a group's Home.** A start that lands inside a one-off's tabs waits for the next one that lands on Home. The Settings row is there for everyone either way.
7. **One show per open, tour first.** The shared gate takes an ordered list of shows; when `tour-1` is built its offer goes ahead of the preview, which then waits for the next plain open (the tour deep dive's rule).
8. **"A beat" is `duration-base` (450 ms) after Home's arrival ends:** after Motion 25 on a cold start, as the motion board says.
9. **Seen when it starts to rise** (deep dive), and also when opened from Settings, so someone who reads it there isn't shown it again on the next plain open.
10. **The version on the heading is the cards' version, written as the stores write it:** "1.6" for 1.6.0, "1.6.1" for a fixes release. It equals the installed version whenever the deck shows.
11. **The Settings row shows the cards of the version on the phone.** Every release has cards, so it is always there; if a build somehow has none (a dev build between releases), the row hides rather than open an empty deck.
12. **Largest text size is decided by fit, not by a text-scale number:** the side cards step out whenever the tallest card won't fit beside them, so a small phone at a large size gets the same layout.
13. **Card pictures are small Flutter pictures built from tokens,** one file per card, drawn from the card's picture on the canvas. They follow light and dark by themselves, need no image files, and the goldens guard them. Inside a picture, text keeps its drawn size. Each picture has a label string for screen readers.
14. **The 1.6 cards** (the canvas's stand-ins, already approved, are the real set, so no new drawing is needed):
    - Cards: Crew chat; Plans from a message; Nudge who hasn't answered; React and reply.
    - Also new, up to five: one-off plans with people outside your group (Sprint 17, in `dev`, ships in 1.6.0); date polls and headcounts in the chat; mention a friend with @; add a cost inside an event and split it; mute the crew chat on its own. "Tap a reply to jump to what it answered" drops off to make room. If `notify-1` is merged first, its line may replace the last one.
    - Part C may tune the words to the limits; the pull request shows every word, and the release prep checks them against 1.6.0's notes. If Caleb wants one-off plans as a full card, its picture has to be drawn on the canvas first.
15. **Limits:** at most four feature cards plus Also new; a title about 30 characters, a line about 90, a where line optional, Also new up to five lines. A test fails a card set over them.
16. **Per-release strings:** each card's words are strings named by card (`whatsNewCrewChatTitle`, …). Release prep removes the last release's card strings and pictures with the new set, so only the newest release's cards stay in the app.
17. **A card for one kind of phone** is a field on the card (`onlyOn: iPhone` or `Android`). None of the 1.6 cards uses it.
18. **No haptic** on open or Next: the boards don't call for one.
19. **The board goldens are made once, at the join,** with Part C's real cards, since the boards show those cards. Parts A to C test with their own fakes and make no board goldens of their own, except Part A's changed Settings goldens.
20. **Two pull requests for Caleb:** "What's new 1 · The preview" (G, A, B and C joined) and "What's new 1 · Release steps" (D, docs and scripts only, which needs nothing from the others and opens straight into `dev`).
21. **Testing,** as Caleb set on Dec 13: the full suites run on GitHub; each thread runs the tests for what it changed, `flutter analyze` and `scripts/check_all.py` locally, and goldens are made locally with CI's Flutter (project memory has the recipe).
22. **Simulator check before 1.6.0:** install the `v1.5.0` build on a simulator, open it once, then run the `whats-new-1/preview` build over it. That is the "update from 1.5" path, with no test hook in the app.
23. **A fixes release's cards are drawn like any other:** a picture of the place that changed, or, when the fixes are all over the place, one card with a picture of Home and a line such as "Smoother and steadier: fixes all over the app." That stock card is drawn on the canvas at the first fixes release, as the cards are.

## Parts

| Part | What it builds | Branch | Can start | Done when lines |
| --- | --- | --- | --- | --- |
| G | Groundwork: commits the plan, the "Design:" commit, `docs/SOURCES.md`, the agreed names, the card model, the amounts, the stubs | `whats-new-1/groundwork` | this plan approved | 14 (shape only) |
| A | When it shows: the memory, the rule, the shared after-Home gate, the wiring at start, the Settings row | `whats-new-1/when-it-shows` | G pushed | 1 to 6, 12, 14 |
| B | The window and the deck, Motion 46, the largest text layout, screen readers | `whats-new-1/deck` | G pushed | 7 to 11 |
| C | The 1.6 cards: pictures, words, Also new | `whats-new-1/cards-1-6` | G pushed | 13 |
| D | Release steps: notes template, release guide, release check and its self test | `whats-new-1/release-steps` | this plan approved | 15 |
| Join | Merges G, A, B and C, makes the board goldens, runs the checks, opens the preview's pull request | `whats-new-1/preview` | G, A, B and C pushed | 16, and 7 to 13 on the joined app |
| Close | Checks on everything together, review, phone steps, the note and the hand-off | `whats-new-1/close` | both pull requests merged into `dev` | all, on `dev` |

A, B, C and D run at the same time. G is a few hours.

### Part G · Groundwork

- **Builds:** the shape the other parts build on. Nothing on screen.
- **Does, in order:**
  1. Commits this plan unchanged as `docs/sprints/whats-new-1-plan.md`.
  2. **"Design:" commit.** Copies the six approved boards and their dark twins from the canvas at version `1797402274-4738` (or the live version, if Caleb has only moved notes since) into `design/screens/light/` and `dark/`, and `MotionWhatsNew` into `design/motion/`. Adds a "What's new piece 1 · The preview" section to `design/INDEX.md` and `design/index.json` (Motion 46), and the `Window` component from Appendix A (`design/system/components/Window/README.md` and a `preview.html` drawn from `V2WhatsNewOne`'s window), in a folder of its own as the other components are. Commit message "Design: What's new boards, Motion 46 and the Window component (Caleb, Dec 16)", saying Caleb approved the boards on Dec 16 and approving this plan said yes to the commit. The pre-edit hook blocks `design/`; Caleb's local setting allows it, and this commit is his ask.
  3. Adds the row `| Rounds · What's new | https://claude.ai/artifact/9K6fDEjbjkzf516w3Y3uTo |` to the canvas table in `docs/SOURCES.md`, after Chat.
  4. The agreed names, as stubs with their comments:
     - `lib/core/after_home/after_home_show.dart`: `AfterHomeShow` (an `order`, `Future<bool> isDue()`, `Future<void> show(BuildContext)`), and `lib/core/after_home/after_home_gate.dart`: `AfterHomeGate` with `arrived()` (Home's arrival has ended) and the list of shows. Stubs that do nothing until A fills them.
     - `lib/features/whats_new/whats_new_card.dart`: `WhatsNewCard` (id, title, line, where, picture builder, picture label, `onlyOn`), `WhatsNewAlsoLine` (icon, words), `WhatsNewRelease` (version, cards, also-new lines), with the limits as asserts and a `visibleOn(platform)`.
     - `lib/features/whats_new/release_cards.dart`: `currentRelease`, returning null until C fills it.
     - `lib/features/whats_new/whats_new_opener.dart`: `WhatsNewOpener.open(context, release, {fromSettings})`, which B fills.
     - `lib/core/theme/whats_new_amounts.dart`: the amounts from Decided 2.
     - `whatsNewOnProvider` (false until `main.dart` says) in `lib/features/whats_new/whats_new_providers.dart`.
  5. The shared strings for the frame: "What's new", the overline, Next, Done, "Card {n} of {count}", "Also new", "Smaller things in this update", the Settings row's title and line, so A, B and C never add the same key.
  6. Pushes the branch. No pull request: it joins with A, B and C.
- **Owns:** `docs/sprints/whats-new-1-plan.md`, `design/`, `docs/SOURCES.md`, and the files in step 4 at their first commit. After G, each stub belongs to the part named below.
- **Leaves alone:** every screen.
- **Gives the other parts:** the names above, as a part note `docs/sprints/whats-new-1-part-g.md`.

### Part A · When it shows

- **Builds:** lines 1 to 4, 11 and 14.
- **Screens and boards:** `V2SettingsWhatsNew` and its dark twin.
- **Owns:** `lib/core/after_home/` (fills G's stubs), `lib/features/whats_new/seen/` (the store interface `WhatsNewSeenStore`, its preferences version, the rule as one pure function), `whats_new_providers.dart`, the lines in `lib/main.dart` that read the memory and the installed version before the first frame and turn the preview on, the one line in `lib/features/home/home_screen.dart` that tells the gate Home's arrival has ended, and the row in `lib/features/settings/settings_more_rows.dart`.
- **Leaves alone:** the deck and the window (B's), the cards (C's). It calls `WhatsNewOpener.open` and tests with a fake.
- **Gives the other parts:** the gate, ready for `tour-1`: its part note says how a second show joins it.
- **Done when:** lines 1 to 6, 12 and 14. Each row of the deep dive's "When it shows and when it doesn't" table is a test of the rule or the gate. The changed Settings goldens are made and listed under "Look changes".
- **Notes:** reuse what exists rather than adding a third waiter: `RouteGate.tabsOpen` (the push tap opener's wait), `BroughtBack` for a push or link, `StartUpArrival` and `ArrivalSchedule.window` for the end of Home's arrival. The installed version comes from `InstalledVersion` (`PackageInfoInstalledVersion`), not `AppConfig.versionName`, which is typed by hand.

### Part B · The deck

- **Builds:** lines 5 to 10.
- **Screens and boards:** `V2WhatsNew`, `V2WhatsNewCard`, `V2WhatsNewAlso`, `V2WhatsNewOne`, `V2WhatsNewLarge`, their dark twins, and Motion 46.
- **Owns:** `lib/core/widgets/window/` (the component, exported from `widgets.dart`), `lib/features/whats_new/deck/`, and `whats_new_opener.dart`.
- **Leaves alone:** the rule and the gate (A's), the real cards (C's). It tests with sample cards of its own, including one tall card, one with no where line, an Also new with five lines and a one-card release.
- **Gives the other parts:** `WhatsNewOpener.open`, which plays Motion 46 from the launch or from Settings.
- **Done when:** lines 7 to 11, on sample cards (the board goldens come at the join).
- **Notes:** one height for every window means laying the cards out together and taking the tallest, as the board's hidden grid does. Reuse the setup's step dots if they match the board (a wide pill for the current dot), and `ReduceMotion` for the crossfade. Blur with a backdrop filter over the shell, as the chat hold menu does.

### Part C · The 1.6 cards

- **Builds:** line 12.
- **Screens and boards:** the four card pictures and the Also new card on `V2WhatsNew`, `V2WhatsNewCard` and `V2WhatsNewAlso` (light and dark).
- **Owns:** `lib/features/whats_new/release_cards.dart` and `lib/features/whats_new/cards/` (one picture per card), and the card strings.
- **Leaves alone:** the deck and the rule.
- **Gives the other parts:** `currentRelease` for 1.6, for the join's goldens and the Settings row.
- **Done when:** line 13, with a test of the limits and of `onlyOn`.
- **Notes:** the words are Decided 14's. Check each against `dev` on the day (a feature renamed since the boards takes its new name) and put all of them, with each picture's label, in the part note so the join copies them into the pull request.

### Part D · Release steps

- **Builds:** line 13.
- **Owns:** `docs/releases/TEMPLATE.md`, `docs/RELEASES.md`, `scripts/release.py` and its cases in `scripts/selftest.py`.
- **Leaves alone:** `lib/`.
- **Done when:** line 15.
- **Notes:**
  - The template's new "Preview cards" section asks for each card's title, line, where and picture, and the Also new lines. There is no "No preview" line: every release has at least one card (Caleb, Dec 16).
  - The guide's release step 1 gains "writes the preview cards in `lib/features/whats_new/` next to What's new, from the features' boards", and step 3 the new rule.
  - The check reads the cards' version from `release_cards.dart` (one `const` line that C writes, such as `const whatsNewVersion = '1.6.0';`, agreed in G's note) and compares it with `pubspec.yaml`'s version, on every release and hotfix. The hotfix steps in the guide gain the same line.
  - Opens its own pull request into `dev`, "What's new 1 · Release steps", since nothing in it waits for the app.

### Join · The preview

- One thread, once G, A, B and C are pushed: merges them onto `whats-new-1/preview` (cut from `dev`), keeping both sides of the strings file.
- Adds `test/board_shots/whats_new_1_shots.dart` with the six boards and their dark twins, makes their goldens with CI's Flutter, and adds them to `docs/built-boards.json` (not shipped).
- Runs `/design-check` on the deck against its boards, `flutter analyze`, the changed tests and `scripts/check_all.py`, and builds once on a simulator for Decided 22's update path if a Mac is reachable.
- Opens "What's new 1 · The preview" into `dev`, with the four part notes, every card's words, "Look changes" for Settings, and what to check on the phone.

### Close

Starts once both pull requests are merged into `dev`. One thread, `/sprint whats-new-1 close`:

- the full checks on `dev`;
- a `reviewer` pass over the piece against this plan (no migration, so no `/rls-audit`);
- the phone steps, `docs/sprints/whats-new-1-phone-steps.md`: the update from 1.5 on a real iPhone and a real Android phone, a fresh install, a push-opened start, the largest text size on a small phone, Reduce Motion, VoiceOver and TalkBack, the Settings row;
- `/handoff`: the note `docs/sprints/whats-new-1.md` and `docs/HANDOFF.md`, which says 1.6.0's release prep checks the cards against its notes.

## Appendix A · The Window component (goes into `design/system/components/Window/README.md`)

> # Window
>
> A panel that floats in the middle of the screen over the blurred app, for something to read that belongs to no one screen, such as What's new. It is not for a task: a task that belongs to what's underneath is a Sheet, and one with its own steps is a pushed screen.
>
> ## Anatomy
>
> - **Behind:** the app, blurred, under a veil of `bg` at 70%, the same in light and dark, so a heading on it reads in both. No scrim.
> - **Panel:** `surface`, `radius-xl`, `shadow-float` with the 1px `outline` edge, padded `space-4`. Inset `space-8` plus `space-2` from each side, so a neighbour can peek in.
> - **Heading:** on the blur above the window, not inside it: an optional `overline`, a `title-1`, and a close icon button on the right.
> - **Under it:** optional dots, then one `button-lg` primary button.
>
> ## Rules
>
> - Every window has a heading and a way out: the close button, a tap on the blur, a swipe down. On Android the back gesture closes it too.
> - Windows in a row are a deck: the ones before and after peek in at 94% size and 70% opacity, every window takes the tallest one's height, and a sideways swipe moves along. One window alone shows no peeks and no dots.
> - When the content won't fit beside the peeks, as at the largest text size, the peeks step out, the window takes the full width and the space between the heading and the button, and its content scrolls inside it.
> - It rises on `ease-settle` in `duration-base` as the blur comes in, and leaves in `duration-fast`. Moving along the deck is `ease-glide` in `duration-base`. Reduce Motion fades it in and out in `duration-fast` and crossfades its content in place.
> - Focus moves to the heading when it opens and back to the control that opened it when it closes. A screen reader hears it as a dialog, and a window in a deck as "Card 2 of 5".
> - One window or deck at a time, never over a sheet or a system prompt.
