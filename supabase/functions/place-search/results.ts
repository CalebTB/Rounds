// Turns Geoapify's results into what the Where sheet shows and saves: a
// name, an address and whether it's a place or a street. Nothing here
// calls out or keeps anything.
//
// A place (a bar, a park, a town) has its own name; its address is the rest.
// A street is named by its first line, "12 Canal Street", and its address
// starts with that line: "12 Canal Street, Springfield, IL 62701". So for a
// street, the address less the name and its comma is the town's line.
//
// The address is Geoapify's own, written the way that country writes one,
// less the country at its end (places-1, Decided 11).

import type { RawPlace } from "./geoapify.ts";
import { type Box, oneLine, type Spot, spotFrom } from "./shapes.ts";

export type Kind = "place" | "street";
export type Place = { name: string; address: string; kind: Kind };

export type Cuts = {
  box: Box;
  /** What was typed, to keep a house number the data doesn't have. */
  words: string;
  nameMax: number;
  addressMax: number;
  max: number;
};

/** Too wide to be where an event is. A town or a part of one is kept. */
const TOO_WIDE = new Set(["country", "state", "county", "postcode"]);

/** One clean line: no control or direction-override characters, as an event's text rules ask. */
function clean(value: unknown): string {
  return typeof value === "string" ? oneLine(value.replace(/[\u202a-\u202e\u2066-\u2069]/g, "")) : "";
}

/** The first max characters, as the database counts them, with no space or comma left at the end. */
export function cut(text: string, max: number): string {
  const letters = Array.from(text);
  if (letters.length <= max) return text;
  return letters.slice(0, max).join("").replace(/[\s,]+$/, "");
}

/** The line without the country at its end; nothing when it is only the country. */
function withoutCountry(line: string, country: string): string {
  if (country === "") return line;
  if (line === country) return "";
  return line.endsWith(`, ${country}`) ? line.slice(0, -(country.length + 2)) : line;
}

/**
 * A house number typed with a street: before it ("12 canal st"), or after
 * it where that is how it's written ("kanalstrasse 12"). Null when the
 * words have none.
 */
export function typedNumber(words: string): { number: string; before: boolean } | null {
  const first = words.split(",")[0].trim();
  const before = /^(\d{1,6}[a-z]?)\s+\S/i.exec(first);
  if (before) return { number: before[1], before: true };
  const after = /\S\s+(\d{1,4}[a-z]?)$/i.exec(first);
  return after ? { number: after[1], before: false } : null;
}

/** The street's line with the typed number, unless the line already has it. */
function withNumber(line: string, words: string): string {
  const typed = typedNumber(words);
  if (typed === null) return line;
  const has = line.toLowerCase().split(/[\s,]+/).includes(typed.number.toLowerCase());
  if (has) return line;
  return typed.before ? `${typed.number} ${line}` : `${line} ${typed.number}`;
}

function placeFrom(raw: RawPlace, cuts: Cuts): Place | null {
  const type = clean(raw.result_type);
  if (TOO_WIDE.has(type)) return null;

  const street = clean(raw.street);
  // The address box asks for streets: a result with none is left out.
  if (cuts.box === "address" && street === "") return null;

  const ownName = clean(raw.name);
  const line1 = clean(raw.address_line1) || ownName;
  const rest = withoutCountry(clean(raw.address_line2), clean(raw.country));
  if (line1 === "") return null;

  const join = (...parts: string[]) => parts.filter(Boolean).join(", ");
  const named = ownName !== "" && ownName !== street;

  let place: Place;
  if (named && (type === "amenity" || (street !== "" && line1 === ownName))) {
    // A place with a name of its own: the address is the rest.
    place = { name: ownName, address: line1 === ownName ? rest : join(line1, rest), kind: "place" };
  } else if (street !== "") {
    // A street, or a house on one. Some streets are in the data without
    // every house: a number that was typed is never dropped (Decided 12).
    const line = clean(raw.housenumber) === "" ? withNumber(line1, cuts.words) : line1;
    place = { name: line, address: join(line, rest), kind: "street" };
  } else {
    // A town, or a part of one: "Springfield" at "Springfield, IL".
    place = { name: ownName || line1, address: join(line1, rest), kind: "place" };
  }

  const name = cut(place.name, cuts.nameMax);
  return name === "" ? null : { name, address: cut(place.address, cuts.addressMax), kind: place.kind };
}

/** Up to max places, in Geoapify's order, with none said twice. */
export function placesFrom(results: RawPlace[], cuts: Cuts): Place[] {
  const places: Place[] = [];
  const seen = new Set<string>();
  for (const raw of results) {
    const place = placeFrom(raw, cuts);
    if (place === null) continue;
    const key = `${place.name.toLowerCase()}|${place.address.toLowerCase()}`;
    if (seen.has(key)) continue;
    seen.add(key);
    places.push(place);
    if (places.length === cuts.max) break;
  }
  return places;
}

/** The first result's place on the map, rounded to a town. */
export function spotOf(results: RawPlace[]): Spot | null {
  for (const raw of results) {
    const spot = spotFrom({ lat: raw.lat, lon: raw.lon });
    if (spot !== null) return spot;
  }
  return null;
}
