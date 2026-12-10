# Rounds App Store assets - hand-off - 2026-12-06

First set of App Store marketing images for iOS version 1.0.0: a product page header, a search results asset, and a captioned screenshot set built from the seven raw app screenshots.

Files are in the repo at `docs/app-store/screenshots/app-store-assets/`. The raw screenshots beside that folder were not changed. Nothing was uploaded to App Store Connect.

## Files

| File | Size | Goes in |
| --- | --- | --- |
| `header-3840x1646.png` | 3840 × 1646 | Header and Search Results › Header |
| `search-results-3840x2560.png` | 3840 × 2560 | Header and Search Results › Search Results |
| `screenshots-6.9in/01-home.png` to `07-birthdays.png` | 1320 × 2868 | App Previews and Screenshots › iPhone 6.9" |

All are RGB PNG with no alpha channel.

## Apple's limits they were built to

From Apple's creative assets specifications (October 2026):

| Placement | Canvas | Art safe area |
| --- | --- | --- |
| Header, 21:9 | 3840 × 1646 | 1646 × 661 at x 1097, y 493 |
| Search results, 3:2 | 1920 × 1280 up to 3840 × 2560 | 2168 × 1030 at x 836, y 765 (on the largest canvas) |
| Universal, 16:9 (not made) | 5244 × 2950, PNG only | 1402 × 962 at x 1921, y 660 |

- Header: the lockup and "For your whole crew" sit inside the safe area with about 140 px to spare on every side. The ring of discs is background art.
- Search results: the headline and sub-line sit inside the safe area. The front phone runs 40 px past its right edge.
- Apple's guidance followed: one idea per asset, a short phrase, no prices, web addresses, awards or other platforms' logos.

## Design

- Colours are the Rounds Foundation light values: plum ground, coral, sunny, mint, lavender, white. Screenshots alternate plum and lavender grounds.
- The lens motif from the mark runs through all three: wherever two discs overlap, the ground shows through.
- Header: the official on-plum lockup inside a ring of plain overlapping discs.
- Screenshots: each has a two-line caption, the raw screenshot in a plain phone frame, and one real piece of that screen lifted off the phone and enlarged in place. Nothing in the interface is redrawn or invented.
- Discs sit on the edges between neighbouring screenshots, so the set reads as one strip in order 01 to 07.

## Captions

| # | Screen | Caption | Lifted element |
| --- | --- | --- | --- |
| 01 | Home | Plans, birthdays and who owes who | Up next card |
| 02 | Event | See who's coming and what to bring | Who's coming, Bring list |
| 03 | Chat | A chat for every plan | "Chat clears 7 days after the event", first message |
| 04 | Date poll | Find a day everyone can do | Poll card |
| 05 | Money | Split the cost, skip the awkward | You owe Jordan row |
| 06 | Secret Santa | Secret Santa, wish list and all | You got Riley card |
| 07 | Events list | Never miss a birthday | Alex's birthday row |

Search results headline: "Plans, birthdays, who owes who / for your whole crew". Header line: "For your whole crew".

## Decided

- Header: the version without initials (Caleb, Dec 6). A version with an initial on each disc, like avatars, was drawn and dropped.

## Open decisions

1. Captions and the header and search lines are set in Bricolage Grotesque, as on the website. The design system keeps it for the wordmark inside the app.
2. Caption wording, above all 05 and 07.
3. Screenshot order, and whether 07 stays in the set.

## Not made

- An app preview video. It needs a screen recording of the app; the stills can't stand in for it.
- iPad screenshots. Needed only if the build supports iPad.
- The 5244 × 2950 universal asset. Separate header and search images were made instead, so search can show the interface.
- Localised versions. All text is English (U.S.).

## Found along the way

The raw screenshots are RGBA PNGs. Every pixel is opaque, but the alpha channel is there; the new files are flattened to RGB.

## Where the next session picks up

1. Caleb's pick on the three open decisions above.
2. Upload, then check each placement with the Preview button in App Store Connect on iPhone and iPad, light and dark.
3. Re-run the set when the raw screenshots change. The sizes, caption list and lifted elements above are enough to rebuild it.
