// Fakes for the host function's tests: a store that records each call and
// answers from a script, plus the guest function's Turnstile, accounts and
// fetch fakes. Not imported by the function.

import { ACCOUNT, FakeAccounts, FakeTurnstile, SITE } from "../guest/test_support.ts";
import type { HandlerDeps } from "./handler.ts";
import type { HostStore, Made } from "./host_store.ts";
import type { EventForm, HostForm } from "./shapes.ts";

export { ACCOUNT, FakeAccounts, FakeTurnstile, SITE };
export { jsonResponse, scriptedFetch } from "../guest/test_support.ts";

export const EVENT_ID = "1d3f5a7c-9e2b-4d6f-8a1c-3e5f7a9b1c2d";
export const MADE: Made = { status: "made", event_id: EVENT_ID, code: "K7PQ2MXD" };

export class FakeHostStore implements HostStore {
  calls: Array<[string, HostForm, EventForm, string]> = [];
  failure: Error | null = null;

  create(hostId: string, host: HostForm, event: EventForm, address: string): Promise<Made> {
    this.calls.push([hostId, host, event, address]);
    if (this.failure) return Promise.reject(this.failure);
    return Promise.resolve(MADE);
  }
}

export function world(
  options: { store?: FakeHostStore | null; turnstile?: FakeTurnstile | null; accounts?: FakeAccounts | null } = {},
) {
  const store = options.store === undefined ? new FakeHostStore() : options.store;
  const turnstile = options.turnstile === undefined ? new FakeTurnstile() : options.turnstile;
  const accounts = options.accounts === undefined ? new FakeAccounts() : options.accounts;
  const logs: string[] = [];
  const deps: HandlerDeps = { store, turnstile, accounts, origins: new Set([SITE]), log: (line) => logs.push(line) };
  return { store, turnstile, accounts, logs, deps };
}

export function formBody(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    action: "create",
    turnstile: "XXXX.DUMMY.TOKEN.XXXX",
    event: {
      id: EVENT_ID,
      title: "Maya’s housewarming",
      starts_at: "2030-06-06T00:00:00.000Z",
      time_zone: "America/Chicago",
      place_name: "Maya’s new place",
      address: null,
      note: "Shoes off.",
      bring_list_on: true,
    },
    host: { name: "Maya", birth_month: 3, birth_day: 14 },
    ...overrides,
  };
}

export function postCreate(body: unknown, headers: Record<string, string> = { Origin: SITE, Authorization: "Bearer good" }) {
  return new Request("http://localhost/functions/v1/host", {
    method: "POST",
    headers: { "Content-Type": "application/json", ...headers },
    body: typeof body === "string" ? body : JSON.stringify(body),
  });
}
