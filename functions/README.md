# functions

Cloudflare Pages Functions for roundsapp.net. Pages serves `web/` from `main` with no build step and `web` as the
output directory (Sprint 13), and looks for its Functions in this folder at the root of the repository, beside it
(not inside `web/`). Each file is a route: `e/[code].js` runs for `/e/<CODE>`.

| File | Runs for | What it does |
| --- | --- | --- |
| `e/[code].js` | `/e/<CODE>` | The invite link's preview in Messages, WhatsApp, Slack and the like (Sprint 18 Part B): the event's name in `og:title` and `<title>`, the Rounds card image and "You're invited on Rounds". Nothing else about the event. A cancelled, ended or unknown link gets the plain Rounds preview. Then the guest page itself, `web/e/index.html`, as before |

The name comes from the `guest` Edge Function's `GET ?preview=<CODE>` (`supabase/functions/guest/README.md`).
`SUPABASE_URL`, a Pages environment variable, can name the project to ask; without it roundsapp.net asks the live
project, and any other address (Pages' preview of a branch) asks staging.

Tests: `node --test tool/link_preview_test.mjs`. To run it with the pages, as Pages does:
`npx wrangler pages dev web --binding SUPABASE_URL=http://127.0.0.1:54321` from the repository's root, then
`curl -s http://localhost:8788/e/<CODE> | grep og:title`.

If the Pages project's Root directory is ever set to `web`, this folder moves to `web/functions/`.
