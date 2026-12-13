// The requests, from the guest page at <WEB_BASE>/e/<CODE>:
//   GET  ?code=<CODE>, X-Guest-Token: <guest token>   the page (guest_event).
//        The token goes in the header, never the URL (Sprint 18); ?token=
//        is still read when there is no header, until the page stops
//        sending it
//   GET  ?preview=<CODE>                      a link preview's name (guest_preview)
//   POST {"action": "answer", code, token, name, answer, plus_ones, turnstile}
//   POST {"action": "claim" | "unclaim", code, token, slot_id}
//   POST {"action": "send_code" | "check_code" | "account_code", ...}  codes.ts
// A POST's token is in its body, or else in X-Guest-Token.
// Every answer is JSON. A refusal is {"error": "<code>"} with its status
// (outcomes.ts). See README.md. Logs only what failed and its SQLSTATE:
// never a code, token, name, email or address.

import type { AccountLookup } from "./account.ts";
import { clientAddress } from "./address.ts";
import { CODE_ACTIONS, codeAction } from "./codes.ts";
import { corsHeaders } from "./cors.ts";
import { type GuestStore, StoreError } from "./guest_store.ts";
import type { Mailer } from "./mailer.ts";
import { errorFor } from "./outcomes.ts";
import { ok, refuse, type Reply } from "./reply.ts";
import { codeFrom, isAnswer, isName, isSlotId, isToken, isTurnstileToken, plusOnesFrom } from "./shapes.ts";
import type { Turnstile } from "./turnstile.ts";

export type HandlerDeps = {
  /** Null when SUPABASE_URL or the service key isn't set. */
  store: GuestStore | null;
  /** Null when TURNSTILE_SECRET_KEY isn't set: every answer is refused. */
  turnstile: Turnstile | null;
  /** The origins a browser may call from (WEB_BASE). */
  origins: Set<string>;
  /** Null when no mail is set up: no email code is made. */
  mailer: Mailer | null;
  /** Null when there are no database settings. */
  accounts: AccountLookup | null;
  log: (line: string) => void;
};

/** Bigger than any real body: a name, a code, a token and a Turnstile token. */
const BODY_MAX_BYTES = 8192;

export async function handle(request: Request, deps: HandlerDeps): Promise<Response> {
  const origin = request.headers.get("Origin");
  const cors = corsHeaders(origin, deps.origins);
  if (origin && !deps.origins.has(origin)) return respond(refuse("origin_not_allowed"), {});
  if (request.method === "OPTIONS") return new Response(null, { status: 204, headers: cors });

  let reply: Reply;
  if (request.method !== "GET" && request.method !== "POST") {
    reply = refuse("method_not_allowed");
  } else if (deps.store === null) {
    reply = refuse("not_configured");
  } else {
    try {
      reply = request.method === "GET"
        ? await page(request, deps.store)
        : await act(request, deps.store, deps);
    } catch (error) {
      if (error instanceof StoreError) {
        const code = errorFor(error.code);
        if (code === "server_error") deps.log(`guest: ${error.message}`);
        reply = refuse(code);
      } else {
        deps.log(`guest: ${(error as Error).message}`);
        reply = refuse("server_error");
      }
    }
  }
  const headers: Record<string, string> = { ...cors };
  if (reply.status === 405) headers["Allow"] = "GET, POST, OPTIONS";
  return respond(reply, headers);
}

function respond(reply: Reply, headers: Record<string, string>): Response {
  return new Response(JSON.stringify(reply.body), {
    status: reply.status,
    headers: { ...headers, "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store" },
  });
}

/** GET: the event behind the code, and the form's limits while it's live; or a preview. */
async function page(request: Request, store: GuestStore): Promise<Reply> {
  const params = new URL(request.url).searchParams;
  if (params.has("preview")) {
    const previewCode = codeFrom(params.get("preview"));
    return ok(previewCode === null ? { status: "plain" } : await store.preview(previewCode));
  }
  const code = codeFrom(params.get("code"));
  // A code that can't be one is never in the database: no query, no miss.
  if (code === null) return ok({ status: "unknown" });
  const token = request.headers.get("X-Guest-Token") ?? params.get("token");
  const [found, limits] = await Promise.all([
    store.event(code, isToken(token) ? token : null, clientAddress(request.headers)),
    store.limits(),
  ]);
  return ok(found.status === "live" ? { ...found, limits } : found);
}

/** POST: answer, claim, unclaim, or one of the code actions. */
async function act(request: Request, store: GuestStore, deps: HandlerDeps): Promise<Reply> {
  const { turnstile, log } = deps;
  const body = await bodyFrom(request);
  if (body === null) return refuse("bad_request");
  const token = body.token ?? request.headers.get("X-Guest-Token") ?? null;
  if (token !== null && !isToken(token)) return refuse("bad_request");

  if (typeof body.action === "string" && CODE_ACTIONS.includes(body.action)) {
    return await codeAction(request, body, token, { store, mailer: deps.mailer, accounts: deps.accounts, log });
  }

  switch (body.action) {
    case "answer": {
      const plusOnes = plusOnesFrom(body.plus_ones);
      if (!isName(body.name) || !isAnswer(body.answer) || plusOnes === null) return refuse("bad_request");
      if (!isTurnstileToken(body.turnstile)) return refuse("bad_request");
      const code = codeFrom(body.code);
      if (code === null) return ok({ status: "unknown" });
      if (turnstile === null) return refuse("not_configured");
      const address = clientAddress(request.headers);
      let passed: boolean;
      try {
        passed = await turnstile.verify(body.turnstile, address);
      } catch (error) {
        log(`guest: turnstile ${(error as Error).message}`);
        return refuse("turnstile_unavailable");
      }
      if (!passed) return refuse("turnstile_failed");
      return ok(await store.answer(code, token, body.name, body.answer, plusOnes, address));
    }
    case "claim":
    case "unclaim": {
      if (token === null || !isSlotId(body.slot_id)) return refuse("bad_request");
      const code = codeFrom(body.code);
      // As the database answers a bad code on the bring list: no such guest.
      if (code === null) return refuse("guest_not_found");
      if (body.action === "claim") {
        await store.claim(code, token, body.slot_id);
        return ok({ status: "claimed" });
      }
      await store.unclaim(code, token, body.slot_id);
      return ok({ status: "unclaimed" });
    }
    default:
      return refuse("bad_request");
  }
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
