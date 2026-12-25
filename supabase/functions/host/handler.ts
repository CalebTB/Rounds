// The website's Create and share the link (Sprint 18), from <WEB_BASE>/create:
//   POST {"action": "create", "turnstile", "event": {...}, "host": {...}}
//        Authorization: Bearer <the host's access token>
// event: {id?, title, starts_at, time_zone, place_name?, address?, note?,
// bring_list_on?}, a start time only. host: {name, birth_month, birth_day},
// read only when the account has no profile yet. Answers
// {"status": "made", "event_id", "code"}: the page shares <WEB_BASE>/e/<code>.
// Every answer is JSON; a refusal is {"error": "<code>"} with its status
// (outcomes.ts). Logs only what failed and its SQLSTATE: never a token, a
// name, a title or an address. Reads after this (the host's page, Your
// events) go straight to the REST API with the host's own token, under the
// existing access rules.

import type { AccountLookup } from "../guest/account.ts";
import { clientAddress } from "../guest/address.ts";
import { corsHeaders } from "../guest/cors.ts";
import type { Turnstile } from "../guest/turnstile.ts";
import { type HostStore, StoreError } from "./host_store.ts";
import { type ErrorCode, errorFor, STATUS } from "./outcomes.ts";
import { eventFrom, hostFrom } from "./shapes.ts";

export type HandlerDeps = {
  /** Null when SUPABASE_URL or the service key isn't set. */
  store: HostStore | null;
  accounts: AccountLookup | null;
  /** Null when TURNSTILE_SECRET_KEY isn't set: every event is refused. */
  turnstile: Turnstile | null;
  /** The origins a browser may call from (WEB_BASE). */
  origins: Set<string>;
  log: (line: string) => void;
};

/** The request headers the page sends: its JSON and the host's token. */
export const HOST_HEADERS = "Content-Type, Authorization";
/** Bigger than any real form: the note is the longest field. */
const BODY_MAX_BYTES = 16384;
const TURNSTILE_MAX = 2048;

type Reply = { status: number; body: unknown };
const refuse = (code: ErrorCode): Reply => ({ status: STATUS[code], body: { error: code } });

export async function handle(request: Request, deps: HandlerDeps): Promise<Response> {
  const origin = request.headers.get("Origin");
  const cors = corsHeaders(origin, deps.origins, HOST_HEADERS);
  if (origin && !deps.origins.has(origin)) return respond(refuse("origin_not_allowed"), {});
  if (request.method === "OPTIONS") return new Response(null, { status: 204, headers: cors });

  let reply: Reply;
  if (request.method !== "POST") {
    reply = refuse("method_not_allowed");
  } else if (deps.store === null || deps.accounts === null || deps.turnstile === null) {
    reply = refuse("not_configured");
  } else {
    try {
      reply = await create(request, deps.store, deps.accounts, deps.turnstile, deps.log);
    } catch (error) {
      if (error instanceof StoreError) {
        const code = errorFor(error.code);
        if (code === "server_error") deps.log(`host: ${error.message}`);
        reply = refuse(code);
      } else {
        deps.log(`host: ${(error as Error).message}`);
        reply = refuse("server_error");
      }
    }
  }
  const headers: Record<string, string> = { ...cors };
  if (reply.status === 405) headers["Allow"] = "POST, OPTIONS";
  return respond(reply, headers);
}

function respond(reply: Reply, headers: Record<string, string>): Response {
  return new Response(JSON.stringify(reply.body), {
    status: reply.status,
    headers: { ...headers, "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store" },
  });
}

/** The form's shape, then who is signed in, then Turnstile, then the database. */
async function create(
  request: Request,
  store: HostStore,
  accounts: AccountLookup,
  turnstile: Turnstile,
  log: (line: string) => void,
): Promise<Reply> {
  const body = await bodyFrom(request);
  if (body === null || body.action !== "create") return refuse("bad_request");
  const event = eventFrom(body.event);
  const host = hostFrom(body.host);
  const token = body.turnstile;
  if (event === null || host === null) return refuse("bad_request");
  if (typeof token !== "string" || token === "" || token.length > TURNSTILE_MAX) return refuse("bad_request");

  const hostId = await accounts.idFor(request.headers.get("Authorization"));
  if (hostId === null) return refuse("not_signed_in");

  const address = clientAddress(request.headers);
  let passed: boolean;
  try {
    passed = await turnstile.verify(token, address);
  } catch (error) {
    log(`host: turnstile ${(error as Error).message}`);
    return refuse("turnstile_unavailable");
  }
  if (!passed) return refuse("turnstile_failed");

  const made = await store.create(hostId, host, event, address);
  return { status: 200, body: { status: "made", event_id: made.event_id, code: made.code } };
}

/** The JSON object in the body, or null for anything else or anything too big. */
async function bodyFrom(request: Request): Promise<Record<string, unknown> | null> {
  let text: string;
  try {
    text = await request.text();
  } catch {
    return null;
  }
  if (new TextEncoder().encode(text).length > BODY_MAX_BYTES) return null;
  try {
    const parsed = JSON.parse(text);
    return typeof parsed === "object" && parsed !== null && !Array.isArray(parsed) ? parsed : null;
  } catch {
    return null;
  }
}
