// The request: POST /functions/v1/apple-notices with one of
//   {"signedPayload": "<JWS>"}      an App Store Server Notification
//                                   (version 2), from Apple
//   {"signedTransaction": "<JWS>"}  the signed transaction of a purchase,
//                                   from the phone that made it
// Neither caller is trusted: Apple's signature on the JWS is what counts,
// checked back to Apple's root. What it proves goes to
// record_plus_transaction, which holds the rules. See README.md for the contract. Logs only the
// outcome: never a JWS, a token or an id.

import type { Bytes } from "./der.ts";
import { JwsError, verifyAppleJws } from "./jws.ts";
import { fromNotification, fromTransaction, type Read } from "./notice.ts";
import { type PassStore, StoreError } from "./pass_store.ts";

export type HandlerDeps = {
  /** Null when the runtime gave no database address or key. */
  store: PassStore | null;
  /** The root certificates Apple's chains must lead to, as DER. */
  roots: Bytes[];
  bundleId: string;
  maxBodyBytes: number;
  now: () => Date;
  log: (line: string) => void;
};

type Asked = { source: "notice"; jws: string } | { source: "phone"; jws: string };

function reply(status: number, body: Record<string, string>): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json", "Cache-Control": "no-store" },
  });
}

/** The request's bytes, or null once they pass `maxBytes`: the rest is never read. */
async function bytesOf(request: Request, maxBytes: number): Promise<Uint8Array | null> {
  if (Number(request.headers.get("Content-Length") ?? "0") > maxBytes) return null;
  if (!request.body) return new Uint8Array(0);
  const reader = request.body.getReader();
  const chunks: Uint8Array[] = [];
  let length = 0;
  try {
    for (;;) {
      const { done, value } = await reader.read();
      if (done) break;
      length += value.length;
      if (length > maxBytes) {
        await reader.cancel();
        return null;
      }
      chunks.push(value);
    }
  } catch {
    return null;
  }
  const bytes = new Uint8Array(length);
  let at = 0;
  for (const chunk of chunks) {
    bytes.set(chunk, at);
    at += chunk.length;
  }
  return bytes;
}

/** The request's JSON body, or null when it is too large or isn't a JSON object. */
async function bodyOf(request: Request, maxBytes: number): Promise<Record<string, unknown> | null> {
  const bytes = await bytesOf(request, maxBytes);
  if (!bytes) return null;
  try {
    const value: unknown = JSON.parse(new TextDecoder().decode(bytes));
    return typeof value === "object" && value !== null && !Array.isArray(value)
      ? value as Record<string, unknown>
      : null;
  } catch {
    return null;
  }
}

function asked(body: Record<string, unknown>): Asked | null {
  if (typeof body.signedPayload === "string") return { source: "notice", jws: body.signedPayload };
  if (typeof body.signedTransaction === "string") return { source: "phone", jws: body.signedTransaction };
  return null;
}

/**
 * Answers 200 for everything Apple has no reason to send again, a pass
 * recorded or nothing to do, and 5xx only when the database couldn't take
 * it, so Apple tries later.
 */
export async function handle(request: Request, deps: HandlerDeps): Promise<Response> {
  if (request.method !== "POST") {
    return new Response(null, { status: 405, headers: { Allow: "POST" } });
  }
  const body = await bodyOf(request, deps.maxBodyBytes);
  const ask = body && asked(body);
  if (!ask) {
    deps.log("apple-notices: bad_request");
    return reply(400, { error: "bad_request" });
  }

  let read: Read;
  try {
    const payload = await verifyAppleJws(ask.jws, deps.roots, deps.now());
    read = ask.source === "notice" ? fromNotification(payload, deps.bundleId) : fromTransaction(payload, deps.bundleId);
  } catch (error) {
    if (!(error instanceof JwsError)) throw error;
    deps.log(`apple-notices: ${ask.source} not_apple`);
    return reply(400, { error: "not_apple" });
  }

  if (read.kind === "wrong_app") {
    deps.log(`apple-notices: ${ask.source} wrong_app`);
    return reply(400, { error: "wrong_app" });
  }
  if (read.kind === "bad") {
    deps.log(`apple-notices: ${ask.source} bad_request`);
    return reply(400, { error: "bad_request" });
  }
  if (read.kind === "skip") {
    deps.log(`apple-notices: ${ask.source} ${read.type} ${read.why}`);
    return reply(200, { status: read.why === "test" ? "test" : "ignored" });
  }

  if (!deps.store) {
    deps.log(`apple-notices: ${ask.source} ${read.type} not_configured`);
    return reply(503, { error: "not_configured" });
  }
  try {
    const outcome = await deps.store.record(read.notice);
    deps.log(`apple-notices: ${ask.source} ${read.type} ${outcome}`);
    return reply(200, { status: outcome });
  } catch (error) {
    if (!(error instanceof StoreError)) throw error;
    deps.log(
      `apple-notices: ${ask.source} ${read.type} store_failed ${error.status}${error.code ? ` ${error.code}` : ""}`,
    );
    return reply(503, { error: "store_failed" });
  }
}
