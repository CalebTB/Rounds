# place-search

Address search for the Where sheet (Places piece 1, Part C; `docs/sprints/places-plan.md`, amendment 1). Someone in a
group with Rounds+ types a street or a place's name, and gets up to five real addresses to pick from.

The phone never asks Geoapify itself. It asks this function, which:

1. asks the database, **as the signed-in person**, whether they may (`allow_place_search`): they are in the group, the
   group has Rounds+, and they have made fewer than 100 lookups this hour;
2. only then asks [Geoapify](https://www.geoapify.com/)'s address autocomplete, with a key that stays on the server;
3. hands back a name, an address and "place" or "street" for each result.

Nothing searched is stored or logged: not the words, not an address, not the group. The database keeps one count per
lookup (the person and the time), gone after the hour.

The gateway checks the caller's JWT (`verify_jwt = true` in `supabase/config.toml`), and the database checks it again
when the function calls `allow_place_search` with the caller's own token and the project's public key. The service key
is never used.

## The request

`POST /functions/v1/place-search`, header `Authorization: Bearer <the person's access token>`, a JSON body:

| Part       | What it is                                                                                                                                                                                                       |
| ---------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `group_id` | The group the event is for                                                                                                                                                                                       |
| `words`    | What was typed. Under two letters nothing is looked up, and the answer is an empty list                                                                                                                          |
| `box`      | `"name"`: the first box, which finds places, streets and towns. `"address"`: the address box, which gets only results that have a street                                                                         |
| `country`  | The country the phone is set to, two letters (`"us"`). Always needed: results lean toward it                                                                                                                     |
| `near`     | Optional. The group's last address, as text. Sent on the first search after the sheet opens, to find its town                                                                                                    |
| `spot`     | Optional. `{"lat", "lon"}`: the spot an earlier answer gave back. With it, `near` is ignored and the address isn't looked up again                                                                               |

## The answer

`200`, `{"results": [...], "spot": {"lat", "lon"} | null}`.

Each result is `{"name", "address", "kind"}`:

| `kind`     | `name`                                         | `address`                                                                                                 |
| ---------- | ---------------------------------------------- | --------------------------------------------------------------------------------------------------------- |
| `"place"`  | The place's own name: "Riverside Lanes"        | The rest: "12 Canal Street, Springfield, IL 62701". Can be empty. A town is a place: "Springfield" at "Springfield, IL" |
| `"street"` | The street's first line: "9 Elm Road"          | The whole address, which starts with the name: "9 Elm Road, Springfield, IL 62704"                        |

- The address is written the way its country writes one, and leaves out the country (Decided 11).
- For a street, the address less the name and its comma is the town's line, "Springfield, IL 62704", which is what a
  row shows under the name. (Only a name longer than `place_name_max_length` breaks this.)
- A house number that was typed is never dropped (Decided 12): if only the street is in the data, "9 elm" comes back as
  "9 Elm Street".
- `name` is cut to `place_name_max_length` (60) and `address` to `address_max_length` (200), and each is one clean
  line, so a result can always be saved on an event.
- Up to five results, in Geoapify's order, none twice. Nothing found is an empty list.

**`spot`** is the town the results lean toward, rounded to about a kilometre. Send it back as `spot` on every later
search while the sheet is open. It is kept in no table. The phone's part:

1. First search after the sheet opens: send `near` (the newest of the group's recent places with an address), if there
   is one.
2. After that: send the `spot` that came back, and not `near`. If `null` came back, send neither: the town couldn't be
   found, and asking again each time would double the lookups.

## Refusals

Every refusal is JSON, `{"error": "<code>"}`, checked in this order:

| Code                 | Status | When                                                                                                                                             |
| -------------------- | ------ | ------------------------------------------------------------------------------------------------------------------------------------------------ |
| `method_not_allowed` | 405    | Not POST                                                                                                                                         |
| `not_signed_in`      | 401    | No token, or one the database won't take (RD001, 42501, an expired one)                                                                          |
| `bad_request`        | 400    | The body isn't JSON, is over 8 KB, or a part is missing or the wrong shape                                                                       |
| `not_a_member`       | 403    | RD006: the caller isn't in the group, or there is no such group. Someone outside a group learns nothing about its Rounds+                        |
| `plus_only`          | 403    | RD105: the group doesn't have Rounds+ now. The app reads its limits again and shows the sheet without search                                      |
| `too_many_searches`  | 429    | RD047: 100 lookups already this hour (`rate_place_searches_max_count` in `rate_window_minutes`). The app shows "Search isn't working right now"   |
| `not_configured`     | 503    | No `GEOAPIFY_API_KEY`, or Geoapify won't take it. Asked only after the checks above, so a free group still hears `plus_only` on a stack with no key |
| `search_unavailable` | 502    | Geoapify is down, took more than 4 seconds, is over its quota, or sent something that isn't results                                              |
| `server_error`       | 500    | Anything else. Logged as the database call and its status only                                                                                   |

For the app, `plus_only` means Rounds+ ended; everything else that fails shows the note from Decided 10, and the sheet
still takes the person's own words and their recent places.

It logs only what failed, as a kind (`geoapify timed out`, `allow_place_search 500 XX000`): never the words, an
address, a group, a person, a token or the key.

## What Geoapify is sent

One `GET https://api.geoapify.com/v1/geocode/autocomplete` for each search, and one more, once for each opening of the
sheet, to find the town of `near`:

- `text`: the words typed (or, for the town, the group's last address), cut to `address_max_length`.
- `bias`: always sent. With none, Geoapify leans toward the country of the caller's network address, which would be
  this server's. `proximity:<lon>,<lat>|countrycode:<country>` when the town's spot is known, `countrycode:<country>`
  otherwise. A lean, never a filter: a trip abroad is still found.
- `format=json`, `limit=10` (five are kept), and `apiKey`.

No name, no account, no group, no header of the phone's. Geoapify sees this server's network address, never the
phone's. Its policy says requests are generally deleted within 24 hours.

The credit the free plan asks for, "© OpenStreetMap contributors. Powered by Geoapify.", is shown by the app under
every list of results (Part B).

## Environment

- `SUPABASE_URL`, and `SUPABASE_ANON_KEY` or `SUPABASE_PUBLISHABLE_KEYS`: set by the Edge runtime.
- `GEOAPIFY_API_KEY`: a function secret, the key of Rounds' Geoapify account. Never in the repo, the app or a chat.

## Setting it up (Caleb)

Agents are not allowed to deploy functions or set secrets.

1. Make a free account at [geoapify.com](https://www.geoapify.com/), make a project, and copy its API key.
2. Save it on staging and, before 2.0 ships, on live: Supabase dashboard, Edge Functions, Secrets, name
   `GEOAPIFY_API_KEY`. Or `supabase secrets set GEOAPIFY_API_KEY=<the key>`.
3. The function itself reaches staging when this merges into `dev`, and live with the release (`docs/RELEASES.md`).

The free plan is 3,000 lookups a day for all of Rounds, five a second. Past that Geoapify answers 429 and search says
it isn't working until the next day.

## Trying it

On staging, once the key is saved. A group needs Rounds+, which the test switch gives:
`select public.set_test_plus('<group id>', 'active')` as a member, in the SQL editor.

```sh
curl -s https://<project>.supabase.co/functions/v1/place-search \
  -H "Authorization: Bearer <a signed-in person's access token>" \
  -H "apikey: <the publishable key>" -H "Content-Type: application/json" \
  -d '{"group_id": "<group id>", "words": "9 elm", "box": "name", "country": "us"}'
```

Locally, add `GEOAPIFY_API_KEY=<the key>` to `supabase/functions/.env.local` (git-ignored) and serve with
`supabase functions serve --env-file supabase/functions/.env.local`. Without the line every search answers
`not_configured`, after the caller was checked.

## Tests

```sh
cd supabase/functions/place-search && deno test
```

`*_test.ts` cover the request's shape, the call to `allow_place_search` and each of its refusals, the call to Geoapify
(its parameters, the bias, the time limit, each bad answer), how results become names and addresses, and every route
and refusal in the handler. The database and Geoapify are fakes (`test_support.ts`); nothing calls out, and no key is
needed. The database's side, who is refused and when, is `supabase/tests/place_search_test.sql`.

Not covered by a test: Geoapify's real answers. The results in the tests are shaped from its documentation
(Dec 27, 2026), since no key existed when this was built. The first search on staging with the key is the check.

## Files

- `handler.ts` turns a request into a response, in the order above; `outcomes.ts` names the refusals.
- `shapes.ts` checks the request before anything is asked.
- `gate.ts` is the `SearchGate` interface and its call to `allow_place_search`.
- `geoapify.ts` is the `PlaceFinder` interface and Geoapify's autocomplete.
- `results.ts` turns Geoapify's results into names and addresses.
- `config.ts` reads the environment and holds the fixed amounts; `index.ts` wires it all to `Deno.serve`.
