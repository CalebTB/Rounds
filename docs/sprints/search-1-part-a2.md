# Search piece 1 · Part A2 · Search asks for Rounds+

Built Dec 27, 2026 on `search-1/plus-only`, cut from `dev` at `b3bacaa`. Its own pull request into `dev`: "Search 1 · Part A2: search asks for Rounds+". From the raised limits and search plan with amendment 1 (approved by Caleb, Dec 27, 2026), piece `search-1`, Part A2.

The plan this was built from is the amended one in the project files. The copy at `docs/sprints/limits-search-plan.md` is still the one from before the amendment until Part G commits the new one, and this part leaves it alone.

The close folds this note into the piece's own note.

## What was built

Builds 5: the server asks too. No screen, and nothing under `lib/`.

`search_group` answered every group. Now it asks `group_has_plus`, the one question every paid rule asks, and refuses a group without Rounds+ with RD105 `plus_only`.

| Who calls | Before | Now |
| --- | --- | --- |
| Signed out, or no signed-in person | 42501, RD001 | The same |
| Not in the group, or no such group | RD006 | The same, whatever the group has |
| In the group, with Rounds+ (its days of grace included) | The answer | The same |
| In the group, without Rounds+ | The answer | RD105 `plus_only` |

Without Rounds+ means: never had a pass, the pass ended, its days of grace ran out or its buyer left or deleted their account during them, it was refunded, or it is a test pass where the test switch is off. Another group's pass never counts.

Every file this part touched:

| File | Why |
| --- | --- |
| `supabase/migrations/20261227180000_search_asks_for_plus.sql` | New |
| `supabase/tests/search_test.sql` | Both groups get a pass for Part A's 70 checks, all kept; 41 new ones |
| `supabase/tests/plus_limits_test.sql` | 13 new search checks, and 2 changed (A2-3) |
| `docs/sprints/search-1-part-a2.md` | This note |

## What was left out, and why

- **Everything on the phone:** hiding the glass and closing search when Rounds+ ends are Parts B and C.
- **`group_has_plus` itself.** It answers anyone signed in, for any group (see Known bugs and rough edges). It is `plus-1`'s, and the app already calls it.

## Schema changes

- `20261227180000_search_asks_for_plus.sql`: changes `search_group`, and only by the new check and its comments. No table, policy, setting, grant or name changes. No new error code: RD105 is the one the emoji reactions use.

## Decisions made along the way

All defaults, waiting on Caleb, but for the first, which is the plan's.

- **A2-1: the check comes after the membership check** (the plan, Decided 17). Someone outside the group hears RD006 whether or not it has Rounds+.
- **A2-2: it refuses before it reads the query.** An empty query in a group without Rounds+ is refused too, where a group with it gets three empty lists.
- **A2-3: two of limits-1 Part A's checks now expect the refusal.** In a group whose Rounds+ ended they said "search leaves a locked message out" and "finds one of the last year". Search is refused whole there now, so both expect RD105. The check that search finds the old message again after a renewal is kept as it was.
- **A2-4: the cut that leaves locked crew messages out stays in `search_group`.** A group is only locked without Rounds+, which is now refused first, so the cut never runs today. The plan says to change only the check, and it keeps a locked message out of search if the check is ever moved.
- **A2-5: the migration is dated `20261227180000`,** after pull request 174's `20261226060000` and everything in `dev`.

## Names added or changed

None.

## For the other parts

- **Parts B and C:** `search_group(group_id, query)` answers as `docs/sprints/search-1-part-a.md` says for a group with Rounds+. For any other it raises RD105 `plus_only`, also for an empty query. The plan's Decided 17: show no message, read the group's limits again, and close search the way Cancel does.
- **Trying it on staging or the local stack:** `select public.set_test_plus('<group id>', 'active')` first, or every search is refused. `'lapsed'` and `'off'` bring the refusal back, `'grace'` keeps search.
- **A test that searches** needs its group to have a pass. `search_test.sql`'s `pg_temp.pass` shows one way.
- **The close:** nothing here needs a phone.

## Known bugs and rough edges

- **`group_has_plus` tells anyone signed in whether a group has Rounds+,** if they have the group's id (the access audit's one finding, not from this change). It has been so since `plus-1` Part A, on purpose: its comment says it answers for any group so that a policy or a function can ask it, and the app icon picker calls it. It gives a yes or no and nothing else. Whether to narrow it to a caller's own groups is Caleb's.
- **The real stack hasn't run this yet.** The tests ran on a scratch Postgres 16, with no PostgREST in front. CI runs them on the real stack with the pull request.

## Done-when checks

| Line | Result | How |
| --- | --- | --- |
| `search-1` 2: never a result from a circle or event they aren't in | Passed | Part A's checks all still pass with the groups on Rounds+; the access audit found the query unchanged |
| `search-1` 3, on the server: the server refuses the call for a free group, and once Rounds+ ends, its days of grace excepted | Passed | `search_test.sql` 71 to 111; `plus_limits_test.sql`'s search checks |
| `search-1` 3, on the phone: no glass | Not run | Parts B and C |

## Phone steps

None. Nothing here shows on a phone until Parts B and C.

## Checks

- Database tests on a scratch Postgres 16: 112 of 112 files pass. `search_test.sql` 111 checks (was 70), `plus_limits_test.sql` 225 (was 212).
- The new checks bite: without the new migration, 18 of `search_test.sql`'s and 11 of `plus_limits_test.sql`'s fail.
- `/rls-audit` on the migration: no result from a group without Rounds+; an outsider gets the same error, to the letter, from a group with a pass and one without; owner, grants, definer setting, `search_path` and volatility unchanged; results still inside the caller's read policies.
- `python3 scripts/check_all.py`: clean.
- `flutter analyze` and `flutter test`: not run. No Dart file changed.
