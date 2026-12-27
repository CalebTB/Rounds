# Raised limits piece 1 · Part B · Any emoji

Built Dec 27, 2026 on `limits-1/reactions`, from the approved raised limits and search plan with amendment 1 (Caleb, Dec 27, 2026), Part B. The plan is `docs/sprints/limits-search-plan.md`. Cut from `dev` at `5640960`, after Part G (pull request 178) and the emoji test (Part T). Pull request 188 into `dev`: "Limits 1 · Part B: any emoji".

The close folds this note into the piece's own note.

## What was built

**Builds 3, any emoji with Rounds+.** Where a chat's group has Rounds+, the hold menu's row ends in a seventh spot. Tapping it opens the phone's own emoji keyboard on iPhone and Google's emoji picker on Android. One emoji becomes your reaction, in place of the one you had. The six stay one tap away the whole time. Without Rounds+ the spot isn't there, and nothing says so.

| Board | What it is in the app |
| --- | --- |
| `V2ReactMore`, `V2ReactMoreOwn` | The row of seven: the six, then the spot (`ChatEmojiSpot`) |
| `V2EmojiPick` | iPhone: the spot open, the actions gone, the message lifted clear of the keyboard |
| `V2EmojiPickDroid` | Android: the same over Google's picker, which rises as a panel |
| `V2EmojiLetters` | A letter typed: "That's a letter. Tap ☺ on your keyboard for emoji." Nothing is sent |
| `V2EmojiReacted` | Emoji badges under a message, after the six, in the order they were first given |
| `V2EmojiYours` | Your own emoji lit in the seventh spot. Tapping it takes it back |
| `V2EmojiWho` | Who reacted, with a filter and a mark for each emoji |

Each has its dark twin. All sixteen goldens are new.

**Motion 74** (`MotionAnyEmoji`). The seventh spot pops in one stagger after the sixth. On a tap the actions fade and the spot crossfades to its waiting ring, both in `durationFast`. The message and its row lift only as far as they must to clear the keyboard, and never drop back. On Android the picker's panel slides up in `durationBase` on `easeGlide`. The emoji picked flies from the spot to its place under the bubble in `durationBase` on `easeSettle`, the menu clears behind it in the same time, and the badge pops as it lands. With Reduce Motion on nothing flies, slides or pops: the emoji is given at once and the picker fades in.

**The notification's words** (Decided 19): "Sam reacted 🥧: I'll bring the pie." under the chat's title. `reactionKey` in `send-push/words.ts` gives `pushChatReactionEmoji` for a reaction that is an emoji, and still nothing for one it doesn't know.

**The two phones' pickers**, behind one interface (`EmojiKeyboard`, `chat_emoji_keyboard.dart`):

- iPhone (`ios/Runner/EmojiKeyboard.swift`): a hidden text field whose keyboard is asked to be the emoji one. Only the public way the emoji test called Way 1. No private call.
- Android (`EmojiPicker.kt`): `androidx.emoji2:emoji2-emojipicker` 1.7.0, shown as a view inside the hold menu, in the app's light or dark by the colour under it.

## What was left out, and why

- **Nothing about Rounds+ for a free group** (Caleb, Dec 27): no lock, no "pick any emoji" line. The board's small line under the open spot is not built either: with the iPhone emoji keyboard turned off there are no extra words (Caleb, Dec 27, in the test thread).
- **`chat_message.dart`, `chat_rows.dart`, `chat_body.dart`** are untouched, as the plan says.
- **`react_reply_picture.dart` and `fake_chat_repository.dart`** needed no change: both still compile and their tests pass.
- **The crew chat's "Messages are kept" line** is Part C's. The goldens here still show "Messages clear after a year" (see "For the other parts").

## Schema changes

None. The server took any emoji in Part A (`20261225233000_plus_limits.sql`).

## Decisions made along the way

All defaults, waiting on Caleb.

