# TextField

One line of typed input with a label that lives inside the field. Empty, the label sits in the middle in `text-subtle`; on focus or once there is a value, it floats to the top at `label` size and the typed text sits under it in `body-strong`.

## Anatomy

`surface` ground, `radius-md`, at least `field-min` tall, `space-4` side padding, and a 2px inner ring.

| State | Ring | Notes |
| --- | --- | --- |
| Resting | `fill` | |
| Focused | `plum` | The ring changes in `duration-fast`; the label floats on `ease-settle`. |
| Error | `danger` | A `footnote` line in `danger` under the field, with an icon, says what is wrong and how to fix it. |
| Disabled | none, `fill` ground | Value in `text-subtle`. A helper line says why it can't be changed. |

Helper text is one `footnote` line in `text-muted` under the field, `space-1` below it and aligned with the label.

## Rules

- You provide the label, the value, the keyboard type and the error message. The label is a noun ("Event name", "Email"), never a placeholder example.
- Every field has a label. There is no placeholder-only field.
- Validate when the field loses focus or the form is submitted, not on every keystroke. Clear the error as soon as the value is valid.
- Set the right keyboard and autofill hint: email, phone, one-time code, name.
- Fields in a form are `space-3` apart. The keyboard's next key moves to the next field; on the last field it submits.
- The resting ring is quiet on purpose and is not the field's only cue: the label inside it is. Keep the label.
- The field grows taller at large text sizes. Never clip the label or the value.
