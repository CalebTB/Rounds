# ErrorState

What a screen or a section shows when something went wrong and the content could not be loaded. It says what happened, whether anything was lost, and what to do next.

## Full screen

Laid out like the empty state:

1. The two circles pulled apart, no overlap: left `fill`, right `coral-tint`.
2. A `title-2` heading that names what failed. "Couldn't load your events".
3. A `callout` line in `text-muted` with the fix, and a reassurance when it is true. "Nothing has been lost."
4. One medium secondary button, "Try again".

## In a section

When one part of a screen fails, the rest stays. The failed section keeps its card and shows a row: a `danger` icon, a `body-strong` line, a `footnote` line, and a small secondary Retry.

## Which error goes where

| Situation | Show |
| --- | --- |
| A screen's first load fails | Full-screen error state |
| One section fails, or a refresh fails with content already showing | Section row, or a problem toast; keep the old content |
| An action fails (RSVP, pay, send) | Problem toast with Retry; put the control back as it was |
| A field's value is wrong | The text field's error line |
| No connection at all | The offline banner, plus whatever was saved last |

## Rules

- You provide what failed, in the person's words (events, balances, message), never a code.
- Never blame the person and never say "Oops" or "Something went wrong" alone.
- `danger` is for the icon and for destructive actions. Body text stays `text` and `text-muted`.
- Retry does the same request again and shows the loading state while it does.
- If retrying can't help (the event was cancelled, the invite link expired), say so and offer the way back instead.
