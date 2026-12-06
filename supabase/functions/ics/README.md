# ics

Serves a person's calendar feed: their groups' events and their friends' birthdays, as one RFC 5545 calendar that Apple Calendar, Google Calendar and Outlook subscribe to and refresh.

The link is

```
<SUPABASE_URL>/functions/v1/ics/<token>.ics
```

until Rounds has its own domain. The token in the link is the key, so the function takes no JWT (`verify_jwt = false` in `supabase/config.toml`). Replacing the token in the app kills the old link.

## What it answers

- `GET` (or `HEAD`) with a known token: 200, `text/calendar; charset=utf-8`, `Cache-Control: private, max-age=900`. The calendar asks to be refreshed hourly.
- An unknown or replaced token, a deleted person, or a path whose last segment isn't `<token>.ics`: 404 with an empty body.
- A token that isn't 48 lowercase hex characters, the only shape the database makes: 404 with an empty body, before the database is asked (Sprint 14.5).
- Any other method: 405.

The token is the path's last segment with `.ics` taken off, so `/ics/<token>.ics` and `/<token>.ics` both work. It is never logged.

## What is in the calendar

- A timed event starts at its time in UTC and shows as two hours long, because Rounds has no end time. An all-day event is that one day.
- A birthday repeats every year as an all-day, free-time event, "Priya’s birthday". It never shows a birth year. Feb 29 falls on Feb 28 in other years.

What goes in, and who can see it, is decided by the SQL function `calendar_feed(token)`, which the function calls through PostgREST as the service role.

## Environment

The Edge runtime sets both itself. Never put either in the repo.

- `SUPABASE_URL`
- `SUPABASE_SERVICE_ROLE_KEY`

## Deploying it (Caleb)

Agents are not allowed to deploy functions.

```sh
supabase functions deploy ics --no-verify-jwt
```

## Files

- `ics_text.ts` builds the calendar text from the feed: escaping, folding at 75 octets, CRLF.
- `feed_store.ts` is the feed's shape and the RPC call behind the `FeedStore` interface.
- `handler.ts` turns a request into a response.
- `index.ts` wires them to `Deno.serve`.
