# Design hand-off

Everything a screen needs is in this folder. It is read-only: a design change is made on the design canvas first, then copied here.

| Path | What it is |
| --- | --- |
| `design/tokens.json` | Every colour, text style, space, radius, shadow, size, curve and duration, by name. The theme is generated from this file |
| `design/system/README.md` | The design system's rules: voice, colour, light and dark, type, layout, motion |
| `design/system/components/` | One folder per shared component, with its rules and a preview |
| `design/INDEX.md` | Every screen and motion board, grouped by the sprint that builds it |
| `design/index.json` | The same list for scripts |
| `design/screens/light/` | The Final light screens, one file per screen or state |
| `design/screens/dark/` | The same screens in dark |
| `design/motion/` | The motion boards. Each has "What moves" and "Build notes" beside the phone |

## How to read a board

- A board is an HTML file built only from token names: `var(--space-4)`, `var(--surface)`, `class="headline"`. Map each one to the same name in the Flutter theme. `design/system/rounds-tokens.css` shows what each name resolves to.
- Four pixel values are the artboard, not the app: `390px` and `844px` are the phone frame, `54px` is the status bar inset and `34px` is the home indicator inset. In the app those come from the screen size and the safe areas. Never copy them.
- `1px` to `4px` values are hairlines and icon strokes. Sizes come from tokens.
- An `href` to another board shows where a tap goes.
- Sample names and numbers (The Usuals, Sam, $48) are placeholders.
- A board's `<script>` drives the canvas preview. Read it for behaviour and order, not as code to port.
- On a motion board, the curve and duration chips name tokens. Build with those tokens only. Where an older board quotes another number, use the nearest token.
