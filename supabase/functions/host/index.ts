// host: the website's Create and share the link (Sprint 18). The host signs
// in on the site, so the request carries their access token; the gateway
// doesn't check it (verify_jwt = false, as for guest) and this function asks
// Supabase Auth who it is. Turnstile guards every event, and web_create_event
// counts the web's limits. It shares the guest function's address, origin,
// Turnstile and account code (../guest/). See README.md; settings in
// config.ts.

import { AuthAccountLookup } from "../guest/account.ts";
import { allowedOrigins } from "../guest/cors.ts";
import { CloudflareTurnstile } from "../guest/turnstile.ts";
import { readConfig } from "./config.ts";
import { handle, type HandlerDeps } from "./handler.ts";
import { PostgrestHostStore } from "./host_store.ts";

const config = readConfig((name) => Deno.env.get(name));
const database = config.supabaseUrl && config.serviceRoleKey
  ? { url: config.supabaseUrl, key: config.serviceRoleKey }
  : null;

const deps: HandlerDeps = {
  store: database ? new PostgrestHostStore(database.url, database.key) : null,
  accounts: database ? new AuthAccountLookup(database.url, database.key) : null,
  turnstile: config.turnstileSecret ? new CloudflareTurnstile(config.turnstileSecret) : null,
  origins: allowedOrigins(config.webBase),
  log: (line) => console.error(line),
};

Deno.serve((request) => handle(request, deps));
