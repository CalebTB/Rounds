# TabBar

The four places in the app, always in this order: Home, Events, Crew, Money. It sits on `surface` with a 1px `fill` line on top, `tab-bar` tall, plus the home indicator inset underneath in the same colour.

- The current tab is `text` with a filled icon; the others are `text-subtle` with outline icons. Labels are `micro`. Colour is never the only cue: the fill of the icon changes too.
- A `coral` dot on a tab means something there needs you (money you owe, an invite waiting on your answer). The tab's accessibility label says it in words.
- Each tab is a quarter of the width, so the tap target is always wider than `tap-min`.
- Tapping the current tab scrolls its list to the top.
- The bar is hidden on pushed screens that have their own bottom button (event detail keeps it; create event, settle up and onboarding hide it).
- Switching tabs is a `duration-fast` crossfade. Nothing slides.
