# What's new piece 1 · Part C · The 1.6 cards

Built Dec 16, 2026 on `whats-new-1/cards-1-6`, from `docs/sprints/whats-new-1-plan.md`, Part C, on Part G's head (`eaf7c99`). No pull request of its own: it joins with Parts A and B on `whats-new-1/preview`.

The close folds this note into `docs/sprints/whats-new-1.md`.

## What was built

- **`currentRelease()`** (`lib/features/whats_new/release_cards.dart`) now returns the 1.6.0 release: four feature cards, then Also new with five lines. The version sits on its own line after the imports, `const whatsNewVersion = '1.6.0';`, exactly as Part D's check reads it (`^const\s+whatsNewVersion\s*=\s*'([^']*)'\s*;`, multiline). Dart needs imports first, so the line can't be the file's very first line; Part D's pattern doesn't need it to be.
- **The four pictures**, one file each in `lib/features/whats_new/cards/`, drawn from the boards' pictures with tokens only, so they follow light and dark: `ReactReplyPicture`, `CrewChatPicture`, `PlansPicture`, `NudgePicture`. Their shared parts are in `cards/picture_parts.dart`: the 16:9 ground (`WhatsNewPicture`), the coral ring (`PictureRing`), a face, a bubble, a friend's message and a pill.
- **The words**, in the strings file after G's: each card's title, line, where and picture label, the five Also new lines, and the words drawn inside the pictures. The pictures reuse the app's own words where the app has them (`tabCrew`, `crewChatTitle`, `chatPlanBring`, `chatSuggestNotNow`, `waitingTitle`, `nudgeAllButton`), so a picture says what the app says.
- **The picture amounts** (`WhatsNewPictureAmounts`, `lib/core/theme/whats_new_picture_amounts.dart`, imported where used and not exported from `theme.dart`, so it touches no shared file): the drawn width, the drawn reactions (22) and badges (14), the tile icon and pill icon (the app's own amounts), and the inset past a face.
- **One new icon, `AppIcons.at`** (`assets/icons/at.svg`), drawn from Also new's "Mention a friend with @" line. It is the one change outside Part C's files: a new last entry in `lib/core/widgets/icons/app_icons.dart` (G's). If B also adds an icon at the end, the join keeps both.

## The cards, as the pull request should show them

In the boards' order (V2WhatsNew is card 1 of 5, V2WhatsNewCard card 2, V2WhatsNewAlso card 5). Decided 14 lists the same four in another order; the boards' order is kept since the join's goldens draw the boards.

| # | Title | Line | Where | Picture label |
| --- | --- | --- | --- | --- |
| 1 | React and reply | Answer any message with a reaction, or reply right under it. | In every chat | A message in a chat with the reaction row open above it |
| 2 | Crew chat | Talk with your whole group, not just about one event. | Crew tab, under your group | The Crew tab with the crew chat card |
| 3 | Plans from a message | Turn a message into a bring list item or a cost. In the crew chat, an event or date poll. | In every chat, under your message | Your message I'll bring chips, with a suggestion under it to add it to the bring list |
| 4 | Nudge who hasn't answered | Hosts can nudge everyone who hasn't answered, all at once. | Your event, Waiting on | Still waiting on, with people who haven't answered and a Nudge all button |

Also new ("Smaller things in this update."), with each line's icon:

1. One-off plans with people outside your group (`ticket`)
2. Date polls and headcounts in the crew chat (`poll`)
3. Mention a friend with @ (`at`, new)
4. Add a cost inside an event and split it (`planSplit`)
5. Mute the crew chat on its own (`bellOff`)

No card is marked for one kind of phone.

## Decisions made along the way

- **C1, words checked against `dev` on Dec 16** (the plan's note for Part C). Each change from the boards:
  - **Plans from a message's line.** The board's "Turn "I'll bring chips" into a bring list item, a cost or a date poll." promised a date poll from an event's chat. In `dev` an event's chat offers Add to bring list and Split it, and only the crew chat makes an event or a date poll (Caleb, Dec 15; `PlanHold.offers`). The line now says so, in 89 characters. The picture stays as drawn: it is an event's chat with the bring list suggestion, which is right.
  - **Nudge's where line and picture.** The board said "Your event, Who hasn't answered". In `dev` the host's button is "Waiting on {count}" and the screen it opens is titled "Still waiting on" (nudges-1). The where line is "Your event, Waiting on", and the picture's heading reuses `waitingTitle`.
  - **Crew chat's where line.** The board said "Crew tab, at the top". In `dev` the crew chat card sits under the group's own card, so it reads "Crew tab, under your group".
  - **Date polls and headcounts** says "in the crew chat", which is where both are.
- **C2, Also new as Decided 14:** one-off plans first; "Tap a reply to jump to what it answered" dropped. `notify-1` isn't in `dev` (its PR is open), so its line isn't here.
- **C3, the one-off plans icon is `ticket`,** the icon the one-off guest page uses. No board draws this line.
- **C4, pictures are drawn at a fixed width and shrink as one image.** A picture is laid out at least as wide as on the boards' phone (246 points of drawing inside the 278-point picture) and, in a narrower window such as a 320-point phone, scales down whole, words and all, rather than squeeze its drawing (Builds 8: "the picture keeps its drawn size"). In a wider window it lays out wider, as the board's CSS does. Its words never grow with the text size.
- **C5, cut off as the board cuts off.** What doesn't fit the 16:9 panel is clipped at its edge, evenly top and bottom where the board centres the drawing and at the bottom where it starts at the top, as the board's `overflow: hidden` does. The suggestion row under "I'll bring chips" shrinks as one if its words come out wider than drawn, rather than spill.
- **C6, a picture brings its own text ground** (a transparent `Material`), so its words draw in the theme's look wherever the deck puts the picture, and it is one image to a screen reader (`ExcludeSemantics`; B gives it the card's label).
- **C7, the seams test's "until Part C, the app has no cards"** is removed, since this part is that change; `release_cards_test.dart` takes its place. Its unneeded `foundation.dart` import went with it, which `flutter analyze` flagged.

## Known bugs and rough edges

- The suggestion in the picture is drawn as the What's new board draws it: "Not now" as a pill with words. The chat itself (Chat piece 6) draws Not now as a small ×, and edges the chip in lavender. The picture is a drawing of the idea, as approved; say if it should match the chat exactly.
- The picture names (Jordan, Priya, Sam, Alex, Morgan, The Usuals) are made up, as on the boards.

## Done-when checks

- **Done when 13** (`test/features/whats_new/release_cards_test.dart`): the release is 1.6.0 on the line Part D reads; the four cards in order and five Also new lines; `overLimits` is empty; every word above, with each Also new icon; every card shows on iPhone and Android (five windows each); a card marked for one phone leaves the other phone's deck, dots and all; each picture draws without overflow, light and dark, on a 320- and a 430-point phone, at 1x and 3x text, with every word in it at its drawn size; each picture is 16:9; the words inside a picture are hidden from screen readers.
- The board goldens with these cards are the join's.

## Phone steps

None on their own. The join's simulator check sees the cards in the deck.

## Checks

On this branch, with Flutter 3.50.3 (CI's):

- `python3 scripts/check_all.py`: clean.
- `flutter analyze`: no issues.
- `flutter test test/features/whats_new test/core/widgets/app_icon_test.dart`: all passed.
- The full suite runs on GitHub CI at the join.
