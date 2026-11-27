# DateTile

The small calendar square that leads every event: a short label over the day number. It is how you spot a date in a list at a glance, and it is the piece that travels when an event opens.

## Sizes

- **Standard**: `date-tile` wide, `radius-sm`, label in `micro`, day in `date-day`. Event cards and rows.
- **Large**: `date-tile-lg` wide, `radius-md`, label in `micro`, day in `date-day-lg`. The Up next card and the top of an event.

## Tones

- **Standard**: `bg` ground, `text` day, `text-muted` label. An event you have answered.
- **Up next**: `coral` ground with `on-coral`. Only the next event, only once on a screen.
- **Reply**: `coral-tint` ground, `coral-ink` label. An event waiting on your answer.
- **Birthday**: `sunny-tint` ground, `sunny-ink` label.
- **Past**: `fill` ground, `text-muted` day and label.

## Rules

- The label is the weekday (THU) when the event is within the next seven days, and the month (NOV) otherwise. Uppercase, three letters, from the device's locale.
- You provide the date; the tile works out the label. The tone comes from the event's state, not from you.
- The tile is decoration for screen readers: the full date is read from the card's text.
- The tile always sits on `surface`. On `bg`, put it in a card first.
