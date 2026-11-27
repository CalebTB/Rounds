# Switch

An on/off setting that takes effect the moment it is flipped. It always sits at the right end of a list row, with the row's title as its label.

- Track: `switch-width` by `switch-height`, `radius-pill`. Off is `fill`; on is `plum`.
- Knob: an `on-plum` circle 4px smaller than the track, with `shadow-control`. It is white in both themes. It slides on `ease-pop` in 300ms while the track colour fades in 250ms.
- Off and on differ by the knob's position as well as colour.
- Disabled: half opacity, and the row's second line says what would enable it.

## Rules

- You provide the label (the row title) and the value. The label names the thing, not the action: "Birthday reminders", not "Turn on birthday reminders".
- Use a switch only when the change saves itself. If there is a Save button, or the choice needs confirming, use a different control.
- The whole row is not the target; the switch is, padded to `tap-min`.
- For screen readers it is a switch with the row title as its name and on/off as its value.
- A light haptic on flip.
