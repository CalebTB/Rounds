// Fakes shared by the tests: a gate and a finder that record each call and
// answer from a script, a fetch that records each call, and results shaped
// like Geoapify's. Not imported by the function. Nothing here calls out.

import type { Limits, SearchGate } from "./gate.ts";
import type { Bias, PlaceFinder, RawPlace } from "./geoapify.ts";
import type { HandlerDeps } from "./handler.ts";

export const GROUP = "3b1f0c52-9a7e-4d21-8c35-6e2f4a1b9d70";
export const CALLER = "the-callers-own-sign-in";
export const LIMITS: Limits = { nameMax: 60, addressMax: 200 };
export const USA = "United States of America";

/** A bar with an address: Geoapify's first line is its name. */
export const LANES: RawPlace = {
  name: "Riverside Lanes",
  result_type: "amenity",
  housenumber: "12",
  street: "Canal Street",
  city: "Springfield",
  state_code: "IL",
  postcode: "62701",
  country: USA,
  country_code: "us",
  lon: -89.650148,
  lat: 39.781721,
  formatted: `Riverside Lanes, 12 Canal Street, Springfield, IL 62701, ${USA}`,
  address_line1: "Riverside Lanes",
  address_line2: `12 Canal Street, Springfield, IL 62701, ${USA}`,
};

/** A house on a street. */
export const HOUSE: RawPlace = {
  result_type: "building",
  housenumber: "9",
  street: "Elm Road",
  city: "Springfield",
  country: USA,
  lon: -89.61,
  lat: 39.79,
  address_line1: "9 Elm Road",
  address_line2: `Springfield, IL 62704, ${USA}`,
};

/** A street the data has no houses for. */
export const STREET: RawPlace = {
  name: "Elm Street",
  result_type: "street",
  street: "Elm Street",
  city: "Shelbyville",
  country: USA,
  lon: -88.79,
  lat: 39.41,
  address_line1: "Elm Street",
  address_line2: `Shelbyville, IL 62565, ${USA}`,
};

/** A park: a name of its own and no street. */
export const PARK: RawPlace = {
  name: "Riverside Park",
  result_type: "amenity",
  city: "Springfield",
  country: USA,
  lon: -89.66,
  lat: 39.8,
  address_line1: "Riverside Park",
  address_line2: `Springfield, IL 62702, ${USA}`,
};

export const TOWN: RawPlace = {
  name: "Springfield",
  result_type: "city",
  city: "Springfield",
  country: USA,
  lon: -89.6501481,
  lat: 39.7817213,
  address_line1: "Springfield, IL",
  address_line2: USA,
};

export const STATE: RawPlace = {
  name: "Illinois",
  result_type: "state",
  country: USA,
  lon: -89.4,
  lat: 40.1,
  address_line1: "Illinois",
  address_line2: USA,
};

export class FakeGate implements SearchGate {
  calls: Array<{ token: string; groupId: string }> = [];
  limits: Limits = LIMITS;
  /** Thrown by allow when set. */
  failure: Error | null = null;

  allow(token: string, groupId: string): Promise<Limits> {
    this.calls.push({ token, groupId });
    return this.failure ? Promise.reject(this.failure) : Promise.resolve(this.limits);
  }
}

export type FindCall = { text: string; bias: Bias; limit: number; timeoutMs: number };

export class FakeFinder implements PlaceFinder {
  calls: FindCall[] = [];
  /** One answer for each call, in order: results, or an error to throw. */
  answers: Array<RawPlace[] | Error>;

  constructor(...answers: Array<RawPlace[] | Error>) {
    this.answers = answers;
  }

  find(text: string, bias: Bias, limit: number, timeoutMs: number): Promise<RawPlace[]> {
    this.calls.push({ text, bias, limit, timeoutMs });
    const next = this.answers.shift();
    if (next === undefined) return Promise.reject(new Error("unexpected find"));
    return next instanceof Error ? Promise.reject(next) : Promise.resolve(next);
  }
}

export function world(options: { gate?: FakeGate | null; finder?: FakeFinder | null } = {}) {
  const gate = options.gate === undefined ? new FakeGate() : options.gate;
  const finder = options.finder === undefined ? new FakeFinder([LANES]) : options.finder;
  const logs: string[] = [];
  const deps: HandlerDeps = { gate, finder, log: (line) => logs.push(line) };
  return { gate, finder, logs, deps };
}

export function searchBody(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return { group_id: GROUP, words: "river", box: "name", country: "us", ...overrides };
}

export function post(
  body: unknown,
  headers: Record<string, string> = { Authorization: `Bearer ${CALLER}` },
): Request {
  return new Request("http://localhost/functions/v1/place-search", {
    method: "POST",
    headers: { "Content-Type": "application/json", ...headers },
    body: typeof body === "string" ? body : JSON.stringify(body),
  });
}

export type FetchCall = { url: string; method: string; headers: Headers; body: string; signal: AbortSignal | null };

/** A fetch that records each call and answers from a script, in order. */
export function scriptedFetch(responses: Array<() => Response | Promise<Response>>) {
  const calls: FetchCall[] = [];
  const fetcher = ((input: string | URL | Request, init?: RequestInit) => {
    calls.push({
      url: String(input),
      method: init?.method ?? "GET",
      headers: new Headers(init?.headers),
      body: init?.body === undefined || init.body === null ? "" : String(init.body),
      signal: init?.signal ?? null,
    });
    const next = responses.shift();
    if (!next) throw new Error("unexpected fetch");
    return Promise.resolve().then(next);
  }) as typeof fetch;
  return { fetcher, calls };
}

export function jsonResponse(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });
}
