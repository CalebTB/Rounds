// apple-notices: how the server learns that a group has Rounds+ (plus-1,
// Builds 2). Apple posts its purchase, renewal and refund notices here, and
// the phone hands over the signed transaction of a purchase. Neither is
// trusted for itself: Apple's signature is checked back to Apple's root,
// and record_plus_transaction writes the pass and what Apple charged. The gateway checks no JWT
// (verify_jwt = false): Apple has none. See README.md; settings in
// config.ts.

import { APPLE_ROOTS } from "./apple_root.ts";
import { BUNDLE_ID, MAX_BODY_BYTES, readConfig } from "./config.ts";
import { handle, type HandlerDeps } from "./handler.ts";
import { PostgrestPassStore } from "./pass_store.ts";

const config = readConfig((name) => Deno.env.get(name));

const deps: HandlerDeps = {
  store: config.supabaseUrl && config.serviceRoleKey
    ? new PostgrestPassStore(config.supabaseUrl, config.serviceRoleKey)
    : null,
  roots: APPLE_ROOTS,
  bundleId: BUNDLE_ID,
  maxBodyBytes: MAX_BODY_BYTES,
  now: () => new Date(),
  log: (line) => console.error(line),
};

Deno.serve((request) => handle(request, deps));
