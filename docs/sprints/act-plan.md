# Act from a notification · the plan

**Approved by Caleb on Dec 25, 2026** ("approved of all plans", project chat, 2:48 PM Central), with the Decided lists as written. Part of `2.0-plan.md`. Written by the coordinator on Dec 25, 2026, from the Notion "Act from a notification deep dive" (https://app.notion.com/p/441f662d69e3812eb60ccaba2191f517) and Caleb's Dec 25 call that it is in 2.0, free for everyone, as the launch headline.

**Depends on:** nothing in Rounds+. It doesn't wait for the pass.

## Piece `act-0` · The phone test

**Goal:** prove on Caleb's real iPhone, and on an Android phone, that a button on a notification can send an answer while Rounds stays closed. Today every notification only opens the app.

**Builds:** a throwaway branch with one test notification that has one button, which writes one row on staging. Nothing ships from it.

**Done when:** a note says, for each phone, whether the answer went through with the app closed, with the phone locked, and after a restart, and which way of building it worked. If iPhone can't do it without opening the app, the plan comes back to Caleb before `act-1` is built.

## Piece `act-1` · Answer a plan and Who's free

**Needs boards:** each notification with its buttons as the phone draws them (iPhone and Android, locked and unlocked), the confirmation after a tap, and the "that didn't go through" notification.

**Builds**

1. **New plan, and a nudge to answer:** Going, Maybe, Can't.
2. **Who's free:** I'm in, Can't.
3. The answer is saved without the app opening, and the notification is replaced by a short confirmation ("You're going to Game night").
4. **If it fails** (no signal, signed out), a new notification says the answer didn't go through and opens the plan when tapped.
5. **Old buttons are harmless:** an answer to a cancelled or past plan says so and changes nothing.
6. The server sends buttons only to phones on 2.0 or later. Older versions keep plain notifications.

**Done when:** each button works with the app closed and the phone locked, on a real iPhone and a real Android phone; the answer shows for everyone else as if made in the app; a wrong tap can be changed in the app as today; a phone on 1.6 gets the plain notification.

## Piece `act-2` · Reply and heart from a chat notification

**Builds:** on a chat message or a mention, Reply (type in the notification, it posts to that chat) and a heart (reacts to that message). The same failure and old-button rules. A reply to a chat that has cleared says so.

**Done when:** a typed reply and a heart land in the right chat on both phones with the app closed, and show as yours.

## Decided

1. The buttons in 2.0 are the ones above. Still going, Running late, I'll bring it, the birthday notes, and widgets come after 2.0.
2. Money never moves and nothing is marked paid from a button.
3. Free for everyone, in every group.
4. Buttons can't be turned off separately in 2.0; turning a notification kind off works as today.
5. A tap answers at once, with no "are you sure".
6. `act-2` is the part that leaves 2.0 if it runs long.

## Parts

| Part | What it builds | Branch | Starts after |
| --- | --- | --- | --- |
| `act-0` | The phone test and its note | `act-0/phone-test` | this plan approved |
| `act-1` A | The server: buttons on the push, the answer function, version check. Own pull request | `act-1/server` | `act-0` done |
| `act-1` B | iPhone: the native part that answers with the app closed | `act-1/iphone` | `act-0` done, boards approved |
| `act-1` C | Android: the same | `act-1/android` | `act-0` done, boards approved |
| `act-1` Join and Close | One pull request "Act 1 · Answer from a notification", then the close with real phones | `act-1/answer`, `act-1/close` | A to C pushed |
| `act-2` | Reply and heart, one part, one pull request, closed by the same thread | `act-2/chat` | `act-1` in `dev` |

B and C run side by side. The files each part owns are added after `act-0`, because it decides how the iPhone part is built.
