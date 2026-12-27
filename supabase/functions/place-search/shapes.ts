// The request's shape, checked before anything is asked of the database or
// of Geoapify. A part that is missing or the wrong shape makes the whole
// request a bad one; nothing here is logged.

import { SPOT_DECIMALS } from "./config.ts";

/** Which box of the Where sheet is being typed in. */
export type Box = "name" | "address";

/** A town's place on the map, rounded so it can't name a door. */
export type Spot = { lat: number; lon: number };

export type SearchRequest = {
  groupId: string;
  /** What was typed, trimmed, with every run of spaces one space. */
  words: string;
  box: Box;
  /** The country the phone is set to, two lower-case letters. */
  country: string;
  /** The group's last address, to find its town with. Null once a spot is known. */
  near: string | null;
  /** The spot an earlier answer gave back. */
  spot: Spot | null;
};

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const COUNTRY = /^[a-z]{2}$/i;
/** Longer than any words worth searching: Geoapify's own limit on its text. */
const TEXT_MAX = 1024;

/** One line of text: control characters become spaces, runs of spaces one, the ends trimmed. */
export function oneLine(text: string): string {
  // deno-lint-ignore no-control-regex
  return text.replace(/[\u0000-\u001f\u007f-\u009f\u2028\u2029]/g, " ").replace(/\s+/g, " ").trim();
}

/** A spot rounded to a town, or null when it isn't a place on the map. */
export function spotFrom(value: unknown): Spot | null {
  if (typeof value !== "object" || value === null) return null;
  const { lat, lon } = value as { lat?: unknown; lon?: unknown };
  if (typeof lat !== "number" || typeof lon !== "number") return null;
  if (!Number.isFinite(lat) || !Number.isFinite(lon)) return null;
  if (lat < -90 || lat > 90 || lon < -180 || lon > 180) return null;
  const round = (n: number) => Number(n.toFixed(SPOT_DECIMALS));
  return { lat: round(lat), lon: round(lon) };
}

/** The search asked for, or null when the body isn't one. */
export function requestFrom(body: unknown): SearchRequest | null {
  if (typeof body !== "object" || body === null || Array.isArray(body)) return null;
  const { group_id, words, box, country, near, spot } = body as Record<string, unknown>;

  if (typeof group_id !== "string" || !UUID.test(group_id)) return null;
  if (typeof words !== "string" || words.length > TEXT_MAX) return null;
  if (box !== "name" && box !== "address") return null;
  if (typeof country !== "string" || !COUNTRY.test(country)) return null;

  let nearText: string | null = null;
  if (near !== undefined && near !== null) {
    if (typeof near !== "string" || near.length > TEXT_MAX) return null;
    nearText = oneLine(near) || null;
  }

  let known: Spot | null = null;
  if (spot !== undefined && spot !== null) {
    known = spotFrom(spot);
    if (known === null) return null;
  }

  return {
    groupId: group_id.toLowerCase(),
    words: oneLine(words),
    box,
    country: country.toLowerCase(),
    // A spot already found is used as it is: the address isn't sent again.
    near: known === null ? nearText : null,
    spot: known,
  };
}
