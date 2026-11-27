# Chip

A word or two of status on a tinted pill. Chips report; they are not buttons, except the one case below.

## Status

| Meaning | Ground | Text |
| --- | --- | --- |
| Going, Paid, Done | `mint-tint` | `mint-ink` |
| Maybe, Pending | `sunny-tint` | `sunny-ink` |
| Reply, You owe | `coral-tint` | `coral-ink` |
| Can't go, Past, neutral | `fill` | `text-muted` |

The word always carries the meaning. Colour only backs it up, and your own Going adds a check so it differs from the others by shape too.

## Sizes

- **Standard**: `chip-md` tall, `label` text, `space-3` side padding. On hero cards and detail screens.
- **Compact**: `chip-sm` tall, `caption-strong` text. In list cards and rows.

## Other forms

- **Tag**: a compact chip with `micro` uppercase text that names an event's type above its title.
- **Count**: a `coral` circle with `on-coral` text in `caption-strong`, for the number of new things. Above 9 it reads "9+".

## Rules

- One chip per card. If two things are true, show the one that needs the viewer.
- The Reply chip on an event card may be tapped to open the RSVP choices. Give it a `tap-min` target. No other chip is tappable.
- Chips never wrap or truncate. Keep the words short enough that they don't have to.
