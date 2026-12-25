# Rounds App Store assets for 1.6.0 - 2026-12-24

What changed since the first set (`rounds-app-store-assets-2026-12-06.md`). That note still holds for Apple's sizes and safe areas, the colours and the discs.

| File, in `app-store-assets/` | Size | What it shows now |
| --- | --- | --- |
| `header-3840x1646.png` | 3840 × 1646 | The app's own cards on sunny, with the logo and a few reactions (Caleb, Dec 24) |
| `search-results-3840x2560.png` | 3840 × 2560 | The header's ground, circles and cards under "Get your plans out of the group chat" (Caleb, Dec 25; it replaced one that led with birthdays) |
| `screenshots-6.9in/` | 1320 × 2868 | Eight captioned screenshots |
| `screenshots-6.3in/` | 1206 × 2622 | The same eight, scaled |

All are RGB PNG with no alpha channel. The captions and their order are in `docs/app-store/store-listing.md`.

- **Header:** the logo sits a little above Apple's suggested safe area. Check it with Preview in App Store Connect before submitting.
- **Screenshots:** each lifts one real card off the phone and enlarges it in place, except the birthday card. Nothing in the interface is redrawn.

To make them again, run `scripts/store_screenshots/take.sh` on a Mac for the raw shots. The scripts that add the captions are kept with the project's files, not in the repo.
