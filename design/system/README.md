Rounds is the app a friend group uses to make plans, remember birthdays and settle who owes who. It should feel like the group chat on a good day: warm, quick, a little playful, never corporate. The interface is modern, simple and iOS-like, and it is built once in Flutter for iPhone and Android.

## Using this system

- Take every colour, text style, space, radius, shadow, size, duration and curve from `tokens.json` by name. Never write a literal value in a screen or a widget. In the app, generate one theme file from `tokens.json` and read everything through it.
- Build from the components here before inventing a new one. Each component's guidelines say what you provide and what it decides for itself.
- There are two themes, `light` and `dark`: the same token names with two sets of values. Never branch on a colour value, and never assume `surface` is white or that text is dark. See Light and dark below.
- Draw each screen once at iPhone size. Where Android should differ, the component guidelines say how; everything else is shared.

## Voice

Write the way a friend texts: short, plain and specific.

- Sentence case everywhere, including buttons and titles. "Create event", not "Create Event".
- Talk to the person as "you" and name the people: "Sam owes you $12", "You owe Jordan $18".
- Buttons start with a verb and say what happens: "Copy link", "Start an event", "Try again".
- Contractions are fine. Exclamation marks, "Oops", jargon and emoji are not.
- Dates and money are short and scannable: "Sat · 5 PM · Jordan's", "$18". Join facts with a middle dot.
- An error says what happened, whether anything was lost, and what to do next.
- Good news reads as good news: an empty Money tab is "All square".
- The product name in a sentence is Rounds. The wordmark is always lowercase: rounds.

## Colour

