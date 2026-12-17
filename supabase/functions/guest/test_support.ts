// Fakes shared by the tests: a store that records each call and answers from
// a script, a Turnstile that says yes or no, and a fetch that records each
// call. Not imported by the function.

import type { AccountLookup } from "./account.ts";
import type { AnswerResult, CheckedCode, GuestPage, GuestStore, Limits, Preview, SentCode } from "./guest_store.ts";
import type { HandlerDeps } from "./handler.ts";
import type { Email, Mailer } from "./mailer.ts";
import type { Turnstile } from "./turnstile.ts";

export const SITE = "https://roundsapp.net";
export const CODE = "K7PQ2MXD";
export const TOKEN = "0123456789abcdef".repeat(4);
export const NEW_TOKEN = "fedcba9876543210".repeat(4);
export const SLOT = "6f1c1a52-2f7e-4d5b-9a51-0c4f1e9b2d11";
export const LIMITS: Limits = { name_max_length: 40, plus_ones_max: 5 };
export const EMAIL = "alex@example.test";
export const EMAIL_CODE = "042917";
export const ACCOUNT = "0b6a3c1e-7d2f-4e8a-9c3b-5f1d2e4a6b7c";

export const LIVE: GuestPage = {
  status: "live",
  event: { title: "Maya’s housewarming", time_zone: "America/Chicago", host_first_name: "Maya" },
  counts: { going: 11, maybe: 2 },
  guest: null,
  people: null,
  slots: null,
};

export type StoreCall = { fn: string; args: unknown[] };

export class FakeStore implements GuestStore {
  calls: StoreCall[] = [];
  page: GuestPage = LIVE;
  saved: AnswerResult = { status: "saved", guest_id: "g-1", token: NEW_TOKEN };
  previewed: Preview = { status: "live", title: "Maya’s housewarming" };
  sent: SentCode = { status: "sent", email_code: EMAIL_CODE, event_title: "Maya’s housewarming" };
  checked: CheckedCode = { status: "proven" };
  /** Thrown by every call when set. */
  failure: Error | null = null;

  private record(fn: string, args: unknown[]): void {
    this.calls.push({ fn, args });
    if (this.failure) throw this.failure;
  }

  event(...args: [string, string | null, string]): Promise<GuestPage> {
    this.record("event", args);
    return Promise.resolve(this.page);
  }

  answer(...args: [string, string | null, string, "going" | "maybe" | "no", number, string]): Promise<AnswerResult> {
    this.record("answer", args);
    return Promise.resolve(this.saved);
  }

  claim(...args: [string, string, string]): Promise<void> {
    this.record("claim", args);
    return Promise.resolve();
  }

  unclaim(...args: [string, string, string]): Promise<void> {
    this.record("unclaim", args);
    return Promise.resolve();
  }

  limits(): Promise<Limits> {
    this.record("limits", []);
    return Promise.resolve(LIMITS);
  }

  preview(...args: [string]): Promise<Preview> {
    this.record("preview", args);
    return Promise.resolve(this.previewed);
  }

  sendCode(...args: [string, string, string, string]): Promise<SentCode> {
    this.record("sendCode", args);
    return Promise.resolve(this.sent);
  }

  checkCode(...args: [string, string, string, string, string]): Promise<CheckedCode> {
    this.record("checkCode", args);
    return Promise.resolve(this.checked);
  }

  accountCode(...args: [string, string, string]): Promise<SentCode> {
    this.record("accountCode", args);
    return Promise.resolve({ status: "sent", email_code: EMAIL_CODE });
  }
}

/** A mailer that keeps what it was given, or fails. */
export class FakeMailer implements Mailer {
  sent: Email[] = [];
  constructor(private readonly works = true) {}

  send(email: Email): Promise<void> {
    if (!this.works) return Promise.reject(new Error("resend answered 500"));
    this.sent.push(email);
    return Promise.resolve();
  }
}

/** Accounts: "Bearer good" is ACCOUNT, anything else nobody. */
export class FakeAccounts implements AccountLookup {
  asked: Array<string | null> = [];

  idFor(authorization: string | null): Promise<string | null> {
    this.asked.push(authorization);
    return Promise.resolve(authorization === "Bearer good" ? ACCOUNT : null);
  }
}

export class FakeTurnstile implements Turnstile {
  asked: Array<{ token: string; address: string }> = [];
  constructor(private readonly verdict: boolean | "down" = true) {}

  verify(token: string, address: string): Promise<boolean> {
    this.asked.push({ token, address });
    if (this.verdict === "down") return Promise.reject(new Error("siteverify answered 503"));
    return Promise.resolve(this.verdict);
  }
}

export function world(
  options: {
    store?: FakeStore | null;
    turnstile?: FakeTurnstile | null;
    mailer?: FakeMailer | null;
    accounts?: FakeAccounts | null;
  } = {},
) {
  const store = options.store === undefined ? new FakeStore() : options.store;
  const turnstile = options.turnstile === undefined ? new FakeTurnstile() : options.turnstile;
  const mailer = options.mailer === undefined ? new FakeMailer() : options.mailer;
  const accounts = options.accounts === undefined ? new FakeAccounts() : options.accounts;
  const logs: string[] = [];
  const deps: HandlerDeps = {
    store,
    turnstile,
    origins: new Set([SITE]),
    mailer,
    accounts,
    log: (line) => logs.push(line),
  };
  return { store, turnstile, mailer, accounts, logs, deps };
}

export function get(query: string, headers: Record<string, string> = { Origin: SITE }): Request {
  return new Request(`http://localhost/functions/v1/guest${query}`, { headers });
}

export function post(body: unknown, headers: Record<string, string> = { Origin: SITE }): Request {
  return new Request("http://localhost/functions/v1/guest", {
    method: "POST",
    headers: { "Content-Type": "application/json", ...headers },
    body: typeof body === "string" ? body : JSON.stringify(body),
  });
}

export function answerBody(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    action: "answer",
    code: CODE,
    token: null,
    name: "Alex",
    answer: "going",
    plus_ones: 1,
    turnstile: "XXXX.DUMMY.TOKEN.XXXX",
    ...overrides,
  };
}

export type FetchCall = { url: string; method: string; headers: Headers; body: string };

/** A fetch that records each call and answers with the next of [responses]. */
export function scriptedFetch(responses: Array<() => Response>) {
  const calls: FetchCall[] = [];
  const fetcher = ((input: string | URL | Request, init?: RequestInit) => {
    calls.push({
      url: String(input),
      method: init?.method ?? "GET",
      headers: new Headers(init?.headers),
      body: init?.body === undefined || init.body === null ? "" : String(init.body),
    });
    const next = responses.shift();
    if (!next) throw new Error(`unexpected fetch ${String(input)}`);
    return Promise.resolve(next());
  }) as typeof fetch;
  return { fetcher, calls };
}

export function jsonResponse(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });
}
