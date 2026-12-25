import { assertEquals, assertRejects } from "jsr:@std/assert@1";
import { PostgrestGuestStore, StoreError } from "./guest_store.ts";
import { CODE, jsonResponse, scriptedFetch, SLOT, TOKEN } from "./test_support.ts";

const URL_ = "http://127.0.0.1:54321/";
const SECRET_KEY = "sb_secret_test_only";
const LEGACY_JWT = "header.payload.signature"; // three parts, as send-push's test; never a real-looking JWT

Deno.test("guest_event is called by rpc with the code, the token and the address", async () => {
  const page = { status: "unknown" };
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, page)]);
  const store = new PostgrestGuestStore(URL_, SECRET_KEY, fetcher);
  assertEquals(await store.event(CODE, TOKEN, "203.0.113.7"), page);
  assertEquals(calls[0].url, "http://127.0.0.1:54321/rest/v1/rpc/guest_event");
  assertEquals(calls[0].method, "POST");
  assertEquals(JSON.parse(calls[0].body), { code: CODE, guest_token: TOKEN, address: "203.0.113.7" });
  assertEquals(calls[0].headers.get("apikey"), SECRET_KEY);
  // A new secret key goes as apikey alone.
  assertEquals(calls[0].headers.has("Authorization"), false);
});

Deno.test("a legacy service_role JWT also goes as the bearer", async () => {
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, { status: "unknown" })]);
  await new PostgrestGuestStore(URL_, LEGACY_JWT, fetcher).event(CODE, null, "");
  assertEquals(calls[0].headers.get("Authorization"), `Bearer ${LEGACY_JWT}`);
  assertEquals(JSON.parse(calls[0].body).guest_token, null);
});

Deno.test("guest_answer gets every argument by name", async () => {
  const saved = { status: "saved" as const, guest_id: "g-1", token: TOKEN };
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, saved)]);
  const store = new PostgrestGuestStore(URL_, SECRET_KEY, fetcher);
  assertEquals(await store.answer(CODE, null, "Alex", "going", 2, "203.0.113.7"), saved);
  assertEquals(calls[0].url, "http://127.0.0.1:54321/rest/v1/rpc/guest_answer");
  assertEquals(JSON.parse(calls[0].body), {
    code: CODE,
    guest_token: null,
    name: "Alex",
    answer: "going",
    plus_ones: 2,
    address: "203.0.113.7",
  });
});

Deno.test("claim and unclaim call their functions; unclaim's empty answer is fine", async () => {
  const { fetcher, calls } = scriptedFetch([
    () => jsonResponse(200, { id: SLOT, label: "Ice" }),
    () => new Response(null, { status: 204 }),
  ]);
  const store = new PostgrestGuestStore(URL_, SECRET_KEY, fetcher);
  await store.claim(CODE, TOKEN, SLOT);
  await store.unclaim(CODE, TOKEN, SLOT);
  assertEquals(calls.map((c) => c.url.split("/").pop()), ["guest_claim_slot", "guest_unclaim_slot"]);
  assertEquals(JSON.parse(calls[1].body), { code: CODE, guest_token: TOKEN, slot_id: SLOT });
});

Deno.test("a refusal carries its SQLSTATE and never the arguments", async () => {
  const { fetcher } = scriptedFetch([
    () => jsonResponse(400, { code: "RD052", message: "too_many_guest_tries", details: null, hint: null }),
  ]);
  const error = await assertRejects(
    () => new PostgrestGuestStore(URL_, SECRET_KEY, fetcher).event(CODE, TOKEN, "203.0.113.7"),
    StoreError,
  );
  assertEquals(error.code, "RD052");
  assertEquals(error.status, 400);
  assertEquals(error.message, "rpc guest_event answered 400 RD052");
});

Deno.test("a failure with no JSON body has no SQLSTATE", async () => {
  const { fetcher } = scriptedFetch([() => new Response("bad gateway", { status: 502 })]);
  const error = await assertRejects(
    () => new PostgrestGuestStore(URL_, SECRET_KEY, fetcher).unclaim(CODE, TOKEN, SLOT),
    StoreError,
  );
  assertEquals(error.code, null);
  assertEquals(error.message, "rpc guest_unclaim_slot answered 502");
});

Deno.test("the limits are read from app_config", async () => {
  const { fetcher, calls } = scriptedFetch([
    () => jsonResponse(200, [{ key: "plus_ones_max", value: 5 }, { key: "guest_name_max_length", value: 40 }]),
  ]);
  const limits = await new PostgrestGuestStore(URL_, SECRET_KEY, fetcher).limits();
  assertEquals(limits, { name_max_length: 40, plus_ones_max: 5 });
  assertEquals(
    calls[0].url,
    "http://127.0.0.1:54321/rest/v1/app_config?select=key,value&key=in.(guest_name_max_length,plus_ones_max)",
  );
  assertEquals(calls[0].method, "GET");
});

Deno.test("a missing limit is an error, not a guess", async () => {
  const { fetcher } = scriptedFetch([() => jsonResponse(200, [{ key: "plus_ones_max", value: 5 }])]);
  await assertRejects(() => new PostgrestGuestStore(URL_, SECRET_KEY, fetcher).limits(), StoreError);
});

Deno.test("Sprint 18's calls go to their SQL functions with their arguments named", async () => {
  const { fetcher, calls } = scriptedFetch([
    () => jsonResponse(200, { status: "plain" }),
    () => jsonResponse(200, { status: "sent", email_code: "042917", event_title: "Picnic" }),
    () => jsonResponse(200, { status: "proven" }),
    () => jsonResponse(200, { status: "sent", email_code: "111111" }),
  ]);
  const store = new PostgrestGuestStore("http://kong:8000", "sb_secret_x", fetcher);
  assertEquals(await store.preview(CODE), { status: "plain" });
  assertEquals((await store.sendCode(CODE, TOKEN, "a@b.test", "203.0.113.1")).email_code, "042917");
  assertEquals(await store.checkCode(CODE, TOKEN, "a@b.test", "042917", "203.0.113.1"), { status: "proven" });
  assertEquals((await store.accountCode("acc-1", "a@b.test", "203.0.113.1")).email_code, "111111");
  assertEquals(calls.map((call) => call.url.replace("http://kong:8000/rest/v1/rpc/", "")), [
    "guest_preview",
    "guest_send_code",
    "guest_check_code",
    "account_send_code",
  ]);
  assertEquals(JSON.parse(calls[0].body), { code: CODE });
  assertEquals(JSON.parse(calls[1].body), { code: CODE, guest_token: TOKEN, email: "a@b.test", address: "203.0.113.1" });
  assertEquals(JSON.parse(calls[2].body), {
    code: CODE,
    guest_token: TOKEN,
    email: "a@b.test",
    email_code: "042917",
    address: "203.0.113.1",
  });
  assertEquals(JSON.parse(calls[3].body), { account_id: "acc-1", email: "a@b.test", address: "203.0.113.1" });
});
