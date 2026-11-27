# Logos

The mark is two overlapping circles with the overlap cut out, so the ground behind shows through the lens. The wordmark is the name in lowercase, set in Bricolage Grotesque at weight 800 and converted to outlines.

- `rounds-mark.svg`: the mark alone, plum and coral, no background. For light grounds: the Home top bar, empty space on `bg` or `surface`.
- `rounds-lockup.svg`: mark and wordmark side by side, no background. The mark is centred on the wordmark's x-height. For light grounds.
- `rounds-lockup-on-plum.svg`: the same on a plum ground, with the left circle and the wordmark in white.
- `rounds-wordmark.svg`: the wordmark alone in plum, no background.
- `rounds-stacked-on-plum.svg`: the mark over the wordmark on plum, as on the launch and Welcome screens.
- `rounds-app-icon.svg`: the app icon master, a full plum square with the mark at five sevenths of its width. The phone applies the rounded mask; don't round it yourself.

The colours are fixed in each file: plum `#2A1745`, coral `#FF6B4A`, white `#FFFFFF`. On plum, only the left circle changes (to white); coral stays.

In the app, draw the mark from its geometry so it can animate: in a 120 box, two circles of radius 34 centred at (46, 60) and (74, 60), and a lens between (60, 29.02) and (60, 90.98) in the colour of the ground. Keep clear space of 17 units (half a radius) on every side. Don't recolour, rotate, outline or pull the circles apart, except in the error state illustration, which does so on purpose.
