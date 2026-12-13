// Which web pages may call the function from a browser: the site at
// WEB_BASE, and nothing else. A call from another site's page is refused
// before anything is read; a call with no Origin (not a browser page) is
// let through, since the link code, the guest token and Turnstile are what
// guard the data.

/** The origins in WEB_BASE: one address, or several separated by commas. */
export function allowedOrigins(webBase: string | undefined): Set<string> {
  const origins = new Set<string>();
  for (const entry of (webBase ?? "").split(",")) {
    const trimmed = entry.trim();
    if (!trimmed) continue;
    try {
      const origin = new URL(trimmed).origin;
      if (origin !== "null") origins.add(origin);
    } catch {
      // Not an address: left out.
    }
  }
  return origins;
}

/**
 * The request headers a page may send: Content-Type, and the guest token
 * in X-Guest-Token (Sprint 18), so the token stays out of every URL.
 */
export const GUEST_HEADERS = "Content-Type, X-Guest-Token";

/** The CORS headers for an allowed origin; none for anything else. */
export function corsHeaders(
  origin: string | null,
  allowed: Set<string>,
  allowHeaders: string = GUEST_HEADERS,
): Record<string, string> {
  if (!origin || !allowed.has(origin)) return {};
  return {
    "Access-Control-Allow-Origin": origin,
    "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
    "Access-Control-Allow-Headers": allowHeaders,
    "Access-Control-Max-Age": "600",
    "Vary": "Origin",
  };
}
