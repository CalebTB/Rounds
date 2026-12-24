import { assertEquals } from "jsr:@std/assert@1";
import { handle } from "./handler.ts";
import { StoreError } from "./guest_store.ts";
import {
  answerBody,
  CODE,
  FakeStore,
  FakeTurnstile,
  get,
  LIMITS,
  LIVE,
  NEW_TOKEN,
  post,
  SITE,
  SLOT,
  TOKEN,
  world,
} from "./test_support.ts";

async function json(response: Response): Promise<unknown> {
  return JSON.parse(await response.text());
}

// GET ------------------------------------------------------------------------

Deno.test("GET asks guest_event with the code, the token and the address, and adds the limits", async () => {
  const { store, deps } = world();
  const response = await handle(
    get("?code=k7pq-2mxd", { Origin: SITE, "X-Guest-Token": TOKEN, "x-forwarded-for": "10.0.0.1, 203.0.113.7" }),
    deps,
  );
  assertEquals(response.status, 200);
  assertEquals(await json(response), { ...LIVE, limits: LIMITS });
  assertEquals(store!.calls[0], { fn: "event", args: [CODE, TOKEN, "203.0.113.7"] });
  assertEquals(response.headers.get("Access-Control-Allow-Origin"), SITE);
  assertEquals(response.headers.get("Cache-Control"), "no-store");
  assertEquals(response.headers.get("Content-Type"), "application/json; charset=utf-8");
});

Deno.test("GET with a token of the wrong shape asks with no token", async () => {
  const { store, deps } = world();
  await handle(get(`?code=${CODE}`, { "X-Guest-Token": "nope" }), deps);
  assertEquals(store!.calls[0].args[1], null);
});

Deno.test("GET of an unknown or ended code passes the status on, with no limits", async () => {
  const { store, deps } = world();
  store!.page = { status: "ended" };
  const response = await handle(get(`?code=${CODE}`), deps);
  assertEquals(response.status, 200);
  assertEquals(await json(response), { status: "ended" });
});

Deno.test("GET of a code that can't be one is unknown without asking the database", async () => {
  const { store, deps } = world();
  for (const query of ["", "?code=", "?code=ABC", "?code=K7PQ2MX0", "?code=K7PQ2MXDQ"]) {
    const response = await handle(get(query), deps);
    assertEquals(response.status, 200);
    assertEquals(await json(response), { status: "unknown" });
  }
  assertEquals(store!.calls, []);
});

Deno.test("too many misses from an address is too_many_tries, 429", async () => {
  const { store, deps, logs } = world();
  store!.failure = new StoreError("guest_event", 400, "RD052");
  const response = await handle(get(`?code=${CODE}`), deps);
  assertEquals(response.status, 429);
  assertEquals(await json(response), { error: "too_many_tries" });
  assertEquals(logs, []);
});

Deno.test("a database failure is server_error, 500, logged without the code or token", async () => {
  const { store, deps, logs } = world();
  store!.failure = new StoreError("guest_event", 503, null);
  const response = await handle(get(`?code=${CODE}`, { "X-Guest-Token": TOKEN }), deps);
  assertEquals(response.status, 500);
  assertEquals(await json(response), { error: "server_error" });
  assertEquals(logs, ["guest: rpc guest_event answered 503"]);
  assertEquals(logs.some((line) => line.includes(CODE) || line.includes(TOKEN)), false);
});

Deno.test("a thrown non-database error is server_error too", async () => {
  const { store, deps, logs } = world();
  store!.failure = new TypeError("fetch failed");
  const response = await handle(get(`?code=${CODE}`), deps);
  assertEquals(response.status, 500);
  assertEquals(logs, ["guest: fetch failed"]);
});

// Origins and methods --------------------------------------------------------

Deno.test("a page on another site is refused before anything is read", async () => {
  const { store, deps } = world();
  const response = await handle(get(`?code=${CODE}`, { Origin: "https://evil.example" }), deps);
  assertEquals(response.status, 403);
  assertEquals(await json(response), { error: "origin_not_allowed" });
  assertEquals(response.headers.has("Access-Control-Allow-Origin"), false);
  assertEquals(store!.calls, []);
});

Deno.test("a call with no Origin, not from a browser page, is answered without CORS headers", async () => {
  const { deps } = world();
  const response = await handle(get(`?code=${CODE}`, {}), deps);
  assertEquals(response.status, 200);
  assertEquals(response.headers.has("Access-Control-Allow-Origin"), false);
});

