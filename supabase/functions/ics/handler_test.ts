import { assertEquals, assertStringIncludes } from "jsr:@std/assert@1";
import type { Feed, FeedStore } from "./feed_store.ts";
import { handle, tokenFrom } from "./handler.ts";

const FEED: Feed = { display_name: "Caleb", events: [], birthdays: [] };

function deps(feeds: Record<string, Feed>, fail = false) {
  const asked: string[] = [];
  const store: FeedStore = {
    feed: (token) => {
      asked.push(token);
      if (fail) return Promise.reject(new Error("rpc calendar_feed answered 500"));
      return Promise.resolve(feeds[token] ?? null);
    },
  };
  return { asked, deps: { store, now: () => new Date("2026-12-02T10:00:00Z") } };
}

// Tokens shaped as the database makes them: 48 lowercase hex characters.
const GOOD = "0123456789abcdef0123456789abcdef0123456789abcdef";
const NOPE = "fedcba9876543210fedcba9876543210fedcba9876543210";

function request(path: string, method = "GET") {
  return new Request(`http://localhost${path}`, { method });
}

Deno.test("the token is the last path segment, without .ics", () => {
  assertEquals(tokenFrom(`/functions/v1/ics/${GOOD}.ics`), GOOD);
  assertEquals(tokenFrom(`/ics/${GOOD}.ics`), GOOD);
  assertEquals(tokenFrom(`/${GOOD}.ics`), GOOD);
  assertEquals(tokenFrom(`/ics/${GOOD}.ICS`), GOOD);
  assertEquals(tokenFrom(`/ics/${GOOD}.ics/`), GOOD);
});

Deno.test("a token that isn't 48 lowercase hex characters has no token", () => {
  assertEquals(tokenFrom("/ics/abc123.ics"), null);
  assertEquals(tokenFrom(`/ics/${GOOD.slice(1)}.ics`), null);
  assertEquals(tokenFrom(`/ics/${GOOD}0.ics`), null);
  assertEquals(tokenFrom(`/ics/${GOOD.toUpperCase()}.ics`), null);
  assertEquals(tokenFrom(`/ics/${GOOD.slice(1)}g.ics`), null);
  assertEquals(tokenFrom(`/ics/${GOOD.slice(1)}_.ics`), null);
});

Deno.test("a malformed path has no token", () => {
  assertEquals(tokenFrom("/"), null);
  assertEquals(tokenFrom("/ics"), null);
  assertEquals(tokenFrom("/ics/abc123"), null);
  assertEquals(tokenFrom("/ics/.ics"), null);
  assertEquals(tokenFrom("/ics/a%20b.ics"), null);
  assertEquals(tokenFrom("/ics/a.b.ics"), null);
  assertEquals(tokenFrom("/ics/%E0%A4%A.ics"), null);
});

Deno.test("an unknown token answers 404 with an empty body", async () => {
  const { asked, deps: d } = deps({});
  const response = await handle(request(`/ics/${NOPE}.ics`), d);
  assertEquals(response.status, 404);
  assertEquals(await response.text(), "");
  assertEquals(asked, [NOPE]);
});

Deno.test("a malformed token answers 404 without asking the store", async () => {
  const { asked, deps: d } = deps({ [GOOD]: FEED });
  for (const path of ["/ics/good.ics", "/ics/abc_DEF-123.ics", `/ics/${GOOD.slice(2)}.ics`]) {
    const response = await handle(request(path), d);
    assertEquals(response.status, 404);
    assertEquals(await response.text(), "");
  }
  assertEquals(asked, []);
});

Deno.test("a malformed path answers 404 without asking the store", async () => {
  const { asked, deps: d } = deps({});
  const response = await handle(request("/ics"), d);
  assertEquals(response.status, 404);
  assertEquals(await response.text(), "");
  assertEquals(asked, []);
});

Deno.test("a POST answers 405 without asking the store", async () => {
  const { asked, deps: d } = deps({ [GOOD]: FEED });
  const response = await handle(request(`/ics/${GOOD}.ics`, "POST"), d);
  assertEquals(response.status, 405);
  assertEquals(response.headers.get("Allow"), "GET, HEAD");
  await response.body?.cancel();
  assertEquals(asked, []);
});

Deno.test("a known token answers 200 with the calendar and its headers", async () => {
  const { deps: d } = deps({ [GOOD]: FEED });
  const response = await handle(request(`/functions/v1/ics/${GOOD}.ics`), d);
  assertEquals(response.status, 200);
  assertEquals(response.headers.get("Content-Type"), "text/calendar; charset=utf-8");
  assertEquals(response.headers.get("Cache-Control"), "private, max-age=900");
  const body = await response.text();
  assertStringIncludes(body, "BEGIN:VCALENDAR\r\n");
  assertStringIncludes(body, "END:VCALENDAR\r\n");
});

Deno.test("HEAD answers the headers with no body", async () => {
  const { deps: d } = deps({ [GOOD]: FEED });
  const response = await handle(request(`/ics/${GOOD}.ics`, "HEAD"), d);
  assertEquals(response.status, 200);
  assertEquals(response.headers.get("Content-Type"), "text/calendar; charset=utf-8");
  assertEquals(await response.text(), "");
});

Deno.test("a store failure answers 500 with an empty body", async () => {
  const { deps: d } = deps({}, true);
  const response = await handle(request(`/ics/${GOOD}.ics`), d);
  assertEquals(response.status, 500);
  assertEquals(await response.text(), "");
});
