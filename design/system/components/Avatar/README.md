# Avatar

A person, as a circle with their first initial or their photo. The colour is theirs for good, so friends become recognisable by colour as well as letter.

## Sizes

`avatar-xs` (dense lines), `avatar-sm` (rows, stacks), `avatar-md` (member rows, chat), `avatar-lg` (top of a profile). The initial is `caption-strong`, `label`, `body-strong` and `title-1` in that order.

## Colours

Each member is given one of five grounds when they join, in rotation, and keeps it: `plum` with `on-plum`, `sunny` with `on-sunny`, `mint` with `on-mint`, `coral` with `on-coral`, `lavender` with `text`. A photo, when there is one, replaces the ground and the initial.

## Stack

Up to four avatars overlap by `space-2`, each with a 2px ring in the colour of the ground behind them (normally `surface`). Any more become one `fill` circle with "+4" in `caption-strong`.

## Rules

- You provide the person; the avatar provides initial, colour and photo.
- A photo is chosen with the system's own picker or camera and centre-cropped into the circle. There is no in-app picker or cropper.
- A lone avatar that opens a profile needs a `tap-min` target and the person's name as its accessibility label. In a stack, the stack is one target that opens the guest list.
- Never use an avatar colour to mean a status. Going, maybe and paid are chips.
