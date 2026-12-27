import { assertEquals, assertRejects } from "jsr:@std/assert@1";
import { GateError, PostgrestSearchGate } from "./gate.ts";
import { CALLER, GROUP, jsonResponse, scriptedFetch } from "./test_support.ts";

const API = "http://supabase.test/";
// The project's public key, made up here.
const PUBLIC_KEY = "public-key-for-tests";
const ALLOWED = { place_name_max_length: 60, address_max_length: 200 };

Deno.test("it asks allow_place_search as the caller, with the public key", async () => {
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, ALLOWED)]);
  const limits = await new PostgrestSearchGate(API, PUBLIC_KEY, fetcher).allow(CALLER, GROUP);
  assertEquals(limits, { nameMax: 60, addressMax: 200 });
  assertEquals(calls.length, 1);
  assertEquals(calls[0].url, "http://supabase.test/rest/v1/rpc/allow_place_search");
  assertEquals(calls[0].method, "POST");
  assertEquals(calls[0].headers.get("apikey"), PUBLIC_KEY);
  assertEquals(calls[0].headers.get("authorization"), `Bearer ${CALLER}`);
  assertEquals(JSON.parse(calls[0].body), { group_id: GROUP });
});

Deno.test("it tells the database the group and nothing about the search", async () => {
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, ALLOWED)]);
  await new PostgrestSearchGate(API, PUBLIC_KEY, fetcher).allow(CALLER, GROUP);
  assertEquals(Object.keys(JSON.parse(calls[0].body)), ["group_id"]);
});

Deno.test("a refusal carries the database's SQLSTATE", async () => {
  const cases: Array<[number, unknown, string | null]> = [
    [400, { code: "RD006", message: "not_a_member" }, "RD006"],
    [400, { code: "RD105", message: "plus_only" }, "RD105"],
    [400, { code: "RD047", message: "too_many_writes", details: "place_searches" }, "RD047"],
    [400, { code: "RD001", message: "not_signed_in" }, "RD001"],
    [401, { code: "PGRST301", message: "JWT expired" }, "PGRST301"],
    [403, { code: "42501", message: "permission denied for function allow_place_search" }, "42501"],
    [500, "<html>", null],
    [404, {}, null],
  ];
  for (const [status, body, code] of cases) {
    const { fetcher } = scriptedFetch([
      () => typeof body === "string" ? new Response(body, { status }) : jsonResponse(status, body),
    ]);
    const error = await assertRejects(
      () => new PostgrestSearchGate(API, PUBLIC_KEY, fetcher).allow(CALLER, GROUP),
      GateError,
    );
    assertEquals([error.status, error.code], [status, code]);
  }
});

Deno.test("a database that can't be reached is a GateError with no status", async () => {
  const { fetcher } = scriptedFetch([() => {
    throw new TypeError("connection refused");
  }]);
  const error = await assertRejects(
    () => new PostgrestSearchGate(API, PUBLIC_KEY, fetcher).allow(CALLER, GROUP),
    GateError,
  );
  assertEquals([error.status, error.code, error.message], [0, null, "allow_place_search 0"]);
});

Deno.test("a yes without both lengths isn't taken as one", async () => {
  for (
    const body of [null, {}, { place_name_max_length: 60 }, { place_name_max_length: "60", address_max_length: 200 }, {
      place_name_max_length: 0,
      address_max_length: 200,
    }]
  ) {
    const { fetcher } = scriptedFetch([() => jsonResponse(200, body)]);
    await assertRejects(() => new PostgrestSearchGate(API, PUBLIC_KEY, fetcher).allow(CALLER, GROUP), GateError);
  }
});

Deno.test("the error's words never carry the caller's token", async () => {
  const { fetcher } = scriptedFetch([() => jsonResponse(401, { code: "PGRST301", message: `bad token ${CALLER}` })]);
  const error = await assertRejects(
    () => new PostgrestSearchGate(API, PUBLIC_KEY, fetcher).allow(CALLER, GROUP),
    GateError,
  );
  assertEquals(error.message, "allow_place_search 401 PGRST301");
});
