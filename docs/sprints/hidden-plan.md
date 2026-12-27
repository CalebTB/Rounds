# Rounds+ out of sight · the plan

**Approved by Caleb on Dec 27, 2026** (4:27 PM Central, card: "Approve, plain line"), with the Decided list as written. Written the same day against `dev` at `118b2dc`.

**What Caleb said** (Dec 27, 2026, 4:17 PM Central): "stay hidden, only the buy screen of Rounds+ will show what it has to offer, never the app while using it for planning since it seems disingenious"

**The rule, as read here:** a group without Rounds+ never sees a lock, a label, a hint or an empty spot for something it doesn't have. What it can't use isn't there. The one way in is a plain "Rounds+" row in Group settings, which opens the Buy screen, and only the Buy screen says what Rounds+ gives.

## What was found

### Built, in `dev`

| Where | What a free group sees today | What hidden means | Anything of theirs lost? |
| --- | --- | --- | --- |
| A past event's Photos page (`lib/features/photos/locked/photos_locked_page.dart`) | A second page beside Details: three example photos behind a padlock, "Keep this night's photos", a Rounds+ chip and See Rounds+ | No Photos page and no switch. A past event is one page, as an upcoming one already is | No. A group that never had Rounds+ has no photos |
| Settings, App icon (`lib/features/app_icon/`) | The row, and a picker with five icons behind padlocks, a Rounds+ card and See Rounds+ | No App icon row until one of your groups has Rounds+ | No. The app puts Standard back by itself when Rounds+ ends, and tries again each time it opens |

### Built, and only for a group whose Rounds+ has ended

| Where | What it shows | What this plan does | Anything of theirs lost? |
| --- | --- | --- | --- |
| Over the event's photos and the album (`photos_lapsed_line.dart`) | "Rounds+ ended on Mar 3. You can still see and save every photo." and a Renew button | Keeps the line, takes Renew off (Caleb, Dec 27) | **Yes, if it were hidden whole:** Add would vanish with no reason. The photos themselves stay either way |
| A past event with no photos | The locked page again | No Photos page | No |
| Group settings, the Album row with nothing in it | "No photos yet", for an album nobody can add to | No row until there is a photo | No |
| The crew chat, two grey lines (`chat_locked_line.dart`, `chat_clearing`) | Where locked messages start, and 14 days before they are deleted | Stays as built. Caleb approved both this morning (11:13 AM) | **Yes, if hidden:** messages would be deleted without warning |
| Adding a photo as Rounds+ ends | "Rounds+ has ended for this group." under the photo that failed | Stays. It is the reason something failed | It would fail with no reason |

### Planned or drawn, not built

| Board | What it shows | What happens to it |
| --- | --- | --- |
| `V2ThemeSettingsFree`, `V2ThemeLocked`, `V2ThemeLockedMember` | A Theme row with a chip, and the four themes behind padlocks | Removed. A free group has no Theme row |
| `V2ThemeLapsed` | The locked picker with Renew | Removed. The row goes; the pick is kept on the server and comes back with Rounds+ |
| `V2NudgeVoiceRowFree`, `V2NudgeVoiceLocked` | A Nudge voice row with a chip, and locked voices | Removed. A free group has no Nudge voice row |
| `V2PlusLockedKit`, `V2PlusLocked`, `V2PlusDroidLocked` | The shared locked look | Removed. Nothing uses it |
| `V2PlusManageFree` | The Rounds+ row over Group settings, with "Photos, themes and more for all of you." | Redrawn: the same row with only the word Rounds+ |
| `V2PlusBuy` and its other states | What Rounds+ gives, in six lines. **Address search is missing** | Redrawn with address search in the Search line. Close goes back to Group settings |
| Motion 66 (opening the Buy screen) | Starts from the locked Photos page | Redrawn from the Group settings row |
| Motion 68 (Rounds+ turns on) | Two halves: Group settings, and a past event whose lock opens | The past-event half goes, since buying is only from Group settings |
| `V2FreePastCoverLocked` | The locked Photos page under a cover | Removed |
| `V2FreePastCover` | A free group's past event with a Details and Photos switch | Redrawn without the switch |

### Checked, and already right

