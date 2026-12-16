# Rounds X.Y.Z

Build N. Released from `main` on <date>. Sprints in it: <sprint-a> to <sprint-b>.

## What's new

<!-- The words people read in the App Store, under "What's New in This
Version". Plain, short, about what they can now do. Up to 4,000 characters.
The release check fails if this section is missing or too long. -->

## Preview cards

<!-- What Rounds shows once after this update, over a blurred Home, and
again from Settings > What's new. Every release has them, a fixes-only
release and a hotfix too (Caleb, Dec 16, 2026): there is no "no preview".

One "### " card per feature, up to four, then "### Also new" with up to
five smaller lines, each with its icon. A title about 30 characters, a
line about 90; "Where" and "Only on" are optional. A fixes-only release
gets at least one card, such as one that says what got fixed or smoother
(a picture of the place that changed, or of Home when the fixes are all
over the app), and shows as the one-card window.

These are the cards' words, for review. The cards themselves go in
lib/features/whats_new/ with whatsNewVersion set to this release
(docs/RELEASES.md, step 1). The release check fails if this section has
no card, or if the app's cards are for another version. -->

### <Card title>

- **Line:** <one line on what people can now do>
- **Where:** <optional: where it lives, such as "In any event's chat">
- **Picture:** <the place it lives, drawn from its board, with the coral ring on the new thing>
- **Only on:** <optional: iPhone or Android>

### Also new

- <icon> <one smaller thing>

## Fixed

<!-- Optional. Fixes people would notice. -->

## Behind the scenes

<!-- Optional. Not for the store: database changes, live steps taken,
anything the next release needs to know. -->

## Before submitting

- [ ] Build N uploaded from this tag and tested on TestFlight
- [ ] "What's new" pasted into App Store Connect
- [ ] The preview opened on the TestFlight build (Settings, What's new), its cards matching "Preview cards" above
- [ ] Supabase's deploy to production green on the merge commit, if this release changes `supabase/`
- [ ] `min_app_version_ios` raised in `app_config`, only if older versions must update
