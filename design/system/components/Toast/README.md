# Toast

A short message that floats above the tab bar to confirm what just happened, then leaves by itself. It never blocks the screen and never asks a question.

## Anatomy

`plum` ground with `on-plum` text in `callout`, `radius-md`, at least `toast-min` tall, `shadow-float`. It sits `space-4` from the sides and `space-2` above the tab bar or the bottom safe area, and is at most `content-max` wide.

- **Confirm**: a `mint` circle with an `on-mint` check, then the message. "Invite link copied".
- **Undo**: the message and one action in `on-plum`, `callout-strong`. The label is not coral: coral on the dark theme's plum is under 2:1. A 3px `coral` bar along the bottom drains over the time left to undo.
- **Problem**: an `on-plum-muted` icon, what went wrong and what state things are in now, and a Retry action.

## Rules

- You provide the message and, at most, one action. One short sentence, no full stop when it is a fragment.
- A confirm stays 3 seconds; anything with an action stays 5 seconds and pauses while touched. A problem that needs the person stays until dismissed or retried.
- One toast at a time. A new one replaces the old.
- It rises on `ease-pop` in 300ms and fades out in `duration-fast`. Swiping it down dismisses it.
- Anything hidden or removed by a swipe gets an Undo toast instead of an "Are you sure?".
- Screen readers hear a confirm politely and a problem at once.
- Don't use a toast for something the person must read: if it matters after 5 seconds, put it on the screen.