Search, address search and recent places, any emoji, the longer wishlist, poll and Find a date, the album's Crew card, the photo ask in chat, the tour's nine stops, and pushes. None says a word to a group that never had Rounds+.

### Easy to miss

- **The line under a member's Group settings** is drawn as "Only the owner can rename the group, change its photo **or theme**, or remove members." A free group would read about a theme it can't see. It keeps today's words.
- **What's new for 2.0.** Its cards show to everyone after the update, so a card about photos or themes would be the app advertising Rounds+. See Decided 7.

---

# Piece `hidden-1` · Free groups see nothing about Rounds+

**Goal:** take the two locked screens that are already built out of the app.

**Needs first:** this plan approved. No new boards: what is left looks as it did before Rounds+.

**Builds**

1. **No Photos page for a free group.** A past event is Details alone. The same for a group whose Rounds+ ended, on an event with no photos.
2. **No App icon row** in Settings until one of the person's groups has Rounds+. It answers from what the phone remembers, so it doesn't pop in late, and it appears by itself when Rounds+ starts.
3. **The picker loses its locked state:** the card, the padlocks and See Rounds+. If Rounds+ ends while it is open, it goes back to Settings.
4. **The line after Rounds+ ends loses Renew.**
5. **The Album row** in Group settings shows with Rounds+, or while there are photos.
6. **A test that keeps it so.** It lists every sentence in the strings file that says Rounds+ or Renew, and where each may show. A new one fails until it is put on the list on purpose. A second test opens Home, an upcoming and a past event, the crew chat, Crew, Group settings and Settings as a free group and looks for those words.

**Tables:** none. **Motions:** none. **Tour:** no change.

**Not yet:** the Rounds+ row in Group settings and the Buy screen (`plus-1`). Until they exist a free group sees nothing about Rounds+ anywhere, which is fine: none of this ships before 2.0.

**Done when**

1. A free group's past event has no switch and swiping does nothing.
2. A free group's Settings has no App icon row. Give one of the person's groups Rounds+ and it appears; end it and it goes, and the icon is Standard at the next open.
3. A group whose Rounds+ ended still sees and saves every photo, and nothing it had is out of reach.
4. Builds 6's two tests pass.
5. No golden changes but the ones listed under "Look changes" in the pull request.

## Part

One part, which also closes the piece: it is mostly taking things out.

| Part | What it builds | Branch | Starts after |
| --- | --- | --- | --- |
| `hidden-1` | All of the above. Pull request "Hidden 1 · Free groups see nothing about Rounds+" | `hidden-1/free-groups` | this plan approved |

**Owns**

- `lib/features/photos/event/event_photos_access.dart` (a free group has no page; the locked kind goes)
- `lib/features/photos/locked/`: `photos_locked_page.dart`, `photos_locked_examples.dart` and `rounds_plus_chip.dart` are deleted, `photos_lapsed_line.dart` changes. `open_rounds_plus.dart` stays: the crew chat uses it, and `plus-1` B points it at the Buy screen
- `lib/features/photos/album/album_manage_row.dart`
- `lib/features/app_icon/`: `app_icon_locked_card.dart` is deleted; `app_icon_view.dart`, `app_icon_screen.dart`, `app_icon_mark.dart`, `app_icon_row.dart`, `app_icon_providers.dart` change
- `lib/features/settings/settings_app_icon_row.dart`
- `lib/core/navigation/app_tabs.dart` and the comment in `app_routes.dart`: Group settings under App icon was only for See Rounds+
- `lib/core/theme/photo_amounts.dart` and `app_icon_amounts.dart`, for the amounts only the locks used
- Strings that go: `photosLockedSeePlus`, `photosLockedChip`, `photosLockedExamples`, `photosLockedTitle`, `photosLockedBody`, `photosLockedRenew`, `appIconLockedLabel`, `appIconPlusChip`, `appIconLockedBody`, `appIconSeePlus`
- `test/board_shots/photo_shot_kit.dart`: it reads the example pictures' names from `photos_locked_examples.dart`, so the names move into the kit
- Goldens and `docs/built-boards.json`: `V2PhotosLocked` and `V2AppIconLocked` go, light and dark; `V2PhotosLapsed` and `V2AlbumLapsed` are made again. Their entries in `test/board_shots/photos_1_event_shots.dart` and `plus_2_app_icons_shots.dart`
- Tests beside all of these, and the two new ones
- `docs/sprints/photos-1-phone-steps.md` (steps 7.2, 7.3, 8.2 and 8.3) and the "See Rounds+" line in `docs/handoff/decisions.md`
- `design/`, with this approval as the yes: `V2PhotosLocked` and `V2AppIconLocked` with their dark twins are removed, `V2PhotosLapsed` and `V2AlbumLapsed` replaced, and the two introductions in `INDEX.md` that describe padlocks

