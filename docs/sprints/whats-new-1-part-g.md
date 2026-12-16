# What's new piece 1 · Part G · Groundwork

Built Dec 16, 2026 on `whats-new-1/groundwork`, from `docs/sprints/whats-new-1-plan.md`, Part G. No pull request of its own: it joins with Parts A, B and C on `whats-new-1/preview`. Part D (`whats-new-1/release-steps`) doesn't need it, apart from the one line agreed under "For the other parts".

The close folds this note into `docs/sprints/whats-new-1.md`.

## What was built

Nothing changes on screen. No existing test or golden changes.

- **The approved plan,** committed unchanged as `docs/sprints/whats-new-1-plan.md`.
- **The "Design:" commit.** The six boards and their dark twins (`V2WhatsNew`, `V2WhatsNewCard`, `V2WhatsNewAlso`, `V2WhatsNewOne`, `V2WhatsNewLarge`, `V2SettingsWhatsNew`) and Motion 46 (`MotionWhatsNew`), copied from the canvas Rounds · What's new at version `1797402274-4738`, the version the plan names (still live on Dec 16). `design/INDEX.md` and `design/index.json` list them under "What's new piece 1" (piece `whats-new-1`). The `Window` component, from the plan's Appendix A: `design/system/components/Window/README.md` and a `preview.html` drawn from `V2WhatsNewOne`'s window. The three option boards are not copied.
- **`docs/SOURCES.md`** lists the canvas after Chat.
- **The stubs,** each compiling and doing nothing yet (see the table below).
- **The amounts** (`WhatsNewAmounts`, `lib/core/theme/whats_new_amounts.dart`, exported from `theme.dart`): the blur (20), the `bg` veil (0.7), the peeks (0.94 size, 0.7 opacity), the side inset (`space-8` + `space-2`), the dots (6, gap 6, the current one `space-6` wide), the overline sparkle (16), the where pin (14), the Also new icon (`iconSm`), the picture's 16:9, and the coral ring (2) with its halo (6).
- **The shared icon `AppIcons.sparkle`** (`assets/icons/sparkle.svg`), since both the Settings row (A) and the overline (B) draw it.
- **The frame's strings,** so A, B and C never add the same key: `whatsNewTitle`, `whatsNewOverline(version)`, `whatsNewClose`, `whatsNewNext`, `whatsNewDone`, `whatsNewCardOf(n, count)`, `whatsNewAlsoTitle`, `whatsNewAlsoLine`, `settingsWhatsNew`, `settingsWhatsNewDetail(appName, version)`.

## Decisions made along the way

- **G1** (default): **a card's words are read from the strings file when drawn.** `WhatsNewCard.title`, `line`, `where` and `pictureLabel`, and `WhatsNewAlsoLine.words`, are `WhatsNewWords` (`String Function(AppLocalizations)`). That way the release, its version and its card count can be read before the first frame (Part A, in `main.dart`), where there are no strings yet.
- **G2** (default): **the limits.** The counts (at most four cards, at most five Also new lines, at least one of either) and a `major.minor.patch` version are asserted when a `WhatsNewRelease` is made. The words, which need the strings file, are checked by `WhatsNewRelease.overLimits(l10n)`, which lists each one over its limit; Part C's test expects it empty. Title 30 and line 90 come from Decided 15. **An Also new line is at most 50 characters,** which no board or decision sets: the longest on the canvas is 44 ("One-off plans with people outside your group").
- **G3** (default): **a release with no Also new lines has no Also new window,** so a fixes release with one card is the one-card deck (`V2WhatsNewOne`). `windowsOn(platform)` counts the cards that show plus Also new when it has lines; the dots count those.
- **G4** (default): **`currentRelease()` is a function,** returning null until Part C fills it, so a dev build with no cards shows nothing and hides the Settings row.
- **G5** (default): **the opener is read through a provider,** `whatsNewOpenerProvider`, so the gate's and the Settings row's tests can put a fake in place of `WhatsNewOpener`. `WhatsNewOpener.open(context, release, {fromSettings})` is an instance method, filled by B.
- **G6** (default): **the stores' version** is `WhatsNewRelease.shownVersion`: a `.0` at the end is dropped (1.6.0 reads 1.6, 1.6.1 stays). The overline and the Settings row both use it.
- **G7** (default): **`AfterHomeGate` sorts its shows** by `order` when made. A decides how `arrived()` reaches a `BuildContext` and how the gate is provided.