- **B1: a reaction is one of two kinds in the code**, the six (`RoundsReaction`) or an emoji (`EmojiReaction`). `ChatReaction.like` and the rest still read as before.
- **B2: a heart with and without its colour mark is one reaction on the phone.** It is sent as the keyboard gave it and shown as it was first given.
- **B3: the phone checks "is this one emoji" with the server's own rule**, copied character for character. A test fails if the two ever differ.
- **B4: an emoji badge shows its count from 2, like the six.** The boards draw a "1" beside a single emoji. Say if you want the 1.
- **B5: Who reacted keeps its shipped look**: the filters wrap and the marks are the size they were. The board draws them a touch smaller on one row.
- **B6: the seventh spot shows when the group has Rounds+, or when an emoji of yours is on the message.** Tapping your lit emoji takes it back and closes the menu. To pick another emoji without Rounds+ there is no way, which is Decided 11.
- **B7: with the keyboard open, a tap outside closes the whole menu**, and each of the six still works.
- **B8: the message lifts only as far as needed.** On iPhone it follows the keyboard's real height. On Android the panel is 302 points plus the bottom inset, and never more than 55% of the screen. The gap over either is 28 points.
- **B9: the emoji is given as its flight lands**, about a third of a second after the tap. It flies to the bubble's lower edge at its side, where a first badge sits. Beside other badges it lands up to a badge's width off, then the badge pops in its true place.
- **B10: under Reduce Motion the message still moves clear of the keyboard**, since staying under it would hide it.
- **B11: an emoji the server refuses because Rounds+ ended** (RD105) is put back quietly, the limits are read again, and nothing is said. The spot is gone the next time the menu opens.
- **B12: the notification has no app version gate.** An older app that reads an emoji reaction ignores it, as it does any reaction it doesn't know.
- **B13: an event's chat asks whether its group has Rounds+ the first time its hold menu opens**, not when the chat opens. Part G's test "an event's chat never asks for a group's limits" opens the chat and looks, and still passes untouched. The answer then stays for the session. On the first hold of a session the seventh spot can come in a frame after the six.
- **B14: Google's picker is a blank panel in the Android golden**, and the iPhone goldens leave the keyboard's room empty. A test can draw neither.
- **B15: the Android picker's theme is a new resource file**, `res/values/emoji_picker.xml`, so `styles.xml` isn't edited.

## Names added or changed

No table and no server function. New strings: `chatReactMoreLabel`, `chatEmojiPickLabel`, `chatEmojiLetterHint`, `pushChatReactionEmojiTitle`, `pushChatReactionEmojiBody`. New amounts in `ChatReactionAmounts`. Two platform channels: `rounds/emoji_keyboard` and the view `rounds/emoji_picker`.

## For the other parts

- **Part C** also edited `lib/features/chat/chat_thread_controller.dart`. This part changed only its reactions section (`_setMine`, one import). Whichever merges second takes both.
- **Part C (pull request 187) and this part both add lines at the end of** `lib/l10n/app_en.arb`, `docs/built-boards.json` and `test/board_shots/board_shots.dart`. Git can't join those by itself. Whichever merges second keeps both sets, then runs `flutter gen-l10n`.
- **Goldens to remake at the Join.** The eight boards here are shot in the crew chat. Once Part C's "Messages are kept" is in, remake them: `flutter test --no-pub --update-goldens test/board_shots/board_shots_test.dart --plain-name Emoji`, and again with `--plain-name ReactMore`.
- **`act-1` B and C** also change the Xcode project, `MainActivity.kt` and `android/app/build.gradle.kts`. Keep both sides. This part's lines: four entries for `EmojiKeyboard.swift` in the project file, three lines in `AppDelegate.swift`, `configureFlutterEngine` in `MainActivity.kt`, and one `dependencies` block in the Gradle file.
- **Files touched outside what the part owns**, each the smallest change that would do:

  | File | Why |
  | --- | --- |
  | `ios/Runner/AppDelegate.swift` | Three lines that start the emoji keyboard's channel |
  | `android/app/src/main/kotlin/com/calebbyers/rounds/MainActivity.kt` | Registers the picker |
  | `android/app/src/main/res/values/emoji_picker.xml` | New: the picker's theme (B15) |
  | `supabase/functions/send-push/push_size_test.ts` | The size test wants a longest value for each new word: `emoji` |
  | `lib/l10n/generated/` | Made again by `flutter gen-l10n` |
  | `test/board_shots/board_shots.dart` | Two lines that list this part's shots |
  | `test/support/fake_emoji_keyboard.dart`, `test/features/chat/chat_any_emoji_kit.dart` | New: the stand-in keyboard and the tests' shared setup |

- **Part G's test name** "an event's chat never asks for a group's limits" now holds only until the hold menu opens (B13). The close may want to word it so.
- `wordsFor` in `words.ts` now also passes `emoji` to the words, beside `reactionKey`.

## Known bugs and rough edges

- **The Swift file was never compiled.** A cloud thread has no Mac. It follows the emoji test's Way 1, which ran on Caleb's iPhone, but this file is new. The Kotlin is compiled only by CI's Android build.
- **Goldens can't show emoji.** The test font has none, so every emoji is an empty box in the sixteen goldens. Their look is a phone step.
- On iPhone the chat's own message box, behind the blur, rises with the keyboard too.
- The flight's landing place is close, not exact, beside other badges (B9).
- An emoji of two or more joined people or a flag is one reaction. Very long joined emoji over 24 characters are refused by the phone as by the server.