- The screen is `bg`. Content sits on `surface` cards. Inside a card, group things on a `bg` inset. Never put a card in a card.
- Every neutral shape with a job carries the `outline` edge: a card, a list group, a plain tile, a control's track, a friend's chat bubble. Draw it always; the token is clear in light and a light line in dark. Not on a coloured fill, and not on the small inset behind an icon or a date. A sheet's choices and its tiles take the text field's 2px `fill` edge instead.
- `plum` is the default primary action. `coral` is the accent: use it for the single thing a screen most wants from the person, the Up next date tile, and unread dots. If two things on a screen are coral, one of them is wrong.
- Status has a fixed language. Positive (going, paid) is `mint-tint` with `mint-ink`. Pending (maybe, birthday) is `sunny-tint` with `sunny-ink`. Needs you (reply, you owe) is `coral-tint` with `coral-ink`. Neutral (can't go, past) is `fill` with `text-muted`. The word always carries the meaning; colour backs it up.
- Text on a brand fill uses the matching `on-` token. `on-coral`, `on-sunny` and `on-mint` are dark ink in both themes, not white: white fails contrast on all three.
- Text is `text`, `text-muted` or `text-subtle`, in falling order of importance. `lavender` and the raw brand colours are never text.
- `danger` is for destructive actions and error text only.
- Members get an avatar colour in rotation: `member-plum`, `sunny`, `mint`, `member-coral`, `member-lavender`. Avatar colour never means status, and it is the same whatever theme a group wears.

## Light and dark

- The app follows the phone's appearance setting. There is no switch for it inside Rounds.
- A dark screen is the light screen with the dark values. Nothing is redrawn, and no screen has a dark-only layout.
- In dark, the layers get lighter as they come forward: `bg`, then `surface`, then `fill`, then `raised`. Shadows barely show and `bg` and `surface` sit close in tone, so the `outline` edge is what separates a card from the screen.
- `plum` is a brighter violet in dark so primary buttons, picked tiles and your own chat bubbles still stand out. Text on it is `on-plum`, which is white in both themes. `coral`, `sunny` and `mint` are the same in both.
- The three status tints go deep in dark and their inks go light. The pairs never change: `mint-tint` with `mint-ink`, and so on.
- `border` and `outline` share one colour in dark, lighter than the card. `border` is the line between rows in a list; `outline` is the edge around a card or a tile on a screen. In light `border` is soft and `outline` is clear.
- The thumb of a segmented control and the remove badge on a tile are `raised`: white in light, lighter than `fill` in dark. A stepper's round buttons are `fill`.
- Three things keep their light values in dark: the launch and Welcome screens, the QR code tile (scanners need dark on light), and photos. In Flutter, wrap them in the light theme instead of naming colours.

## Type

- The app is set in the system font (`sans`): SF on iPhone, Roboto on Android. Bricolage Grotesque (`display`) is for the wordmark only; never set a heading or a number in it.
- Use the named styles and nothing between them. A tab root has a `large-title`; a pushed screen has a `title-1`; sections are `title-2`; card headings and big buttons are `headline`; reading text is `body`; supporting text is `callout` and `footnote`.
- Weights are 400, 600 and 700. There is no 500.
- Respect the system text size. Every height in `size` is a minimum, so rows, buttons and fields grow instead of clipping. Check each screen at the largest non-accessibility size.
- Never animate a text size. Fade text out and in.

## Layout

- Side margin is `space-4` (`space-6` on onboarding and sign-in). Cards in a list are `space-2` apart; sections are `space-6` apart.
- No fixed widths or heights. Lay out with flexible rows and columns, minimum sizes and padding, and let text wrap. Check each screen on a small phone (320 wide), a large phone (430 wide) and a tablet.
- On wide screens the content column stops at `content-max` and centres. Sheets and toasts follow the same limit.
- Keep the safe areas: content starts under the status bar inset and the bottom button or tab bar sits above the home indicator inset.
- Every tap target is at least `tap-min` in both directions, even when the visual is smaller.

## System screens

- When the phone already has a screen for a job, open it. Don't rebuild it.
- Choosing a photo, taking a photo and choosing a file always use the operating system's own picker, camera and file browser. Never draw a gallery grid, a camera view, a cropper or a file list.
- The choice between camera and library is the platform's standard action sheet, not a Rounds sheet. A picked photo is centre-cropped to its frame; there is no cropping step.
- An address opens in the person's own maps app. Tapping it shows the platform's standard chooser with the maps apps that are installed (Apple Maps, Google Maps, Waze) and Copy address. Never draw a map or a Rounds sheet for this.
- The same goes for sharing (the system share sheet), choosing a date or a time (the system picker) and permission prompts (the system dialog, after our own explainer screen).
- In Flutter, use plugins that hand off to these native screens, such as `image_picker` for photos and the camera. Put no custom interface on top of them.

## Shape and depth

- Corners are generous: `radius-md` for cards, fields and large buttons; `radius-pill` for chips, avatars and smaller buttons; `radius-xl` for the top of a sheet.
- The interface is flat. In light, grounds separate things; in dark, grounds and the `outline` edge do. Shadows never do. Only two things cast a shadow: the knob or thumb of a control (`shadow-control`) and whatever floats over content (`shadow-float`).
- Hairlines appear in two places only: `border` between rows inside a list group or a sheet's choices, and `outline` around a neutral shape (see Colour).

## Motion

- Three curves: `ease-pop` for things that arrive or confirm, `ease-glide` for things that travel, `ease-settle` for content rising into place. Three speeds: `duration-fast`, `duration-base`, `duration-slow`; slow is for brand moments only.
- Everything tappable presses to 0.95 scale in `duration-press`.
- Lists rise in with a `duration-stagger` delay between items.
- The launch animation plays on a cold start and can't be skipped. Coming back after a minute or more in the background plays the quick load-in, a short version of it. Everything else can be interrupted.
- With Reduce Motion on, replace movement with a crossfade.

## Icons

- 24px grid, outline style, 2px stroke at 18 to 22px and 1.8px at 26px, round caps and joins, drawn in the current text colour.
- The current tab's icon is filled; that is the only filled icon.
- An icon alone is a button only with an accessibility label. Otherwise icons sit next to words.
- No icon library is fixed yet. Whichever is adopted must match this spec; don't mix two sets.
- Emoji are content people type, never interface icons.

## Logo

- The mark is two overlapping circles, plum on the left and coral on the right, with the overlap cut out so the ground shows through. The proportions are fixed: in a 120 box, two circles of radius 34 centred at 46 and 74.
- On `plum`, the left circle becomes `on-plum`; coral stays. That version is for the launch screen, the Welcome screen and the app icon, which keep the light values in both themes. Don't place the mark on the dark theme's `plum`: coral on it is under 2:1.
- On a dark `bg` or `surface` the mark needs no change: the plum circle is the dark theme's violet (3.5:1 on `bg`, 3.1:1 on `surface`), coral is 6.8:1, and the wordmark is `text`.
- Keep clear space of half a circle's radius around the mark and the lockup. Don't recolour, outline, rotate or separate the circles, and don't fill the lens with a third colour.
- Files and their uses are listed with the Logos assets. The loading animation is the mark, breathing; see the Loading component.
