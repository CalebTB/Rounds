# Tour piece 1 · Part E · Staying current

Built Dec 17, 2026 on `tour-1/rules`, cut from `tour-1/groundwork` at `03bacd1`. From `docs/sprints/tour-1-plan.md`, Part E. No pull request of its own: the join (`tour-1/tour`) merges it with G to D and opens the one pull request "Tour 1 · The tour" into `dev`.

The close folds this note into `docs/sprints/tour-1.md`.

## What was built

Builds 17 ("Staying current"). Nothing in `lib/` changes, and nothing changes on screen.

- **The tour check, `scripts/check_tour.py`.** It reads `tourStops` in `lib/features/tour/tour_stops.dart` and fails when:
  - there are more than nine stops, or `TourLimits` in `tour_stop.dart` says anything but 9 stops, 30 for a title and 90 for a line;
  - a title is over 30 characters or a line over 90, counted in `lib/l10n/app_en.arb`;
  - a stop names an anchor that isn't in `enum TourAnchorId`, or one that isn't wrapped exactly once in `lib/`;
  - an anchor is wrapped in `lib/` and no stop names it;
  - a stop's tab isn't one of `appTabs`' paths in `app_tabs.dart`;
  - a stop's title or line isn't a key in the strings file;
  - two stops share an id or an anchor, `since` isn't a version, or an entry can't be read.
  An empty list passes (G's state), and so does a copy with no tour at all (the self test's copy).
- **Its line in `scripts/check_all.py`**, so CI runs it on every pull request.
- **Its cases in `scripts/selftest.py`** ("Tour"): it works on a scratch list, strings and wrappers of its own, over copies of the real `tour_stop.dart`, `tour_anchor.dart` and `app_tabs.dart`. There are 17 cases. Each failing case checks the check's own message, so another problem in the copy can't make it pass.
- **`docs/sprints/PLAN-TEMPLATE.md`** has a "Tour:" line under Motions: the stops a sprint adds, moves or removes, each with its anchor and the part that changes it, or "no change".
- **`/sprint`** (`.claude/skills/sprint/SKILL.md`): step 4 checks the "Tour:" line's stops against the list. A new step 9, "Tour", tells a part to add, move or remove a stop's three pieces together (the entry, its two strings and its `TourAnchor`), to move a wrapper with any control it moves, and to pass `check_tour.py`. Steps 10 to 14 are the old 9 to 13. The close's reviewer pass asks the tour question.
- **`reviewer`** (`.claude/agents/reviewer.md`) asks the tour question on every change. A stop, wrapper or string left behind by a moved control is a must-fix. A new control that would beat a stop is a should-fix, saved for release prep.
- **`docs/RELEASES.md`**: release prep runs the tour's pick again, replaces `docs/tour-pick.md`, and changes the stops together if the pick moved. A stop added doesn't bring the tour back to anyone (the plan's "Not yet").
- **`CLAUDE.md`**: a row for `docs/tour-pick.md` under "Where things live", build rule 13 "The tour stays current", and the tour check under "Checks".

## What was left out, and why

Nothing from Part E. `lib/` is left alone, as the plan says.

## Schema changes

None.

## Decisions made along the way

- **E1** (default, waiting on Caleb): **"wrapped once" counts mentions of `TourAnchorId.x` in `lib/`**, outside `lib/features/tour/`, in files that build a `TourAnchor`, with comments left out. A plain `TourAnchor(id: TourAnchorId.bell, child: ...)` is one wrap. So is one entry in a map such as `{AppRoutes.events: TourAnchorId.tabEvents, ...}` read by one `TourAnchor(id: map[path]!, ...)`. The tab bar builds its items in a loop and is likely to be wrapped that way. The self test proves both ways pass.
- **E2** (default): **the cap is written in the check as well as in `TourLimits`,** and the check fails when the two differ. Raising the cap from nine is Caleb's call (Dec 16), so one file can't raise it on its own.
- **E3** (default): **an anchor wrapped in `lib/` with no stop fails,** so a stop that is removed takes its wrapper with it ("removing one deletes the three", Builds 8). The enum may still hold an id nobody uses. G owns the enum, so the check doesn't flag that.
- **E4** (default): **the check reads the entries in the shape G's note gives D**: `id: '...'`, `tab: AppRoutes.x`, `anchor: TourAnchorId.x`, `title: (s) => s.key`, `line: (s) => s.key`, `since: 'X.Y.Z'`. An entry written another way fails with the shape to use. That way the check never passes a stop it couldn't read.
- **E5** (default): **"No audience gets more than nine" is checked on the whole list.** There is one list for both audiences, and `showsWhen` can only remove stops.
- **E6** (default): a plan written before tour-1 has no "Tour:" line, and `/sprint` reads that as "no change". A part that moves a wrapped control still moves the wrapper with it.

## Names added or changed

No tables or server functions, so `docs/names.json` doesn't change.

## For the other parts

- **D:** write each entry in G's shape (E4) and wrap each control once (E1). A loop with a map counts as one wrap per id. Run `python3 scripts/check_tour.py` on your branch with Part E's script copied in, or leave it to the join.
- **Join:** until D's `docs/tour-pick.md` is in, `check_refs.py` names it missing four times on this branch (in `CLAUDE.md` twice, `reviewer.md` and the sprint skill), and so four self test cases that need a clean reference check fail too. The plan expects this. Both are clean once D is merged. After the merge, `check_tour.py` runs on D's real nine stops: a problem it finds there is D's list or wrapper, or a reading this check gets wrong. Say which in the pull request.
- No shared file is touched: no strings, no `widgets.dart`, nothing in `lib/`.

## Known bugs and rough edges

- The check reads Dart with regular expressions, not a parser. It handles comments, nested calls and strings with quotes. A string holding an unmatched bracket inside a stop's entry could confuse it. None of the plan's words have one.

## Done-when checks

- **16: passed here.** `python3 scripts/selftest.py`, "Tour", proves the check fails on each of these: an anchor not wrapped, one wrapped twice, a wrapper with no stop, an anchor not in the enum, a tab not in `app_tabs.dart`, a string not in the strings file, a title over 30, a line over 90, ten stops, two stops with one id, an entry it can't read, a bad `since`, and the cap raised in `TourLimits` alone. It also shows `check_all.py` rejects a broken tour, and that an empty list, a good list and a repo with no tour pass. The plan template has its "Tour:" line, and `/sprint` reads it (steps 4 and 9 and the close).
- Also run by hand on a scratch copy of this branch's `lib/`, with the plan's nine stops, their words and wrappers (three tabs through a map): `check_tour: 9 stop(s) clean`. With the circles line made 102 characters, it failed on that line alone.

## Phone steps

None. Nothing changes on screen.

## Checks

On this branch:

- `python3 scripts/check_tour.py`: `0 stop(s) clean` (the list is empty until D).
- `python3 scripts/selftest.py`: 154 of 158. The four that fail all need a clean reference check ("reference check passes", "the CI entry point passes on a clean copy", "the end-of-turn hook passes on a clean repo", "and passes again once restored"), and they wait on D's `docs/tour-pick.md` (above). With a stand-in `docs/tour-pick.md`, left uncommitted: 158 of 158.
- `python3 scripts/check_all.py`: clean except those four `docs/tour-pick.md` references. With the stand-in, clean.
- `flutter analyze` and `flutter test` were not run. No Dart file changed from `03bacd1`, where G ran both clean. The join runs them, and CI runs the full suite on its pull request.
