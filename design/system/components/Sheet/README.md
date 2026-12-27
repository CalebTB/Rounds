# Sheet

A panel that rises from the bottom over a dimmed screen, for a short task that belongs to what is underneath: more options, picking a date, confirming something. If the task needs more than one screen of content or its own navigation, push a screen instead.

## Anatomy

- **Scrim**: `scrim` over the whole screen. Tapping it closes the sheet.
- **Panel**: `surface`, top corners `radius-xl`, `shadow-float`, full width, padded at the bottom by `space-6` plus the home indicator inset.
- **Grabber**: a 36 by 5 pill in `fill`, centred, `space-2` from the top.
- **Header**: a `headline` title, an optional `footnote` line in `text-muted`, and a close icon button on the right.
- **Content**: a list of choices, a form, or a short message with buttons.
- **Choices**: one group with the text field's edge, 2px `fill` and `radius-md`, with no ground and no shadow. Each row is at least `row-min` tall, with a plain icon in `text-muted`, a `body` label and an optional `footnote` line. A 1px `border` hairline separates rows, from where the words start to `space-4` short of the edge.
- **Destructive action**: the last row, with its label and icon in `danger`.

## Rules

- You provide the title and the content. Every sheet has a title.
- Choices in a sheet are rows in one bordered group, split by a hairline. Don't stack them as separate filled boxes.
- Not for choosing a photo or a file. Those open the system's own action sheet, camera and pickers, never a Rounds sheet.
- It is as tall as its content, up to nine tenths of the screen, then the content scrolls inside it.
- Three ways out, always: the close button, the scrim, a downward drag. On Android the back gesture closes it too.
- It rises on `ease-settle` in `duration-base` while the scrim fades in; it leaves in `duration-fast`.
- A confirm for something that can't be undone names the thing ("Cancel Friendsgiving?"), says what happens to other people ("Everyone invited will be told"), and puts the `danger` button above a ghost "Keep event".
- Focus moves into the sheet when it opens and back to the control that opened it when it closes. One sheet at a time.
- On a wide screen the panel is at most `content-max` wide and centred.
