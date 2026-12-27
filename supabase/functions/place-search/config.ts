// place-search's settings. The first three come from the Edge runtime's
// environment and are never written in the repo or logged.
//   SUPABASE_URL                    set by the Edge runtime
//   SUPABASE_ANON_KEY               set by the Edge runtime; on a project
//   (or SUPABASE_PUBLISHABLE_KEYS)  with the new API keys, the "default"
//                                   entry of this JSON object instead. The
//                                   public key: the caller's own token does
//                                   the asking, never the service key
//   GEOAPIFY_API_KEY                a function secret: the key of Rounds'
//                                   Geoapify account. Unset, every search is
//                                   answered not_configured, after the
//                                   caller has been checked
// The rest are fixed here: how the function asks Geoapify.

export type Config = {
  supabaseUrl: string | undefined;
  apiKey: string | undefined;
  geoapifyKey: string | undefined;
};

/** Geoapify's address autocomplete: one request is one credit. */
export const GEOAPIFY_URL = "https://api.geoapify.com/v1/geocode/autocomplete";
/** The most results the phone is given (places-1, Decided 13). */
export const RESULTS_MAX = 5;
/** Asked of Geoapify, so five are left after the ones left out. */
export const GEOAPIFY_LIMIT = 10;
/** The fewest letters that are searched (Decided 13). */
export const WORDS_MIN = 2;
/** How long one search waits for Geoapify before it gives up. */
export const SEARCH_TIMEOUT_MS = 4000;
/** How long finding the town's spot may take before the search goes on without it. */
export const SPOT_TIMEOUT_MS = 2000;
/** A spot is kept to this many decimals, about a kilometre: a town, not a door. */
export const SPOT_DECIMALS = 2;
/** Bigger than any real request: the last address is the longest part. */
export const BODY_MAX_BYTES = 8192;

/**
 * The key the API wants in its apikey header. SUPABASE_ANON_KEY on the
 * legacy keys; otherwise the "default" entry of SUPABASE_PUBLISHABLE_KEYS,
 * as apple-revoke reads it.
 */
export function apiKeyFrom(env: (name: string) => string | undefined): string | undefined {
  const anon = env("SUPABASE_ANON_KEY");
  if (anon) return anon;
  const publishable = env("SUPABASE_PUBLISHABLE_KEYS");
  if (!publishable) return undefined;
  try {
    const keys = JSON.parse(publishable) as Record<string, unknown>;
    const key = keys.default ?? Object.values(keys)[0];
    return typeof key === "string" && key !== "" ? key : undefined;
  } catch {
    return undefined;
  }
}

const set = (value: string | undefined) => value !== undefined && value.trim() !== "" ? value.trim() : undefined;

export function readConfig(env: (name: string) => string | undefined): Config {
  return {
    supabaseUrl: set(env("SUPABASE_URL")),
    apiKey: set(apiKeyFrom(env)),
    geoapifyKey: set(env("GEOAPIFY_API_KEY")),
  };
}
