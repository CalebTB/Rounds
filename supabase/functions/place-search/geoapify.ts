// Geoapify's address autocomplete, the only place the function calls out
// to. It is sent the text to look for, a lean (bias) and the key, and
// nothing else: no name, no account, no header of the phone's. Geoapify sees
// this server's network address, never the phone's. An error from here
// never carries the URL, which holds the key and the text.

import { GEOAPIFY_URL } from "./config.ts";
import type { Spot } from "./shapes.ts";

/** Where results lean: toward a town's spot when there is one, and toward a country. */
export type Bias = { spot: Spot | null; country: string };

/** One of Geoapify's results, as it sent it. results.ts reads what it needs. */
export type RawPlace = Record<string, unknown>;

/** key: Geoapify won't take the key. quota: too many requests. unavailable: anything else. */
export type FinderFailure = "key" | "quota" | "unavailable";

export class FinderError extends Error {
  constructor(readonly failure: FinderFailure, why: string) {
    super(`geoapify ${why}`);
  }
}

export interface PlaceFinder {
  /** Up to limit results for the text, or a FinderError. Gives up after timeoutMs. */
  find(text: string, bias: Bias, limit: number, timeoutMs: number): Promise<RawPlace[]>;
}

/**
 * The bias parameter. Always sent: with none, Geoapify leans toward the
 * country of the caller's network address, which is this server's. It is a
 * lean, never a filter, so a place anywhere can still be found. Geoapify
 * writes a spot as lon,lat and takes one bias of each kind, joined by "|".
 */
export function biasText(bias: Bias): string {
  const country = `countrycode:${bias.country}`;
  return bias.spot ? `proximity:${bias.spot.lon},${bias.spot.lat}|${country}` : country;
}

export class GeoapifyFinder implements PlaceFinder {
  constructor(private readonly key: string, private readonly fetcher: typeof fetch = fetch) {}

  async find(text: string, bias: Bias, limit: number, timeoutMs: number): Promise<RawPlace[]> {
    const query = new URLSearchParams({
      text,
      // Set because Geoapify's pages disagree on the default.
      format: "json",
      limit: String(limit),
      bias: biasText(bias),
      apiKey: this.key,
    });
    let response: Response;
    try {
      response = await this.fetcher(`${GEOAPIFY_URL}?${query}`, {
        headers: { Accept: "application/json" },
        signal: AbortSignal.timeout(timeoutMs),
      });
    } catch (error) {
      const name = (error as Error)?.name;
      throw new FinderError(
        "unavailable",
        name === "TimeoutError" || name === "AbortError" ? "timed out" : "unreachable",
      );
    }
    if (!response.ok) {
      await response.body?.cancel();
      if (response.status === 401 || response.status === 403) {
        throw new FinderError("key", `refused the key (${response.status})`);
      }
      if (response.status === 429) throw new FinderError("quota", "is over its quota (429)");
      throw new FinderError("unavailable", `answered ${response.status}`);
    }
    let body: { results?: unknown } | null;
    try {
      body = await response.json();
    } catch {
      body = null;
    }
    if (!body || !Array.isArray(body.results)) throw new FinderError("unavailable", "sent no results list");
    return body.results.filter((item): item is RawPlace => typeof item === "object" && item !== null);
  }
}
