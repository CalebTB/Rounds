import { assertEquals } from "jsr:@std/assert@1";
import { handle } from "./handler.ts";
import { StoreError } from "./host_store.ts";
import { ACCOUNT, EVENT_ID, FakeTurnstile, formBody, postCreate, SITE, world } from "./test_support.ts";

async function json(response: Response): Promise<unknown> {
  return JSON.parse(await response.text());
}

Deno.test("a signed-in host's event is checked with Turnstile, then made, and its code comes back", async () => {
  const { store, turnstile, deps } = world();
  const response = await handle(
    postCreate(formBody(), { Origin: SITE, Authorization: "Bearer good", "cf-connecting-ip": "203.0.113.5" }),
    deps,
  );
  assertEquals(response.status, 200);
  assertEquals(await json(response), { status: "made", event_id: EVENT_ID, code: "K7PQ2MXD" });
  assertEquals(turnstile!.asked, [{ token: "XXXX.DUMMY.TOKEN.XXXX", address: "203.0.113.5" }]);
  const [hostId, host, event, address] = store!.calls[0];
  assertEquals([hostId, address], [ACCOUNT, "203.0.113.5"]);
  assertEquals(host, { name: "Maya", birth_month: 3, birth_day: 14 });
  assertEquals(event.title, "Maya’s housewarming");
  assertEquals(event.starts_at, "2030-06-06T00:00:00.000Z");
  assertEquals(event.bring_list_on, true);
  assertEquals(response.headers.get("Access-Control-Allow-Origin"), SITE);
  assertEquals(response.headers.get("Cache-Control"), "no-store");
});

Deno.test("no host part is fine: an existing profile needs none", async () => {
  const { store, deps } = world();
  const body = formBody();
  delete body.host;
  assertEquals((await handle(postCreate(body), deps)).status, 200);
  assertEquals(store!.calls[0][1], { name: null, birth_month: null, birth_day: null });
});

Deno.test("with no access token, or a bad one, it is not_signed_in, 401, before Turnstile", async () => {
  const { store, turnstile, deps } = world();
  for (const headers of [{ Origin: SITE }, { Origin: SITE, Authorization: "Bearer bad" }] as Record<string, string>[]) {
    const response = await handle(postCreate(formBody(), headers), deps);
    assertEquals(response.status, 401);
    assertEquals(await json(response), { error: "not_signed_in" });
  }
  assertEquals(turnstile!.asked, []);
  assertEquals(store!.calls, []);
});

Deno.test("Turnstile saying no is turnstile_failed, 403; down is turnstile_unavailable, 502", async () => {
  let { store, deps } = world({ turnstile: new FakeTurnstile(false) });
  let response = await handle(postCreate(formBody()), deps);
  assertEquals([response.status, await json(response)], [403, { error: "turnstile_failed" }]);
  assertEquals(store!.calls, []);
  ({ store, deps } = world({ turnstile: new FakeTurnstile("down") }));
  response = await handle(postCreate(formBody()), deps);
  assertEquals([response.status, await json(response)], [502, { error: "turnstile_unavailable" }]);
  assertEquals(store!.calls, []);
});

Deno.test("a form of the wrong shape is bad_request before anything is asked", async () => {
  const { store, accounts, deps } = world();
  const event = formBody().event as Record<string, unknown>;
  const bad = [
    "not json",
    [],
    formBody({ action: "make" }),
    formBody({ turnstile: "" }),
    formBody({ event: null }),
    formBody({ event: { ...event, title: "  " } }),
    formBody({ event: { ...event, starts_at: null } }),
    formBody({ event: { ...event, starts_at: "2030-06-06" } }),
    formBody({ event: { ...event, starts_on: "2030-06-06", starts_at: undefined } }),
    formBody({ event: { ...event, id: "nope" } }),
    formBody({ event: { ...event, bring_list_on: "yes" } }),
    formBody({ host: { name: "Maya", birth_month: 13, birth_day: 1 } }),
    formBody({ host: "Maya" }),
  ];
  for (const body of bad) {
    const response = await handle(postCreate(body), deps);
    assertEquals(response.status, 400, JSON.stringify(body));
  }
  assertEquals(accounts!.asked, []);
  assertEquals(store!.calls, []);
});

Deno.test("the database's refusals map to their codes, logging nothing", async () => {
  const cases: Array<[string, number, string]> = [
    ["RD047", 429, "too_many_events"],
    ["RD052", 429, "too_many_tries"],
    ["RD002", 422, "profile_needed"],
    ["RD001", 401, "not_signed_in"],
    ["RD008", 409, "event_id_taken"],
    ["23514", 422, "invalid_event"],
  ];
  for (const [sqlstate, status, error] of cases) {
    const { store, deps, logs } = world();
    store!.failure = new StoreError("web_create_event", 400, sqlstate);
    const response = await handle(postCreate(formBody()), deps);
    assertEquals([response.status, await json(response)], [status, { error }]);
    assertEquals(logs, []);
  }
});

Deno.test("a database failure is server_error, logged without the form", async () => {
  const { store, deps, logs } = world();
  store!.failure = new StoreError("web_create_event", 503, null);
  const response = await handle(postCreate(formBody()), deps);
  assertEquals(response.status, 500);
  assertEquals(logs, ["host: rpc web_create_event answered 503"]);
});

Deno.test("a page on another site is refused; the preflight from the site allows Authorization", async () => {
  const { deps } = world();
  const response = await handle(postCreate(formBody(), { Origin: "https://evil.example", Authorization: "Bearer good" }), deps);
  assertEquals([response.status, await json(response)], [403, { error: "origin_not_allowed" }]);
  const preflight = await handle(
    new Request("http://localhost/functions/v1/host", { method: "OPTIONS", headers: { Origin: SITE } }),
    deps,
  );
  assertEquals(preflight.status, 204);
  assertEquals(preflight.headers.get("Access-Control-Allow-Headers"), "Content-Type, Authorization");
});

Deno.test("another method is 405; missing settings are not_configured, 503", async () => {
  let { deps } = world();
  const response = await handle(new Request("http://localhost/functions/v1/host", { headers: { Origin: SITE } }), deps);
  assertEquals([response.status, response.headers.get("Allow")], [405, "POST, OPTIONS"]);
  for (const missing of [{ store: null }, { turnstile: null }, { accounts: null }]) {
    ({ deps } = world(missing));
    assertEquals((await handle(postCreate(formBody()), deps)).status, 503);
  }
});
