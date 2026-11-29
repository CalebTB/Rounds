# Sprint 3 · Secret Santa

Dates: Dec 6 to Dec 11, 2026 (started early, on Nov 29). Status: in progress, on `sprint-3/secret-santa`. Marking the sprint done is Caleb's, after the phone steps in "Done-when checks".

## What was built

Filled in as the sprint goes.

## What was left out, and why

The sprint's "Not yet" line: the push that says names are drawn. In December the host tells the group, and each friend sees their match when they open the event.

## Schema changes

Filled in when the migration lands.

## Decisions made along the way

Caleb's answers to the open questions, Nov 29 ("use defaults"):

1. **Switching Secret Santa off before the draw** deletes everyone's answers, pairs and wish lists with it. After the draw it is refused, from Edit's switch and from the host's direct delete alike (the Sprint 2 access audit's note).
2. **The gift limit is optional,** in whole dollars (stored as cents). The draw doesn't need one.
3. **Anyone active in the group can say "I'm in",** the host included, whatever their RSVP. Anyone who hasn't answered by the draw is left out of it.
4. **A host who leaves before the draw** freezes setup and the draw: the event stays readable, and nobody can change it. Transfer ownership is a later sprint.
5. **Someone who leaves the group after the draw** keeps their pairs as drawn. There is no redraw.
6. **Wish list limits:** each link is `https` or `http`, at most 10 links per list, and the note's longest length lives in `app_config`.
7. **Only the host draws,** from host setup.
8. **The host answers below setup** (Caleb, Nov 29). `MvpSantaHost` has no "Are you in?" or wish list, so the host's screen is the board's setup (gift limit, pairs, who's in, Draw names) followed by the same "Are you in?" and "Your wish list" sections friends see (`MvpSantaIn`).
9. **No Nudge on host setup.** `MvpSantaHost` draws one beside each friend who hasn't answered, but nudges need pushes, which aren't in Sprint 3 (rule 1).
10. **`url_launcher` is approved** (Caleb, Nov 29), so a wish list's link tile opens the phone's browser, through `LinkOpener` (`lib/core/links/`).

## Names added or changed

Filled in when the migration lands.

## Known bugs and rough edges

## Done-when checks

## Where the next sprint picks up
