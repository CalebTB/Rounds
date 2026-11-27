# Button

The tappable action, in three sizes and six tones. Give it a label that starts with a verb, in sentence case: "Create event", "Copy link", "Pay".

## Sizes

- **Large**: full width, at least `button-lg` tall, `radius-md`, `headline` text. The main action of a screen, pinned above the bottom safe area with `space-4` side margins. At most two stacked, `space-2` apart.
- **Medium**: hugs its label, at least `button-md` tall, `radius-pill`, `callout-strong` text. Actions inside content.
- **Small**: at least `button-sm` tall, `radius-pill`, `label` text. Actions inside a row. The tap target is still `tap-min`.
- **Icon**: `icon-button` circle on `fill` with an `icon-sm` icon. Always has an accessibility label. A new-items dot is `coral`.

## Tones

- **Primary**: `plum` with `on-plum`. The default main action.
- **Accent**: `coral` with `on-coral`. Once per screen at most, for the thing the screen is for: Get started, Pay.
- **Secondary**: `fill` with `text`. The alternative next to a primary.
- **Ghost**: no ground, `text`. Skip and dismiss.
- **Sunny**: `sunny` with `on-sunny`. Gift and birthday actions only.
- **Danger**: `danger` with `on-danger` for the final confirm of something that can't be undone; `fill` with `danger` text for a removable item in a row.

## States

- Pressed: scale to 0.95 in `duration-press`, release on `ease-pop`.
- Loading: the circles loader replaces the icon, the label says what is happening, and the button ignores taps. Width does not change.
- Disabled: `fill` with `text-subtle`. Say why nearby when it isn't obvious.

Heights are minimums. The label never truncates on a large button: let it wrap to two lines at large text sizes.
