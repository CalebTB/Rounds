# OfflineBanner

A quiet strip under the top bar that says the phone has no connection, and what that means for what is on screen. The app keeps working with what it saved last; the banner makes sure nobody mistakes old for current.

## Anatomy

`sunny-tint` ground, `radius-md`, `space-3` by `space-4` padding, sitting in the content column `space-2` under the top bar and pushing content down. An `icon-sm` offline icon in `sunny-ink`, a `callout-strong` title in `text`, and a `footnote` line in `text-muted`.

- **Offline**: "You're offline" and when the content was saved.
- **Offline with something waiting**: "You're offline" and what will be sent when the connection returns.
- **Back online**: `mint-tint` ground, `mint-ink` check and text, "Back online". It shows for 2 seconds while the screen refreshes, then leaves.

## Rules

- It appears on every tab while offline, not only where the person was when the connection dropped.
- On a tab root, where the large title needs the room, the banner is one line: the title on the left and "Saved at 4:12 PM" at the right end.
- Wait 2 seconds of no connection before showing it, so a tunnel doesn't make it flicker.
- While offline: reading works from saved data; RSVPs and chat messages queue and send later; anything involving money (add expense, settle up, pay) is disabled with a line saying it needs a connection.
- A queued item shows a small "Sending when you're back" note on itself, so the banner is not the only place that says it.
- It slides down on `ease-settle` in `duration-fast` and is announced once to screen readers.
- It is not tappable and has no close button; it leaves when the connection returns.
