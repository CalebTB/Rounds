# TopBar

The bar at the top of every screen: `top-bar` tall, below the status bar inset, on `bg` with no line under it. It has four forms.

- **Home**: the mark and the wordmark (`wordmark-sm`) on the left; notifications, new event and your avatar on the right as icon buttons, `space-2` apart. The `large-title` sits under the bar.
- **Other tab roots** (Events, Crew, Money): the `large-title` on the left, one or two icon buttons on the right.
- **Pushed screen**: a back chevron with the parent's name in `headline` on the left; up to two icon buttons on the right. The screen's own title is `title-1` under the bar, not in it.
- **Form or sheet**: Cancel on the left in `text-muted`, the title centred in `headline`, the confirming action on the right in `callout-strong`. The confirming action is `text-subtle` until the form can be saved.

## Rules

- You provide the title, the parent's name and the actions. Never more than three icon buttons.
- The back label is the parent screen's title. If it would not fit, show the chevron alone.
- The notifications button carries a `coral` dot when there is something new, and its accessibility label says how many.
- On Android the system back gesture does the same thing as the back button; keep the button too.
- The bar does not scroll away. Content scrolls under it; the large title scrolls with the content.
