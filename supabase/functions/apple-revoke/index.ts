// apple-revoke: revokes the caller's Sign in with Apple token when they
// delete their account. See README.md for the contract and setup.
//   SUPABASE_URL, SUPABASE_ANON_KEY (or SUPABASE_PUBLISHABLE_KEYS)  set by
//   the Edge runtime.
//   APPLE_TEAM_ID, APPLE_KEY_ID, APPLE_CLIENT_ID, APPLE_PRIVATE_KEY  project
//   secrets, set by Caleb. Never written in the repo or logged.

import { handle } from "./handler.ts";

Deno.serve((request) =>
  handle(request, {
    env: (name) => Deno.env.get(name),
    fetch: (input, init) => fetch(input, init),
    now: () => new Date(),
    log: (line) => console.log(line),
  })
);