Deno.test("the preflight from the site is 204 with the CORS headers", async () => {
  const { store, deps } = world();
  const response = await handle(
    new Request("http://localhost/functions/v1/guest", { method: "OPTIONS", headers: { Origin: SITE } }),
    deps,
  );
  assertEquals(response.status, 204);
  assertEquals(response.headers.get("Access-Control-Allow-Origin"), SITE);
  assertEquals(response.headers.get("Access-Control-Allow-Methods"), "GET, POST, OPTIONS");
  assertEquals(store!.calls, []);
});

Deno.test("another method is 405", async () => {
  const { deps } = world();
  const response = await handle(
    new Request("http://localhost/functions/v1/guest", { method: "DELETE", headers: { Origin: SITE } }),
    deps,
  );
  assertEquals(response.status, 405);
  assertEquals(response.headers.get("Allow"), "GET, POST, OPTIONS");
  assertEquals(await json(response), { error: "method_not_allowed" });
});

Deno.test("with no database settings every call is not_configured, 503", async () => {
  const { deps } = world({ store: null });
  assertEquals((await handle(get(`?code=${CODE}`), deps)).status, 503);
  const response = await handle(post(answerBody()), deps);
  assertEquals(response.status, 503);
  assertEquals(await json(response), { error: "not_configured" });
});

// Answer ---------------------------------------------------------------------

Deno.test("an answer is checked with Turnstile, then saved, and the new token comes back", async () => {
  const { store, turnstile, deps } = world();
  const response = await handle(post(answerBody(), { Origin: SITE, "cf-connecting-ip": "203.0.113.7" }), deps);
  assertEquals(response.status, 200);
  assertEquals(await json(response), { status: "saved", guest_id: "g-1", token: NEW_TOKEN });
  assertEquals(turnstile!.asked, [{ token: "XXXX.DUMMY.TOKEN.XXXX", address: "203.0.113.7" }]);
  assertEquals(store!.calls, [{ fn: "answer", args: [CODE, null, "Alex", "going", 1, "203.0.113.7"] }]);
});

Deno.test("a changed answer carries the guest's token", async () => {
  const { store, deps } = world();
  await handle(post(answerBody({ token: TOKEN, answer: "maybe", plus_ones: 0 })), deps);
  assertEquals(store!.calls[0].args.slice(0, 5), [CODE, TOKEN, "Alex", "maybe", 0]);
});

Deno.test("with no TURNSTILE_SECRET_KEY an answer is refused, not let through", async () => {
  const { store, deps } = world({ turnstile: null });
  const response = await handle(post(answerBody()), deps);
  assertEquals(response.status, 503);
  assertEquals(await json(response), { error: "not_configured" });
  assertEquals(store!.calls, []);
});

Deno.test("a Turnstile token Cloudflare turns down is turnstile_failed, 403, and nothing is saved", async () => {
  const { store, deps } = world({ turnstile: new FakeTurnstile(false) });
  const response = await handle(post(answerBody()), deps);
  assertEquals(response.status, 403);
  assertEquals(await json(response), { error: "turnstile_failed" });
  assertEquals(store!.calls, []);
});

Deno.test("Turnstile down is turnstile_unavailable, 502, and nothing is saved", async () => {
  const { store, deps, logs } = world({ turnstile: new FakeTurnstile("down") });
  const response = await handle(post(answerBody()), deps);
  assertEquals(response.status, 502);
  assertEquals(await json(response), { error: "turnstile_unavailable" });
  assertEquals(store!.calls, []);
  assertEquals(logs, ["guest: turnstile siteverify answered 503"]);
});

Deno.test("an answer missing a part, or with a part of the wrong shape, is bad_request before Turnstile", async () => {
  const bad = [
    answerBody({ name: "" }),
    answerBody({ name: "   " }),
    answerBody({ name: 7 }),
    answerBody({ name: "x".repeat(201) }),
    answerBody({ answer: "yes" }),
    answerBody({ plus_ones: -1 }),
    answerBody({ plus_ones: 1.5 }),
    answerBody({ turnstile: "" }),
    answerBody({ turnstile: undefined }),
    answerBody({ turnstile: "x".repeat(2049) }),
    answerBody({ token: "not-a-token" }),
    answerBody({ action: "dance" }),
    "not json",
    "[1, 2]",
    "null",
    JSON.stringify(answerBody({ name: "x".repeat(9000) })),
  ];
  for (const body of bad) {
    const { store, turnstile, deps } = world();
    const response = await handle(post(body), deps);
    assertEquals(response.status, 400, JSON.stringify(body).slice(0, 80));
    assertEquals(await json(response), { error: "bad_request" });
    assertEquals(store!.calls, []);
    assertEquals(turnstile!.asked, []);
  }
});

Deno.test("no plus_ones is 0", async () => {
  const { store, deps } = world();
  await handle(post(answerBody({ plus_ones: undefined, answer: "no" })), deps);
  assertEquals(store!.calls[0].args[4], 0);
});

