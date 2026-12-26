import { assertEquals, assertRejects } from "jsr:@std/assert@1";
import type { PassNotice } from "./notice.ts";
import { PostgrestPassStore, StoreError } from "./pass_store.ts";
import { jsonResponse, PURCHASE_UUID } from "./test_support.ts";

const NOTICE: PassNotice = {
  environment: "Production",
  original_transaction_id: "2000000000000001",
  product_id: "com.calebbyers.rounds.plus.1.yearly",
  token: PURCHASE_UUID,
  expires_at: "2027-12-24T21:00:00.000Z",
  revoked_at: null,
  signed_at: "2026-12-25T21:00:00.000Z",
  has_renewal: true,
  renews: true,
  grace_until: null,
  transaction_id: "2000000000000002",
  purchased_at: "2026-12-24T21:00:00.000Z",
  price_milli: 39990,
  currency: "USD",
};

function scripted(...responses: Array<Response | Error>) {
  const calls: Array<{ url: string; init: RequestInit }> = [];
  const fetcher = ((input: string | URL | Request, init?: RequestInit) => {
    calls.push({ url: String(input), init: init ?? {} });
    const next = responses.shift();
    return next instanceof Error || next === undefined
      ? Promise.reject(next ?? new Error("no more"))
      : Promise.resolve(next);
  }) as typeof fetch;
  return { calls, fetcher };
}

Deno.test("record calls record_plus_transaction with the function's own argument names", async () => {
  const { calls, fetcher } = scripted(jsonResponse(200, "recorded"));
  const store = new PostgrestPassStore("https://db.example.test/", "sb_secret_abc", fetcher);
  assertEquals(await store.record(NOTICE), "recorded");
  assertEquals(calls[0].url, "https://db.example.test/rest/v1/rpc/record_plus_transaction");
  assertEquals(calls[0].init.method, "POST");
  assertEquals(JSON.parse(calls[0].init.body as string), NOTICE);
  assertEquals(Object.keys(JSON.parse(calls[0].init.body as string)).sort(), [
    "currency",
    "environment",
    "expires_at",
    "grace_until",
    "has_renewal",
    "original_transaction_id",
    "price_milli",
    "product_id",
    "purchased_at",
    "renews",
    "revoked_at",
    "signed_at",
    "token",
    "transaction_id",
  ]);
});

Deno.test("a new secret key goes as apikey alone; a legacy JWT also as the bearer", async () => {
  const fresh = scripted(jsonResponse(200, "noted"));
  await new PostgrestPassStore("https://db.example.test", "sb_secret_abc", fresh.fetcher).record(NOTICE);
  const freshHeaders = fresh.calls[0].init.headers as Record<string, string>;
  assertEquals([freshHeaders.apikey, freshHeaders.Authorization], ["sb_secret_abc", undefined]);

  const legacy = scripted(jsonResponse(200, "noted"));
  await new PostgrestPassStore("https://db.example.test", "aaa.bbb.ccc", legacy.fetcher).record(NOTICE);
  const legacyHeaders = legacy.calls[0].init.headers as Record<string, string>;
  assertEquals([legacyHeaders.apikey, legacyHeaders.Authorization], ["aaa.bbb.ccc", "Bearer aaa.bbb.ccc"]);
});

Deno.test("every answer of the function is passed back", async () => {
  for (const outcome of ["recorded", "noted", "stale", "unknown_token", "unknown_product"]) {
    const { fetcher } = scripted(jsonResponse(200, outcome));
    assertEquals(await new PostgrestPassStore("https://db.example.test", "k", fetcher).record(NOTICE), outcome);
  }
});

Deno.test("a refusal from the database is a StoreError with its status and code", async () => {
  const { fetcher } = scripted(jsonResponse(400, { code: "23514", message: "plus_bad" }));
  const error = await assertRejects(
    () => new PostgrestPassStore("https://db.example.test", "k", fetcher).record(NOTICE),
    StoreError,
  );
  assertEquals([error.status, error.code], [400, "23514"]);

  const plain = scripted(new Response("upstream down", { status: 502 }));
  const second = await assertRejects(
    () => new PostgrestPassStore("https://db.example.test", "k", plain.fetcher).record(NOTICE),
    StoreError,
  );
  assertEquals([second.status, second.code], [502, null]);
});

Deno.test("no connection, or an answer that isn't one of the function's, is a StoreError", async () => {
  const down = scripted(new TypeError("network"));
  const first = await assertRejects(
    () => new PostgrestPassStore("https://db.example.test", "k", down.fetcher).record(NOTICE),
    StoreError,
  );
  assertEquals(first.status, 0);
  for (
    const body of [
      jsonResponse(200, "done"),
      jsonResponse(200, { status: "recorded" }),
      new Response("", { status: 200 }),
    ]
  ) {
    const odd = scripted(body);
    await assertRejects(
      () => new PostgrestPassStore("https://db.example.test", "k", odd.fetcher).record(NOTICE),
      StoreError,
    );
  }
});

Deno.test("the key is never in the error", async () => {
  const { fetcher } = scripted(jsonResponse(401, { code: "PGRST301", message: "bad key sb_secret_abc" }));
  const error = await assertRejects(
    () => new PostgrestPassStore("https://db.example.test", "sb_secret_abc", fetcher).record(NOTICE),
    StoreError,
  );
  assertEquals(error.message.includes("sb_secret_abc"), false);
});
