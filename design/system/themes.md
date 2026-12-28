# Themes

Four colour themes a group can wear, each in light and dark. Caleb approved them on December 24, 2026, and on December 27 the softer light side of Ocean, Forest and Sunset: a paler page with plain white cards, like the app's own look. They come with Rounds+ and are built into the app, which first ships them in 2.0. The app's own look stays as it is, in `tokens.json`.

A theme only changes colours. It keeps every token name, layout, text style, space, corner and motion, so no screen is drawn again.

The exact values are in `themes/themes.json` for tools and in `themes/ocean.css`, `themes/forest.css`, `themes/sunset.css` and `themes/mono.css` for boards. On a board, link `tokens.css`, then the theme's file, and put `data-theme="ocean-light"` or `data-theme="ocean-dark"` on the root element.

## What never changes

- Going and paid (`mint`), maybe and birthdays (`sunny`), needs a reply (`coral-tint` with `coral-ink`), and `danger` for delete and errors.
- Each person's avatar colour. A person looks the same in every group, whatever theme the group wears.
- The heart reaction stays the original coral.
- The launch and Welcome screens keep the original look.

## What the build needs first

- Three avatar colours (plum, coral and lavender) and the heart borrowed the brand colours, so they would have changed with the theme. Since December 25, 2026 they have tokens of their own in `tokens.json`: `member-plum`, `member-coral` and `member-lavender`, with `on-member-coral` and `on-member-lavender` for the letter on top. The heart's fill is `member-coral`. The app's avatars and heart must read these before a theme is switched on.
- `accent-on-primary` is a token of its own, in `tokens.json` since December 25, 2026: in the app's own look `coral` in light and, since December 28, 2026, a lighter coral (#ffb5a4) in dark, and each theme's own value below. The plain accent is too close to `plum` in some themes to read on the birthday card, so the card's name and its coral confetti read this one.

## Ocean

Deep blue on a sky blue page, with a sandy accent.

| token | light | dark | used for |
| --- | --- | --- | --- |
| `plum` | #0b4a75 | #2372ad | Main buttons, picked controls, your own chat bubbles |
| `coral` | #d0812b | #e8b878 | The accent: Pay, the Up next tile, unread dots |
| `accent-on-primary` | #e8b878 | #f3cf9c | The accent when it sits on `plum`: the name on the birthday card. New |
| `lavender` | #7fbbdd | #2b6085 | The group tile, the outline of an open tile |
| `bg` | #e3eff7 | #06141e | The page |
| `surface` | #ffffff | #0f2534 | Cards, sheets, top bar and tab bar |
| `fill` | #cfe3ef | #1d3b4f | Chips, quiet buttons, switch off-track |
| `raised` | #ffffff | #2c546d | Thumb of a segmented control, stepper buttons |
| `border` | #e3eff7 | #2b5068 | Line between rows |
| `outline` | clear | #2b5068 | Edge of a card in dark, clear in light |
| `text` | #08263b | #eaf4fa | Main text |
| `text-muted` | #274a61 | #b4cfdf | Secondary text |
| `text-subtle` | #365a70 | #90b0c4 | Placeholders, inactive tabs |
| `on-plum` | #ffffff | #ffffff | Text on `plum` |
| `on-plum-muted` | #c6e0ef | #f4fafe | Secondary text on `plum` |
| `on-coral` | #08263b | #06141e | Text on `coral` |

Text on `coral`, `sunny` and `mint` is `text` in light and `bg` in dark.

## Forest

Dark green on a sage page, with a clay accent.

| token | light | dark | used for |
| --- | --- | --- | --- |
| `plum` | #1f4a31 | #4b7b4f | Main buttons, picked controls, your own chat bubbles |
| `coral` | #d0764b | #e39c62 | The accent: Pay, the Up next tile, unread dots |
| `accent-on-primary` | #e39c62 | #f6c79b | The accent when it sits on `plum`: the name on the birthday card. New |
| `lavender` | #a3bc7c | #4c6340 | The group tile, the outline of an open tile |
| `bg` | #e9eede | #0e1711 | The page |
| `surface` | #ffffff | #1a271d | Cards, sheets, top bar and tab bar |
| `fill` | #d8e1c6 | #2c3d2f | Chips, quiet buttons, switch off-track |
| `raised` | #ffffff | #435a47 | Thumb of a segmented control, stepper buttons |
| `border` | #e9eede | #3d5241 | Line between rows |
| `outline` | clear | #3d5241 | Edge of a card in dark, clear in light |
| `text` | #16291d | #f5f0e3 | Main text |
| `text-muted` | #364a38 | #cfd8c6 | Secondary text |
| `text-subtle` | #445740 | #a9b6a0 | Placeholders, inactive tabs |
| `on-plum` | #ffffff | #ffffff | Text on `plum` |
| `on-plum-muted` | #d8e0c2 | #f3f6e9 | Secondary text on `plum` |
| `on-coral` | #16291d | #0e1711 | Text on `coral` |

