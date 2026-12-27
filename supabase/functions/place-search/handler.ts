// Address search for the Where sheet (places-1), from the app:
//   POST {"group_id", "words", "box", "country", "near"?, "spot"?}
//        Authorization: Bearer <the person's access token>
// Answers {"results": [{"name", "address", "kind"}], "spot"}: up to five
// places or streets, and the town's spot to send back next time. Every
// answer is JSON; a refusal is {"error": "<code>"} with its status
// (outcomes.ts). See README.md for the contract.
//
// The database is asked first, as the signed-in person, and Geoapify only
// after it says yes. Logs only what failed: never the words, an address, a
// group or a person.

import {
  BODY_MAX_BYTES,
  GEOAPIFY_LIMIT,
  RESULTS_MAX,
  SEARCH_TIMEOUT_MS,
  SPOT_TIMEOUT_MS,
  WORDS_MIN,
} from "./config.ts";
import { GateError, type SearchGate } from "./gate.ts";
import { FinderError, type PlaceFinder } from "./geoapify.ts";
import { type ErrorCode, errorFor, STATUS } from "./outcomes.ts";
import { cut, placesFrom, spotOf } from "./results.ts";
import { requestFrom, type SearchRequest, type Spot } from "./shapes.ts";

export type HandlerDeps = {
  /** Null when SUPABASE_URL or the public key isn't set. */
  gate: SearchGate | null;
  /** Null when GEOAPIFY_API_KEY isn't set: every search is answered not_configured. */
  finder: PlaceFinder | null;
  log: (line: string) => void;
};

type Reply = { status: number; body: unknown };
const refuse = (code: ErrorCode): Reply => ({ status: STATUS[code], body: { error: code } });

/** The caller's token from Authorization: Bearer, or null. */
export function bearerFrom(request: Request): string | null {
  const match = /^Bearer\s+(\S+)\s*$/i.exec(request.headers.get("Authorization") ?? "");
  return match ? match[1] : null;
}

export async function handle(request: Request, deps: HandlerDeps): Promise<Response> {
  let reply: Reply;
  if (request.method !== "POST") {
    reply = refuse("method_not_allowed");
  } else {
    try {
      reply = await search(request, deps);
    } catch (error) {
      // Nothing above lets one through; if one comes, say only its kind.
      deps.log(`place-search: ${(error as Error)?.name ?? "error"}`);
      reply = refuse("server_error");
    }
  }
  const headers: Record<string, string> = {
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store",
  };
  if (reply.status === 405) headers["Allow"] = "POST";
  return new Response(JSON.stringify(reply.body), { status: reply.status, headers });
}

/**
 * Order of checks: the bearer (401), the body (400), the database's own
 * (401 signed out, 403 not in the group, 403 no Rounds+, 429 too many), the
 * key (503), then Geoapify (502).
 */
async function search(request: Request, deps: HandlerDeps): Promise<Reply> {
  const token = bearerFrom(request);
  if (token === null) return refuse("not_signed_in");
  const asked = requestFrom(await bodyFrom(request));
  if (asked === null) return refuse("bad_request");
  if (deps.gate === null) return refuse("not_configured");

  let limits;
  try {
    limits = await deps.gate.allow(token, asked.groupId);
  } catch (error) {
    if (!(error instanceof GateError)) throw error;
    const code = errorFor(error.code, error.status);
    if (code === "server_error") deps.log(`place-search: ${error.message}`);
    return refuse(code);
  }

  // Under two letters nothing is looked up (Decided 13).
  if (Array.from(asked.words).length < WORDS_MIN) return found([], asked.spot);
  if (deps.finder === null) return refuse("not_configured");

  try {
    const spot = asked.spot ?? await townSpot(asked, limits.addressMax, deps.finder, deps.log);
    const results = await deps.finder.find(
      cut(asked.words, limits.addressMax),
      { spot, country: asked.country },
      GEOAPIFY_LIMIT,
      SEARCH_TIMEOUT_MS,
    );
    const places = placesFrom(results, {
      box: asked.box,
      words: asked.words,
      nameMax: limits.nameMax,
      addressMax: limits.addressMax,
      max: RESULTS_MAX,
    });
    return found(places, spot);
  } catch (error) {
    if (!(error instanceof FinderError)) throw error;
    deps.log(`place-search: ${error.message}`);
    // A key Geoapify won't take is a setup problem, like a missing one.
    return refuse(error.failure === "key" ? "not_configured" : "search_unavailable");
  }
}

function found(results: unknown[], spot: Spot | null): Reply {
  return { status: 200, body: { results, spot } };
}

/**
 * The spot of the town the group's last address is in, found once for each
 * opening of the sheet: the phone sends the spot back after this. Without
 * one the search still runs, leaning toward the phone's country alone. Only
 * a key Geoapify won't take stops the search here.
 */
async function townSpot(
  asked: SearchRequest,
  addressMax: number,
  finder: PlaceFinder,
  log: (line: string) => void,
): Promise<Spot | null> {
  if (asked.near === null) return null;
  try {
    const results = await finder.find(
      cut(asked.near, addressMax),
      { spot: null, country: asked.country },
      1,
      SPOT_TIMEOUT_MS,
    );
    return spotOf(results);
  } catch (error) {
    if (!(error instanceof FinderError) || error.failure === "key") throw error;
    log(`place-search: the town's spot: ${error.message}`);
    return null;
  }
}

/** The JSON in the body, or null for anything that isn't JSON or is too big. */
async function bodyFrom(request: Request): Promise<unknown> {
  let text: string;
  try {
    text = await request.text();
  } catch {
    return null;
  }
  if (new TextEncoder().encode(text).length > BODY_MAX_BYTES) return null;
  try {
    return JSON.parse(text);
  } catch {
    return null;
  }
}
