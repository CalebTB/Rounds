# guest

The server behind the guest page, `<WEB_BASE>/e/<CODE>` (`web/e/index.html`, Sprint 17). Someone without an account
opens an event's link, sees it, answers it, and claims something from the bring list.

A guest has no account, so the function takes no JWT (`verify_jwt = false` in `supabase/config.toml`). Three things
stand in for one:

- **The link code** opens the event. An unknown or ended code counts a miss against the browser's network address; too
  many misses and the address is refused for a while (`guest_misses_max_count` in `guest_misses_window_minutes`).
- **The guest token** names the guest. `guest_answer` makes it on the first answer (64 hex characters) and the page
  keeps it in the browser's localStorage, one per code. The database keeps only its SHA-256.
- **Turnstile** checks every answer before it reaches the database. Answers are also counted per address
  (`guest_answers_max_count`).

The function calls the four SQL functions for the web, `guest_event`, `guest_answer`, `guest_claim_slot` and
`guest_unclaim_slot`, through PostgREST with the service key. They are granted to the service role only. The key never
leaves the server.

## Requests

| Request                                                                                  | Does                                                                                                                                                                                                                                                                                                         |
| ---------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `GET ?code=<CODE>&token=<token>`                                                         | The page: `guest_event`. For a live link, the event, the counts and, with a matching token, the guest, who's coming and the bring list, plus `limits` (`name_max_length`, `plus_ones_max` from `app_config`) for the form. `{"status": "unknown"}` or `{"status": "ended"}` otherwise. The token is optional |
| `POST {"action": "answer", "code", "token", "name", "answer", "plus_ones", "turnstile"}` | Checks the Turnstile token, then `guest_answer`. `{"status": "saved", "guest_id", "token"}`: the page keeps the token. `{"status": "over"}` once the event's end has passed, and `unknown` or `ended` for a bad code. `token` is null on a first answer. `answer` is `going`, `maybe` or `no`                |
| `POST {"action": "claim", "code", "token", "slot_id"}`                                   | `guest_claim_slot`. `{"status": "claimed"}`                                                                                                                                                                                                                                                                  |
| `POST {"action": "unclaim", "code", "token", "slot_id"}`                                 | `guest_unclaim_slot`. `{"status": "unclaimed"}`                                                                                                                                                                                                                                                              |
| `OPTIONS`                                                                                | The CORS preflight from `WEB_BASE`                                                                                                                                                                                                                                                                           |

A code is read as the database reads it: any case, spaces and hyphens ignored. A code that can't be one (8 characters
from the invite code's alphabet) answers `unknown` without asking the database, and so costs no miss.

## Refusals

Every refusal is JSON, `{"error": "<code>"}`:

| Code                    | Status | When                                                                                                                                                                                                |
| ----------------------- | ------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `bad_request`           | 400    | The body isn't a JSON object, or a part is missing or the wrong shape                                                                                                                               |
| `origin_not_allowed`    | 403    | A browser page that isn't on `WEB_BASE`                                                                                                                                                             |
| `turnstile_failed`      | 403    | Cloudflare turned the Turnstile token down                                                                                                                                                          |
| `guest_not_found`       | 404    | RD055: on the bring list, no guest has that token on a live link with that code (removed by the host, the link replaced, or another event's). A code that can't be one gets it too, without a query |
| `slot_not_found`        | 404    | RD040: the thing isn't on the event's bring list any more                                                                                                                                           |
| `method_not_allowed`    | 405    | Not GET, POST or OPTIONS                                                                                                                                                                            |
| `event_cancelled`       | 409    | RD015                                                                                                                                                                                               |
| `bring_list_off`        | 409    | RD039                                                                                                                                                                                               |
| `slot_taken`            | 409    | RD041: someone else holds it                                                                                                                                                                        |
| `already_claimed`       | 409    | RD042: the guest holds another thing                                                                                                                                                                |
| `not_your_slot`         | 409    | RD043                                                                                                                                                                                               |
| `invalid_answer`        | 422    | 23514: a name that breaks the display-name rules or is too long, or too many plus-ones                                                                                                              |
| `too_many_tries`        | 429    | RD052: too many unknown or ended codes from the address                                                                                                                                             |
| `too_many_answers`      | 429    | RD053: too many answers from the address                                                                                                                                                            |
| `server_error`          | 500    | Anything else. Logged as the SQL function and its status only                                                                                                                                       |
| `turnstile_unavailable` | 502    | Cloudflare couldn't be asked                                                                                                                                                                        |
| `not_configured`        | 503    | No database settings, or, on an answer, no `TURNSTILE_SECRET_KEY`. An answer is never let through unchecked                                                                                         |

It never logs a code, a token, a name or an address.

## Environment

- `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`: set by the Edge runtime. Never put either in the repo.
- `TURNSTILE_SECRET_KEY`: a function secret, the secret of the Turnstile widget whose site key is in `web/e/index.html`.
  It can be the same widget as sign-in's, whose list has `roundsapp.net`, or a widget of its own.
- `WEB_BASE`: the site's address, `https://roundsapp.net`, the same setting the app reads. Only pages from it may call
  the function from a browser. Several may be given, separated by commas.

## Deploying it (Caleb)

Agents are not allowed to deploy functions or set secrets.

```sh
supabase secrets set TURNSTILE_SECRET_KEY=<the widget's secret> WEB_BASE=https://roundsapp.net
supabase functions deploy guest --no-verify-jwt
```

## Trying it locally

1. Copy `supabase/functions/.env.example` to `supabase/functions/.env.local` (add its lines if you already have one for
   send-push). It has Cloudflare's always-pass test secret and `WEB_BASE` for a page served on this machine.
2. Serve the functions with it: `supabase functions serve --env-file supabase/functions/.env.local`.
3. Serve the site: `cd web && python3 -m http.server 8000`, then open `http://localhost:8000/e/?code=<CODE>`. Over plain
   http the page calls the local stack on port 54321 and uses the always-pass test site key (`web/README.md`).

From a phone on the same network, add `http://<this machine's address>:8000` to `WEB_BASE` and open that address.

## Tests

```sh
cd supabase/functions/guest && deno test
```

`*_test.ts` cover the address, the origins, Turnstile's siteverify call, the PostgREST calls and their errors, the
shapes checked before the database, and every route and refusal in the handler. Turnstile, the database and fetch are
fakes (`test_support.ts`); nothing calls out.

## Files

- `handler.ts` turns a request into a response; `outcomes.ts` names the refusals.
- `shapes.ts` checks codes, tokens, slot ids and answers before the database is asked.
- `guest_store.ts` is the `GuestStore` interface and its PostgREST calls.
- `turnstile.ts` is the `Turnstile` interface and Cloudflare's siteverify.
- `address.ts` reads the browser's address; `cors.ts` the allowed origins.
- `config.ts` reads the environment; `index.ts` wires it all to `Deno.serve`.