Deno.test("an answer to a code that can't be one is unknown, before Turnstile", async () => {
  const { store, turnstile, deps } = world();
  const response = await handle(post(answerBody({ code: "nope" })), deps);
  assertEquals(response.status, 200);
  assertEquals(await json(response), { status: "unknown" });
  assertEquals(store!.calls, []);
  assertEquals(turnstile!.asked, []);
});

Deno.test("an answer to an ended link passes the status on", async () => {
  const { store, deps } = world();
  store!.saved = { status: "ended" };
  assertEquals(await json(await handle(post(answerBody()), deps)), { status: "ended" });
});

Deno.test("an answer once the event is over passes status over on, as 200", async () => {
  const { store, deps, logs } = world();
  store!.saved = { status: "over" };
  const response = await handle(post(answerBody()), deps);
  assertEquals(response.status, 200);
  assertEquals(await json(response), { status: "over" });
  assertEquals(logs, []);
});

Deno.test("the database's refusals of an answer map to their codes", async () => {
  const cases: Array<[string, number, string]> = [
    ["RD052", 429, "too_many_tries"],
    ["RD053", 429, "too_many_answers"],
    ["RD080", 409, "too_many_guests"],
    ["RD015", 409, "event_cancelled"],
    ["23514", 422, "invalid_answer"],
  ];
  for (const [sqlstate, status, error] of cases) {
    const store = new FakeStore();
    store.failure = new StoreError("guest_answer", 400, sqlstate);
    const { deps, logs } = world({ store });
    const response = await handle(post(answerBody()), deps);
    assertEquals(response.status, status, sqlstate);
    assertEquals(await json(response), { error });
    assertEquals(logs, []);
  }
});

// Claim and unclaim ----------------------------------------------------------

Deno.test("claim and unclaim call the store with the code, the token and the slot", async () => {
  const { store, turnstile, deps } = world();
  const claimed = await handle(post({ action: "claim", code: "k7pq 2mxd", token: TOKEN, slot_id: SLOT }), deps);
  assertEquals(claimed.status, 200);
  assertEquals(await json(claimed), { status: "claimed" });
  const unclaimed = await handle(post({ action: "unclaim", code: CODE, token: TOKEN, slot_id: SLOT }), deps);
  assertEquals(await json(unclaimed), { status: "unclaimed" });
  assertEquals(store!.calls, [
    { fn: "claim", args: [CODE, TOKEN, SLOT] },
    { fn: "unclaim", args: [CODE, TOKEN, SLOT] },
  ]);
  // No Turnstile on the bring list: the token is the key.
  assertEquals(turnstile!.asked, []);
});

Deno.test("claim needs a token and a slot id", async () => {
  for (
    const body of [
      { action: "claim", code: CODE, slot_id: SLOT },
      { action: "claim", code: CODE, token: TOKEN },
      { action: "unclaim", code: CODE, token: TOKEN, slot_id: "slot" },
    ]
  ) {
    const { store, deps } = world();
    const response = await handle(post(body), deps);
    assertEquals(response.status, 400);
    assertEquals(store!.calls, []);
  }
});

Deno.test("a claim on a code that can't be one is guest_not_found without asking", async () => {
  const { store, deps } = world();
  const response = await handle(post({ action: "claim", code: "nope", token: TOKEN, slot_id: SLOT }), deps);
  assertEquals(response.status, 404);
  assertEquals(await json(response), { error: "guest_not_found" });
  assertEquals(store!.calls, []);
});

Deno.test("the database's refusals of a claim map to their codes", async () => {
  const cases: Array<[string, number, string]> = [
    // RD054 isn't raised any more: anything unlisted is server_error.
    ["RD054", 500, "server_error"],
    ["RD055", 404, "guest_not_found"],
    ["RD040", 404, "slot_not_found"],
    ["RD015", 409, "event_cancelled"],
    ["RD039", 409, "bring_list_off"],
    ["RD042", 409, "already_claimed"],
    ["RD041", 409, "slot_taken"],
    ["RD043", 409, "not_your_slot"],
    ["P0001", 500, "server_error"],
  ];
  for (const [sqlstate, status, error] of cases) {
    const store = new FakeStore();
    store.failure = new StoreError("guest_claim_slot", 400, sqlstate);
    const { deps } = world({ store });
    const response = await handle(post({ action: "claim", code: CODE, token: TOKEN, slot_id: SLOT }), deps);
    assertEquals(response.status, status, sqlstate);
    assertEquals(await json(response), { error });
    assertEquals(response.headers.get("Access-Control-Allow-Origin"), SITE);
  }
});
