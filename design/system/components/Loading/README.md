# Loading

What a screen shows while it waits. There are two tools, and which one you use depends on whether you know the shape of what is coming.

## Circles loader

The mark, breathing: the two circles ease 8 units apart and back while the lens narrows, one breath every `duration-loader`. It is the only spinner in the app.

- 64px on `plum` when a cold start takes longer than the launch animation.
- 40px for pull to refresh, pinned under the top bar.
- 22px inside a button that is working, in place of its icon. The label changes to say what is happening ("Paying Jordan").

The lens is always the colour of the ground behind the mark.

## Skeleton

When a list or card is on its way, draw its shape: `fill` blocks with `radius-xs` where the text will be and circles where avatars will be, pulsing between full and 45% opacity. Match the real layout's row height so nothing jumps when content lands.

## Rules

- Under 300ms, show nothing. A flash of loader is worse than a short wait.
- First load of a screen: skeleton. Refresh of a screen that already has content: keep the content, show the pull-to-refresh loader.
- An action the person just took: the loader goes in the button they pressed, not over the screen.
- Never block the whole screen with a loader after launch.
- When content lands, rows rise in on `ease-settle` with a `duration-stagger` delay between them.
- After 10 seconds of loading, switch to the error state with a way to retry.
- With Reduce Motion on, the loader and skeleton hold still and fade instead.
- Screen readers hear "Loading" once, not on every pulse.