Text on `coral`, `sunny` and `mint` is `text` in light and `bg` in dark.

## Sunset

Burnt orange on a peach page, with a pink accent.

| token | light | dark | used for |
| --- | --- | --- | --- |
| `plum` | #a04a00 | #bd5509 | Main buttons, picked controls, your own chat bubbles |
| `coral` | #eb5f86 | #f793ae | The accent: Pay, the Up next tile, unread dots |
| `accent-on-primary` | #ffc2d1 | #ffc9d6 | The accent when it sits on `plum`: the name on the birthday card. New |
| `lavender` | #f7a5b6 | #7d4128 | The group tile, the outline of an open tile |
| `bg` | #ffebdc | #1c0e08 | The page |
| `surface` | #ffffff | #2d1810 | Cards, sheets, top bar and tab bar |
| `fill` | #ffd9be | #48291c | Chips, quiet buttons, switch off-track |
| `raised` | #ffffff | #714634 | Thumb of a segmented control, stepper buttons |
| `border` | #ffebdc | #5e3828 | Line between rows |
| `outline` | clear | #5e3828 | Edge of a card in dark, clear in light |
| `text` | #3a1709 | #fdf1ea | Main text |
| `text-muted` | #633621 | #debfb0 | Secondary text |
| `text-subtle` | #71412b | #c6a493 | Placeholders, inactive tabs |
| `on-plum` | #ffffff | #ffffff | Text on `plum` |
| `on-plum-muted` | #ffe6d8 | #fffbf9 | Secondary text on `plum` |
| `on-coral` | #3a1709 | #1c0e08 | Text on `coral` |

Text on `coral`, `sunny` and `mint` is `text` in light and `bg` in dark.

## Mono

Black on a white page with gray cards. In dark, white and mid gray on black.

| token | light | dark | used for |
| --- | --- | --- | --- |
| `plum` | #111113 | #6c6c73 | Main buttons, picked controls, your own chat bubbles |
| `coral` | #3c3c41 | #d4d4da | The accent: Pay, the Up next tile, unread dots |
| `accent-on-primary` | #d4d4da | #e6e6ea | The accent when it sits on `plum`: the name on the birthday card. New |
| `lavender` | #bdbdc4 | #4c4c52 | The group tile, the outline of an open tile |
| `bg` | #ffffff | #0b0b0c | The page |
| `surface` | #ebebee | #1b1b1d | Cards, sheets, top bar and tab bar |
| `fill` | #d9d9de | #2f2f33 | Chips, quiet buttons, switch off-track |
| `raised` | #ffffff | #4b4b51 | Thumb of a segmented control, stepper buttons |
| `border` | #d9d9de | #434348 | Line between rows |
| `outline` | clear | #434348 | Edge of a card in dark, clear in light |
| `text` | #111113 | #f4f4f6 | Main text |
| `text-muted` | #3e3e44 | #c6c6cd | Secondary text |
| `text-subtle` | #505057 | #a3a3ab | Placeholders, inactive tabs |
| `on-plum` | #ffffff | #ffffff | Text on `plum` |
| `on-plum-muted` | #d2d2d7 | #f6f6f8 | Secondary text on `plum` |
| `on-coral` | #ffffff | #0b0b0c | Text on `coral` |

Text on `coral`, `sunny` and `mint` is `text` in light and `bg` in dark, except on `coral` in light, where it is white.

## Readability

Checked for every theme in light and dark: text is at least 4.5:1 on each ground it sits on, `plum` is at least 3:1 on `surface` and `bg`, and the name on the birthday card is at least 3:1. The accent as a button is at least 2.8:1 on `surface`, the same as coral in the original look, so it always carries a word.