## Done-when checks

| Line | Result | How |
| --- | --- | --- |
| 4. A free group sees nothing about it (the hold menu's share) | Passed | `chat_any_emoji_test.dart`, "Done when 4": no seventh spot, no word about Rounds+, and a one-off's chat has the six |
| 5. The seventh spot shows when the group gets Rounds+ and goes when it ends, without closing the app | Passed | `chat_any_emoji_test.dart`, "Done when 5": with the menu open, with the keyboard open, and after a refusal |
| 6. Real iPhone and real Android | Not run | Phone steps 1 to 9 |
| 8. A notification with the emoji in it | Passed for the words; the delivery is a phone step | `words_test.ts`: "Sam reacted 🥧: I’ll bring the pie." Phone step 10 |
| 9. Screens match their boards, light and dark, small and large phone, largest text | Passed, but for the emoji themselves | Sixteen goldens; `chat_any_emoji_motion_test.dart`, "Done when 9", on 320x568 and 430x932 at 1.0x, 2.0x and 3.1x text. Phone step 3 for the emoji |

## Phone steps

Use a group with Rounds+ (the test switch from `plus-1` A) and a second phone in the same group. Sign in as Sam on the first.

1. **The spot.** Crew chat, hold a friend's message. The row has seven spots, the last a small face with a plus. Hold a message in a group without Rounds+: six, and nothing else.
2. **iPhone, the keyboard.** Tap the seventh spot. The emoji keyboard opens, the actions go, the message stays clear of the keyboard. Tap an emoji: it flies to the message and its badge pops. The other phone shows it.
3. **How emoji look.** Give a pie, a red heart, a flag, a family and a thumbs-up with a skin tone. Each is one badge, centred in its pill, not cut off, light and dark. Who reacted shows each with its own filter.
4. **A letter.** Open the spot, switch the keyboard to letters and type one. "That's a letter. Tap ☺ on your keyboard for emoji." shows and nothing is sent. An emoji after that still lands.
5. **The emoji keyboard turned off** (Settings, General, Keyboard, Keyboards). Tap the spot: the letters keyboard opens, with no extra words. Typing a letter gives the line from step 4.
6. **A third-party iPhone keyboard such as Gboard.** Make it the default keyboard, tap the spot, and pick an emoji from it. It lands like any other.
7. **Android, the picker.** Tap the seventh spot. Google's picker rises under the message in the app's light or dark. Tap an emoji: it lands. Back closes the menu.
8. **Smooth scrolling of the picker on a real Android phone.** Scroll the picker's whole list fast, up and down, and switch its groups. It should not stutter or tear. The emulator can't tell.
9. **Yours, lit.** Hold the message again: your emoji sits lit in the seventh spot. Tap it: it is taken back. Give an emoji, then tap one of the six: the emoji is replaced.
10. **The notification.** From the second phone, give an emoji to one of Sam's messages with Sam's app closed. Sam gets the sender's name, "reacted", the emoji and then the message, such as "Jordan reacted 🥧: I’ll bring the pie."
11. **Rounds+ starting and ending.** With the hold menu open, turn the group's Rounds+ on, then off, from the test switch. The spot shows, then goes, without closing the app. An emoji given before it ended stays, and can still be taken back.
12. **An event's chat** in a Rounds+ group has the spot. A one-off's chat has the six.
13. **Reduce Motion** on: nothing flies or slides. The emoji is given at once.
14. **Largest text and a small phone.** The row of seven still fits and each spot is easy to hit.

## Checks

On this branch, Dec 27, 2026:

- `python3 scripts/check_all.py`: clean (names, references, Dart, release guards, push words, board shots, tour).
- `flutter analyze --no-pub`: no issues.
- `flutter test --no-pub test/features/chat test/board_shots`: all pass, with no golden but the sixteen new ones changed. The same for `test/features/chat_plan`, `chat_cards`, `whats_new`, `test/core/config` and `test/theme`.
- New tests: 43 in five files (`chat_emoji_test`, `chat_any_emoji_test`, `chat_any_emoji_motion_test`, `chat_emoji_reactions_test`, one more in `chat_reaction_art_test`).
- `deno test` in `supabase/functions/send-push`: 201 passed.
- Not run here: the whole `flutter test` (CI runs it in eight parts), the database tests (no migration), and any build for iPhone.
