// guest: the guest page's server, for <WEB_BASE>/e/<CODE>. A guest has no
// account, so there is no JWT (verify_jwt = false): the link code opens the
// event, the guest token names the guest, and Turnstile guards answers. It
// calls the SQL functions for the web with the service key, which never
// leaves the server. From Sprint 18 it also emails the codes that let a
// guest's answer follow them into the app. See README.md; settings in
// config.ts.

import { AuthAccountLookup } from "./account.ts";
import { allowedOrigins } from "./cors.ts";
import { PostgrestGuestStore } from "./guest_store.ts";
import { readConfig } from "./config.ts";
import { handle, type HandlerDeps } from "./handler.ts";
import { chooseMailer } from "./mailer.ts";
import { CloudflareTurnstile } from "./turnstile.ts";

const config = readConfig((name) => Deno.env.get(name));

const deps: HandlerDeps = {
  store: config.supabaseUrl && config.serviceRoleKey
    ? new PostgrestGuestStore(config.supabaseUrl, config.serviceRoleKey)
    : null,
  turnstile: config.turnstileSecret ? new CloudflareTurnstile(config.turnstileSecret) : null,
  origins: allowedOrigins(config.webBase),
  mailer: chooseMailer({ resendKey: config.resendKey, mailpitUrl: config.mailpitUrl, from: config.emailFrom }),
  accounts: config.supabaseUrl && config.serviceRoleKey
    ? new AuthAccountLookup(config.supabaseUrl, config.serviceRoleKey)
    : null,
  log: (line) => console.error(line),
};

Deno.serve((request) => handle(request, deps));
