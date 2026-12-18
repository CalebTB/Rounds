# Tip

A bubble that points at one real control, with the rest of the screen dimmed, to say what the control is for. Used by the tour. It explains; it never asks you to use the control. A task is a Sheet, a read about no one screen is a Window, and a passing message is a Toast.

## Anatomy

- **Dim:** the whole screen, the tab bar included, under `scrim`, with no blur, so the real screen still reads.
- **Clear spot:** the control, untouched, with `space-1` of room round it, its corners following the control's (a round control gets a circle), and the coral ring What's new's pictures use.
- **Bubble:** `raised` (white in light, the lifted plum in dark), as wide as the screen less `space-4` each side, on the side of the control with more room. A pointer on the edge facing the control aims at its middle and stays clear of the bubble's corners.
- **Inside:** a title (the app's own name for the thing), one line of what you can do there, the dots, then Skip (plain) and Next (primary). The last tip has Done and no Skip.

## Rules

- One control per tip, one tip at a time, never over a sheet, a pushed screen or a system prompt.
- Taps on the dim and the clear spot do nothing. Skip, Done and Android's back gesture end the run of tips.
- A title fits in about 30 characters and a line in about 90.
- At the largest text size the bubble takes all the room on its side, Skip and Next stack full width at its foot, and its words scroll inside it.
- Between tips on one screen the spot glides to the next control (`ease-glide`, `duration-base`) while the bubble fades out and rises back in beside it; to another tab they fade, the tab crossfades, and the spot pops in. They leave together in `duration-fast`. Reduce Motion crossfades each tip in place.
- A screen reader hears "Tip 2 of 9", the title and the line, and focus moves to each bubble as it lands.
