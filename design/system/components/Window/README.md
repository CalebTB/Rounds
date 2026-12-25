# Window

A panel that floats in the middle of the screen over the blurred app, for something to read that belongs to no one screen, such as What's new. It is not for a task: a task that belongs to what's underneath is a Sheet, and one with its own steps is a pushed screen.

## Anatomy

- **Behind:** the app, blurred, under a veil of `bg` at 70%, the same in light and dark, so a heading on it reads in both. No scrim.
- **Panel:** `surface`, `radius-xl`, `shadow-float` with the 1px `outline` edge, padded `space-4`. Inset `space-8` plus `space-2` from each side, so a neighbour can peek in.
- **Heading:** on the blur above the window, not inside it: an optional `overline`, a `title-1`, and a close icon button on the right.
- **Under it:** optional dots, then one `button-lg` primary button, and optionally a plain second button under it, such as Not now, which closes the window as the close button does.

## Rules

- Every window has a heading and a way out: the close button, a tap on the blur, a swipe down. On Android the back gesture closes it too.
- Windows in a row are a deck: the ones before and after peek in at 94% size and 70% opacity, every window takes the tallest one's height, and a sideways swipe moves along. One window alone shows no peeks and no dots.
- When the content won't fit beside the peeks, as at the largest text size, the peeks step out, the window takes the full width and the space between the heading and the button, and its content scrolls inside it.
- Opened by a tap, it rises on `ease-settle` in `duration-base` as the blur comes in. Shown at a cold start, it is already there as the launch lifts, nothing rising (What's new and the tour's offer, Caleb, Dec 16). It leaves in `duration-fast`. Moving along the deck is `ease-glide` in `duration-base`. Reduce Motion fades it in and out in `duration-fast` and crossfades its content in place.
- Focus moves to the heading when it opens and back to the control that opened it when it closes. A screen reader hears it as a dialog, and a window in a deck as "Card 2 of 5".
- One window or deck at a time, never over a sheet or a system prompt.
