// place-search: address search for the Where sheet (places-1 Part C). The
// signed-in person's phone asks here, never Geoapify itself: the database
// says whether they may (in the group, the group has Rounds+, not too
// many), and only then is Geoapify asked, with a key that stays on the
// server. Nothing searched is stored or logged. See README.md; settings in
// config.ts.

import { readConfig } from "./config.ts";
import { PostgrestSearchGate } from "./gate.ts";
import { GeoapifyFinder } from "./geoapify.ts";
import { handle, type HandlerDeps } from "./handler.ts";

const config = readConfig((name) => Deno.env.get(name));

const deps: HandlerDeps = {
  gate: config.supabaseUrl && config.apiKey ? new PostgrestSearchGate(config.supabaseUrl, config.apiKey) : null,
  finder: config.geoapifyKey ? new GeoapifyFinder(config.geoapifyKey) : null,
  log: (line) => console.error(line),
};

Deno.serve((request) => handle(request, deps));