**Touches in files another thread is changing, a line or two each**

| File | Whose | The change |
| --- | --- | --- |
| `lib/features/photos/event/event_photos_page.dart` | `photos-2` B | The locked branch at the top of `build` goes |
| `lib/features/event/event_screen.dart` | `photos-2` C | One comparison with the locked kind |
| `test/features/photos/event/event_pages_test.dart` | `photos-2` C | The locked test becomes "a free past event has no Photos page" |

**Leaves alone:** `assets/photos/`. The board shots use the three pictures, and `plus-1` B needs example photos for the Buy screen's fan and swaps in the ones its board draws. `lib/features/chat/` too.

**Phone steps:** Done when 1 to 3, on one iPhone, in the pull request.

---

# `themes-1` Part C · The picker, ready to hand out

Boards approved by Caleb on Dec 27, 2026, 11:20 AM Central ("approve softer still"), on the canvas [Rounds Themes](https://claude.ai/artifact/JqRWGzoDzrkwPiS1n7qD6Q). With the four free and ended boards gone, nine are left: `V2ThemeSettings`, `V2ThemePick`, `V2ThemePicked`, `V2ThemeSettingsPicked`, `V2ThemeFailed`, `V2ThemeMember`, `V2ThemePickedForest`, `V2ThemePickedSunset`, `V2ThemePickedMono`, each with a dark twin, and Motions 72 (`MotionThemeChange`) and 73 (`MotionThemeGroups`).

**Branch:** `themes-1/picker`, **cut from `themes-1/engine`** (`882a267`), not from `dev`, because the picker fills the engine's seam. The engine is 243 commits behind.

**First, in this order**

1. **Merge `dev`.** A trial merge conflicts in four files only: `settings_screen.dart`, `app_en.arb` and the two generated strings files. Keep both sides and make the generated files again.
2. **The softer light colors, in a commit of their own.** The branch still has the Dec 24 ones. Copy `project/themes.md` and `project/themes/` from the design system artifact (`3660d385-e9bc-47d6-bfdc-9d922c44dd9a`) with `/mnt/project-files/design/everyday-themes/apply_to_repo_design.py`, then `dart run tool/generate_theme.dart`.

   | Light side | Page and border | Chips and fill | Cards | Was (page, fill, cards) |
   | --- | --- | --- | --- | --- |
   | Ocean | `#E3EFF7` | `#CFE3EF` | `#FFFFFF` | `#BFDDEE`, `#D3E8F3`, `#F2F9FD` |
   | Forest | `#E9EEDE` | `#D8E1C6` | `#FFFFFF` | `#CEDCB9`, `#E2E6CB`, `#FBF6E8` |
   | Sunset | `#FFEBDC` | `#FFD9BE` | `#FFFFFF` | `#FFCDA8`, `#FFE0C9`, `#FFF5EC` |

   Mono and every dark side stay. White cards are the app's own, so the new file leaves `surface` and `raised` out for these three. One test then has to change with them: `group_themes_test.dart` line 183 says a worn card is never the app's own color, which is no longer so on the light side of these three. It keeps saying it for the rest. The design folder's contrast check passes on all eight sides (run Dec 27). The rest of `group_themes_test.dart` and `token_contrast_test.dart` must pass as they are.
3. Copy the nine boards, their dark twins and the two motions into `design/`, by script, and list them in `INDEX.md` and `index.json`.

**Builds**

1. **The Theme row** in Group settings, only with Rounds+: after Group photo for the owner, after Owner for a member, who reads the pick and can't open it.
2. **The picker page:** Original and the four, each with its small preview in the phone's light or dark side. A tap changes it at once. A save that fails puts the look back with "Couldn't change the theme. Try again."
3. **The server:** a new table `group_themes` (the group, the theme, who picked it, when) that members read and hear live and nobody writes directly, and `set_group_theme(group_id, theme)`, which refuses anyone but the owner and any group without Rounds+.
4. **The source:** fills `groupThemeSourceProvider`. It answers at once from the phone's copy, and Original for a group without Rounds+ (`groupHasPlusProvider`).

**Defaults**

- **C1.** A table of its own, because `groups` isn't sent live today: Done when 4 (a member's phone follows within seconds) needs something that is.
- **C2.** Picking Original saves "original" and never deletes the row, so other phones hear it like any change.
- **C3.** The pick is kept when Rounds+ ends and comes back with it. Nothing in the app says so.
- **C4.** "Try a theme" in Settings (development builds only) goes, since the picker does its job. The names of the looks move out of its file.
- **C5.** The member's line gets "or theme" only while the Theme row shows.

