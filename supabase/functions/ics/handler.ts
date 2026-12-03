// The request: GET <...>/<token>.ics. The token in the link is the key, so
// there is no JWT. An unknown token and a malformed path both answer 404
// with an empty body, so a guess learns nothing. Never logs the token.

import type { FeedStore } from "./feed_store.ts";
import { buildCalendar } from "./ics_text.ts";

export type HandlerDeps = {
  store: FeedStore;
  now: () => Date;
};

const CALENDAR_HEADERS = {
  "Content-Type": "text/calendar; charset=utf-8",
  "Cache-Control": "private, max-age=900",
};

/**
 * The token from the path's last segment, which must end in .ics:
 * /functions/v1/ics/<token>.ics, /ics/<token>.ics and /<token>.ics all work.
 * Null for anything else.
 */
export function tokenFrom(pathname: string): string | null {
  const last = pathname.split("/").filter((segment) => segment !== "").pop();
  if (!last || !last.toLowerCase().endsWith(".ics")) return null;
  let token: string;
  try {
    token = decodeURIComponent(last.slice(0, -".ics".length));
  } catch {
    return null;
  }
  return /^[A-Za-z0-9_-]{1,256}$/.test(token) ? token : null;
}

export async function handle(request: Request, deps: HandlerDeps): Promise<Response> {
  if (request.method !== "GET" && request.method !== "HEAD") {
    return new Response(null, { status: 405, headers: { Allow: "GET, HEAD" } });
  }
  const token = tokenFrom(new URL(request.url).pathname);
  if (token === null) return new Response(null, { status: 404 });
  try {
    const feed = await deps.store.feed(token);
    if (feed === null) return new Response(null, { status: 404 });
    const body = buildCalendar(feed, deps.now());
    return new Response(request.method === "HEAD" ? null : body, { status: 200, headers: CALENDAR_HEADERS });
  } catch (error) {
    console.error(`ics: ${(error as Error).message}`);
    return new Response(null, { status: 500 });
  }
}
