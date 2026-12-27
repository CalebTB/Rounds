# SegmentedControl

Two to four options side by side where exactly one is picked. It comes in two looks because it does two different jobs.

## View switch

Changes what the list below shows: You owe / Owed to you, Upcoming / Past. A `fill` track with `radius-sm`; the picked segment is a `raised` thumb with `radius-xs` and `shadow-control`. `raised` is white in light and lighter than the track in dark, so the thumb always reads as lifted. Labels are `callout-strong`, `text` when picked and `text-muted` otherwise. The thumb slides on `ease-pop`; the list under it crossfades.

## Choice

Records an answer: the RSVP. On the screen the track is `surface` with `radius-md`; inside a card the track is `bg` with `radius-sm`. Either way the track carries the `outline` edge. The picked segment is `plum` with `on-plum`. Until the viewer has answered, nothing is picked.

## Tile grid

When each option needs a second line, or the list may grow past four, lay the options out as tiles, two per row, instead of one strip. On a sheet each tile is `surface` with the text field's edge, 2px `fill`, and `radius-md`, with a `body-strong` title and a `footnote` line in `text-muted`. The picked tile is `plum`, its edge too, with `on-plum` text, `on-plum-muted` for its second line and a check at the end of its title's row. New options are added in pairs so the grid stays even. Repeats on the create form is the first use.

## Rules

- You provide the options and the current pick. Two to four options, one or two words each, equal widths.
- Segments are at least 34px tall inside the track and the whole control is at least `tap-min` tall with its padding.
- The picked state is never colour alone: a view switch raises the thumb; a choice inverts the segment.
- Picking an RSVP saves at once and confirms with a light haptic. There is no separate Save.
- If labels stop fitting at a large text size, stack the options as rows of a list instead of shrinking the text.
