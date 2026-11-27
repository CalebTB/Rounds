# Card

A `surface` block on the `bg` screen that holds one thing: an event, or one section of a detail screen. Cards are flat and never have a shadow. In light the change of ground is the edge. In dark the grounds sit close in tone, so every card carries a 1px `outline` edge; the token is clear in light, so draw it always and let the theme decide.

## Kinds

- **Event card**: a date tile, the event name in `body-strong`, a meta line in `footnote` (time · place · headcount, separated by a middle dot), and a status chip on the right. `radius-md`, `space-3` padding. In a list, cards are `space-2` apart.
- **Event card that needs a reply**: the same, with a `coral-tint` date tile and a Reply chip, and the three RSVP choices in a row under it so you can answer without opening the event. Once answered, the choices leave and the chip shows the answer.
- **Up next card**: the one hero on Home. `radius-lg`, `space-4` padding, the large date tile in `coral`, an `overline` eyebrow, the name in `title-2`, then who is going and your status.
- **Section card**: on a detail screen. A `headline` heading with an optional quiet link on the right, then content. `space-4` padding.

## Rules

- You provide the event, the viewer's RSVP and the headcount. The card picks the tile tone and the chip.
- The whole event card opens the event. The RSVP choices and any button inside are their own targets.
- One hero card per screen. Everything else is a standard card.
- Names truncate with an ellipsis on one line. The meta line truncates from the end.
- Do not nest a card in a card. Inside a card, use the `bg` inset (as the date tile and the RSVP row do) to group things.
- Opening an event: only the date tile travels to the new screen; the card's text fades. Text is never scaled.
