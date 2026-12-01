// send-push: sends every notification with no pushed_at to its person's
// phones (create_pushes migration). Woken by the database; see README.md.

import { makeDeps } from "./app.ts";
import { readConfig } from "./config.ts";
import { handle } from "./handler.ts";

const deps = makeDeps(readConfig((name) => Deno.env.get(name)));

Deno.serve((request) => handle(request, deps));
