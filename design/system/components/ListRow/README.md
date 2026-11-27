# ListRow

One line of a grouped list: a person, a setting, a destination or a balance. Rows live together in a group on `surface` with `radius-md` and the `outline` edge; the group sits on `bg` with `space-4` side margins.

## Anatomy

Leading (optional) · text · trailing (optional), `space-3` apart, with `space-4` padding left and right.

- **Leading**: an `avatar-sm` avatar for people, or an icon on a `bg` tile with `radius-xs` for destinations.
- **Text**: a title in `body-strong` when the row is a thing (a person, an event, a balance), in `body` when it is a setting or a destination. An optional second line in `footnote` and `text-muted`.
- **Trailing**: one of a value in `text-muted`, a chevron in `text-subtle`, a switch, a small button, or an amount. Money owed to you is `mint-ink`; money you owe is `text`.

## Rules

- Minimum height `row-min`. Rows grow when text wraps or the text size goes up; never clip or fix the height.
- A 1px `border` hairline separates rows. It starts where the text starts and runs to the right edge. No line above the first row or under the last.
- A label above a group is `overline`, uppercase, `text-muted`.
- If the whole row goes somewhere, the whole row is the tap target and it shows a chevron. A row with a switch or a button is not itself tappable.
- A destructive row has `danger` text, no icon and no chevron, and sits last in its group or alone.
- Long titles truncate with an ellipsis on one line; the second line may wrap to two.
