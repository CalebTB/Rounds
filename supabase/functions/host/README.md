# host

The server behind the website's Create and share the link (Sprint 18): someone without the app makes a one-off on
`<WEB_BASE>/create`, signs in there, and gets the `<WEB_BASE>/e/<CODE>` link to share. The event is the same one-off the
app makes (Sprint 17): no group, taking guests, with its first link, and it is in the host's selector when they open the
app with the same account.

The host signs in on the site, so the request carries their access token. The gateway doesn't check it
(`verify_jwt = false` in `supabase/config.toml`, as for `guest`): the function asks Supabase Auth who it is
(`GET /auth/v1/user`), checks Turnstile, then calls `web_create_event` through PostgREST with the service key. The SQL
function is granted to the service role only and makes the event as the host, within the web's limits. The key never
leaves the server.

Everything the host's page and Your events read after that (the event, `event_people`, the bring list, `my_one_offs`)
goes straight to the REST API with the host's own token, under the existing access rules: nothing here.

## Requests

| Request | Does |
| --- | --- |
| `POST {"action": "create", "turnstile", "event", "host"}`, header `Authorization: Bearer <access token>` | Checks the token's account, then Turnstile, then `web_create_event`. `{"status": "made", "event_id", "code"}`: the page shares `<WEB_BASE>/e/<code>` |
| `OPTIONS` | The CORS preflight from `WEB_BASE`. A page may send `Content-Type` and `Authorization` |

`event` is `{id?, title, starts_at, time_zone, place_name?, address?, note?, bring_list_on?}`. `starts_at` is an ISO
time with its offset (`Date.toISOString()`): an event has a start time only, as in the app. `id` is a uuid the page
picks, so a send that is retried makes one event. `time_zone` is the browser's IANA zone.

`host` is `{name, birth_month?, birth_day?}`. It is read only when the account has no profile yet (someone who signed up
on the site), to make one from the name. The birthday is optional (Caleb, Dec 13): without it the profile has none yet,
and the app asks for it later. A month needs its day. An existing profile keeps its name and birthday.

## Refusals

Every refusal is JSON, `{"error": "<code>"}`:

| Code | Status | When |
| --- | --- | --- |
| `bad_request` | 400 | The body isn't the form, or a part is missing or the wrong shape (no start time, an all-day date) |
| `not_signed_in` | 401 | No access token, one Auth turns down (RD001 too) |
| `origin_not_allowed` | 403 | A browser page that isn't on `WEB_BASE` |
| `turnstile_failed` | 403 | Cloudflare turned the Turnstile token down |
| `method_not_allowed` | 405 | Not POST or OPTIONS |
| `event_id_taken` | 409 | RD008: the id is another event's |
| `profile_needed` | 422 | RD002: the account has no profile and the form sent no name |
| `invalid_event` | 422 | 23514: a field breaks its rule (a title, place, note or zone; a new profile's name, or a month without its day) |
| `too_many_tries` | 429 | RD052: the address is over the guest pages' miss limit |
| `too_many_events` | 429 | RD047: 5 one-offs a day from the account, or 10 from the address (`web_events_*` in `app_config`) |
| `server_error` | 500 | Anything else. Logged as the SQL function and its status only |
| `turnstile_unavailable` | 502 | Cloudflare couldn't be asked |
| `not_configured` | 503 | No database settings, or no `TURNSTILE_SECRET_KEY`. An event is never made unchecked |

It never logs a token, a name, a title or an address.

## Environment

The same as `guest`'s: `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` (set by the Edge runtime),
`TURNSTILE_SECRET_KEY` (the site's widget, the same secret as `guest`'s) and `WEB_BASE`.

## Deploying it (Caleb)

Agents are not allowed to deploy functions or set secrets. The secrets are the ones `guest` already has.

```sh
supabase functions deploy host --no-verify-jwt
```

## Tests

```sh
cd supabase/functions/host && deno test
```

Turnstile, Auth, the database and fetch are fakes (`test_support.ts`, with the guest function's fakes); nothing calls
out.

## Files

- `handler.ts` turns a request into a response; `outcomes.ts` names the refusals.
- `shapes.ts` checks the form before anything is asked.
- `host_store.ts` is the `HostStore` interface and its PostgREST call.
- `config.ts` reads the environment; `index.ts` wires it all to `Deno.serve`.
- From `../guest/`: `account.ts` (who is signed in), `address.ts`, `cors.ts` and `turnstile.ts`.