**Owns**

- `supabase/migrations/` (one new file, dated after every one in `dev` when it is written, with the next free error code) and `supabase/tests/group_themes_test.sql`, plus the lists other tests keep of live tables and definer functions (`crew_finish_access_test.sql`, `events_finish_access_test.sql`, `definer_search_path_test.sql`); `docs/names.json`
- `lib/features/group_theme/` (new: the page, its rows and previews, the row for Group settings, the repository, the phone's copy, the source)
- `lib/features/manage/manage_owner_body.dart` and `manage_member_body.dart` (placing the row, and C5)
- `lib/core/navigation/app_routes.dart` and `app_tabs.dart` (the picker under each way into Group settings), after `hidden-1` is in `dev`
- `lib/core/appearance/group_theme_*.dart`, `lib/main.dart` and `lib/features/settings/settings_screen.dart` (giving the source, taking "Try a theme" out); `settings_try_theme.dart` and its test are deleted
- `design/system/themes.md`, `design/system/themes/`, the boards above, and `lib/core/theme/generated/`
- One new amounts file in `lib/core/theme/` for the previews; one block at the end of `app_en.arb` under the prefix `groupTheme`
- Tests beside all of these, and a fake for the repository in `test/support/`

**Leaves alone:** `lib/features/photos/`, `album_manage_row.dart` (`hidden-1`), `lib/features/home/`, `events/` and `event/` (`photos-2` C), `docs/built-boards.json` and the goldens (the Join).

**Starts after:** nothing, it can start now. It can run beside `hidden-1` and `photos-2`. The Join, `themes-1/themes`, is as planned and starts from C, which already holds B.

---

# Changes to approved plans

Folded into the plans in the project files on Dec 27, 2026, each with a line under its approval. The repo's copies in `docs/sprints/` are the older ones.

**`2.0-plan.md`**

- The rule, last sentence becomes: "A group without Rounds+ never sees it anywhere but one plain Rounds+ row in Group settings, which opens the Buy screen. Only the Buy screen says what Rounds+ gives (Caleb, Dec 27)."
- The table, Photos, Free: "None, and nothing shows in its place." Themes and Extras, Free: add "and nothing shows in its place."
- Order of work 1: "the locked states" goes from the board order.
- Launch, What's new: "What's new cards for 2.0, about what everyone gets. No card is about Rounds+."

**`plus-plan.md`**

- `plus-1` boards: "the 'This is part of Rounds+' locked state used across the app" goes.
- Builds 4 gains: "Without Rounds+ it is one plain row, only the word Rounds+, for every member."
- Builds 5 becomes: "**No locked state.** What a free group can't use isn't shown. Any member can open the Buy screen from the Rounds+ row and buy. The Buy screen lists everything Rounds+ gives, address search included, since nothing else in the app does."
- Builds 6, last sentence becomes: "On Android the free group's row opens the same screen with 'Buy on an iPhone for now' and no price."
- Done when 6: "and the locked state" goes. Add 8: "A free group sees Rounds+ in one place only, the row in Group settings."
- `plus-2` Done when: "a free group sees them locked" becomes "a free group doesn't see them".
- Parts, `plus-1` C becomes: "The pass in Group settings, the plain row, Android's version".

**`photos-plan.md`**

- `photos-1` boards: "the locked Photos page for a free group" goes.
- Builds 7 becomes: "**Free groups:** no Photos page, on any event. (Built locked in `photos-1`, taken out in `hidden-1`.)"
- Builds 8 gains: "A line says Rounds+ ended, with no button. An event with no photos has no Photos page."
- Done when 8 becomes: "... and a free group's events, past and upcoming, have no Photos page."
- Decided 12 becomes: "There is no See Rounds+ on photos. The way in is Group settings."
- Decided 16, last sentence becomes: "A free group's past event has no Photos page (Caleb, Dec 27; `hidden-1`)."
- `photos-2` C: `V2FreePastCoverLocked` isn't built, and `V2FreePastCover` is built without the switch.

**`themes-plan.md`**

- Boards: "(with its locked and lapsed states)" goes.
- Builds 4 gains "The row shows only with Rounds+." Builds 5 becomes: "**Free and lapsed groups** have today's look and no Theme row. The pick is kept and comes back with Rounds+."
- Parts, C: "the picker and its locked states" becomes "the picker", with the files, order and defaults above. Its branch is cut from `themes-1/engine`.

**`limits-search-plan.md`**

- Decided 22 becomes: "The same rule now covers the whole app (Caleb, Dec 27; `hidden-plan.md`). The two grey crew chat lines stay, for a group whose Rounds+ ended."

`places-plan.md`, `act-plan.md` and `menus-1-plan.md` don't change.

# Boards to change

All drawing only, for the boards threads. None holds up `hidden-1` or `themes-1` C.

| Canvas | Remove | Redraw |
| --- | --- | --- |
| Rounds · Rounds+ | `V2PlusLockedKit`, `V2PlusLocked`, `V2PlusDroidLocked`, `V2NudgeVoiceRowFree`, `V2NudgeVoiceLocked`, `V2AppIconLocked`; the past-event half of Motion 68 | `V2PlusManageFree` (no second line); `V2PlusDroidManageFree` (**new**, the plain row on Android, in place of `V2PlusDroidLocked`); the Buy screens (address search in the list, Close to Group settings); Motion 66 (from the row); Motion 68 (Group settings only; it may show the hidden rows arriving: Album as drawn, Theme and Nudge voice new) |
| Rounds Themes | `V2ThemeSettingsFree`, `V2ThemeLocked`, `V2ThemeLockedMember`, `V2ThemeLapsed` | None |
| Rounds · Photos | `V2PhotosLocked`, `V2FreePastCoverLocked` | `V2FreePastCover` (no switch); `V2PhotosLapsed` and `V2AlbumLapsed` (no Renew) |

The pass boards thread makes every change in the Rounds · Rounds+ row, `V2AppIconLocked` included. In the same pass it rewrites the canvas notes that describe the old behaviour: the Buy screen "opened by every See Rounds+", the locked section, the nudge voices, the app icons ("you see all five with a lock"), and the yellow line with Renew. Renew stays in Group settings (Decided 4); over photos it goes.

The Rounds+ pass boards were never approved, so these changes go in before Caleb looks at them. Each board has a dark twin that changes with it.

# Decided

Caleb's:

1. A free group never sees Rounds+ outside the Buy screen (Dec 27, 4:17 PM Central). Over the photos of a group whose Rounds+ ended sits a plain line with no button: "Rounds+ ended on Mar 3. You can still see and save every photo." (Dec 27, 4:27 PM Central).

Defaults, approved with the plan. Any can change:

2. **One plain Rounds+ row in Group settings is the way in,** for every member, with no second line and no chip. It was the coordinator's recommendation, and his answer didn't object to it.
3. **Hidden means gone:** no gap, no grey row, no word.
4. **A group whose Rounds+ ended is told only where something of its own stopped or is about to go:** the photos line, without Renew, and the two crew chat lines. Themes, icons, nudge voices and the limits go back without a word. Group settings says "Rounds+ ended on Nov 15" with Renew, as drawn.
5. **People who have Rounds+ can still read its name,** such as "All but Standard come with Rounds+ in The Usuals. If it ends, your icon goes back to Standard."
6. **App icons follow the person:** the row shows if any one of their groups has Rounds+ (Caleb, Dec 25).
7. **What's new for 2.0 has no Rounds+ card.** It covers what everyone gets: answering from a notification, event covers, recent places. The App Store page and the website are outside the app and can say what Rounds+ is.
8. **No tour stop is ever about Rounds+.**