## Names added or changed

No tables or server functions, so `docs/names.json` doesn't change.

## For the other parts

Build on the head of `whats-new-1/groundwork`, the commit that adds this note.

| Name | File | Owner after G |
| --- | --- | --- |
| `AfterHomeShow` (`order`, `isDue()`, `show(context)`) | `lib/core/after_home/after_home_show.dart` | A |
| `AfterHomeGate(shows)`, `.shows` (lowest `order` first), `.arrived()` | `lib/core/after_home/after_home_gate.dart` | A |
| `WhatsNewCard` (`id`, `title`, `line`, `where`, `picture`, `pictureLabel`, `onlyOn`, `visibleOn(platform)`), `WhatsNewAlsoLine` (`icon`, `words`), `WhatsNewRelease` (`version`, `cards`, `also`, `shownVersion`, `cardsOn(platform)`, `windowsOn(platform)`, `overLimits(l10n)`), `WhatsNewPhone`, `WhatsNewLimits`, `WhatsNewWords` | `lib/features/whats_new/whats_new_card.dart` | G (others use it as it is; say so in your note if you need a change) |
| `currentRelease()` and `whatsNewVersion` | `lib/features/whats_new/release_cards.dart` | C |
| `WhatsNewOpener.open(context, release, {fromSettings})` | `lib/features/whats_new/whats_new_opener.dart` | B |
| `whatsNewOnProvider`, `whatsNewOpenerProvider` | `lib/features/whats_new/whats_new_providers.dart` | A |
| `WhatsNewAmounts` | `lib/core/theme/whats_new_amounts.dart` | G (B may add amounts its deck needs; say so in its note) |
| `AppIcons.sparkle` | `lib/core/widgets/icons/app_icons.dart` | G |

Notes for each part:

- **A.** The rule reads the cards' version from `currentRelease()?.version`, and "has cards" is `currentRelease() != null`. The Settings row's line is `settingsWhatsNewDetail(AppConfig name, release.shownVersion)`, and it opens `ref.read(whatsNewOpenerProvider).open(context, release, fromSettings: true)`. The gate's What's new show calls the same opener without `fromSettings`. Say in your note how `tour-1` joins the gate.
- **B.** Build the deck from `release.cardsOn(defaultTargetPlatform)` and `release.also`, with Also new as the last window only when `also` isn't empty. The overline is `whatsNewOverline(release.shownVersion)` in upper case, as Home's Up next is; each window reads `whatsNewCardOf(n, release.windowsOn(platform))`. The picture is `card.picture(context)` inside a `Semantics(image: true, label: card.pictureLabel(l10n))`.
- **C.** Write, at the top of `release_cards.dart`, the line `const whatsNewVersion = '1.6.0';` exactly so, on its own line, then make `currentRelease()` return the 1.6 release built with `version: whatsNewVersion`. Add your card strings (`whatsNewCrewChatTitle`, …) after G's in the strings file. Test that `currentRelease()!.overLimits(strings)` is empty.
- **D.** The release check reads `^const whatsNewVersion = '(\d+\.\d+\.\d+)';$` from `lib/features/whats_new/release_cards.dart`. No such line means the app has no cards, which fails a release.
- **Strings.** Everyone adds to the end of `lib/l10n/app_en.arb`; the join keeps both sides. After `flutter gen-l10n`, check the generated header still has the `flutter_localizations` import and the three delegates.

## Known bugs and rough edges

None. Nothing is drawn yet.

## Done-when checks

- **Done when 14, shape only:** `whatsNewOnProvider` is false until told. A, B and C each test it on their side.
- **The seams:** `test/features/whats_new/whats_new_seams_test.dart` covers the stores' version, one-phone cards and the window count, the word limits and the asserted counts, the gate's order, `currentRelease()` being null, the provider being off, and the frame's strings. `test/core/widgets/app_icon_test.dart` covers the sparkle's file.

## Phone steps

None. Nothing changes on screen.

## Checks

On this branch, with Flutter 3.50.3 (CI's):

- `python3 scripts/check_all.py`: clean.
- `flutter analyze`: no issues.
- `flutter test test/features/whats_new test/core/widgets/app_icon_test.dart`: all passed.
- The full suite runs on GitHub CI.
