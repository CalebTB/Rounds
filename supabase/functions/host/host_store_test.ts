import { assertEquals, assertRejects } from "jsr:@std/assert@1";
import { PostgrestHostStore, StoreError } from "./host_store.ts";
import { EVENT_ID, jsonResponse, MADE, scriptedFetch } from "./test_support.ts";
import { eventFrom } from "./shapes.ts";

const EVENT = eventFrom({
  id: EVENT_ID,
  title: "Picnic",
  starts_at: "2030-06-06T17:00:00Z",
  time_zone: "America/Chicago",
})!;

Deno.test("web_create_event gets every field by name, with the service key", async () => {
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, MADE)]);
  const store = new PostgrestHostStore("http://kong:8000/", "sb_secret_x", fetcher);
  const made = await store.create("acc-1", { name: "Sam", birth_month: 3, birth_day: 14 }, EVENT, "203.0.113.1");
  assertEquals(made, MADE);
  assertEquals(calls[0].url, "http://kong:8000/rest/v1/rpc/web_create_event");
  assertEquals(calls[0].headers.get("apikey"), "sb_secret_x");
  assertEquals(calls[0].headers.get("Authorization"), null);
  assertEquals(JSON.parse(calls[0].body), {
    host_id: "acc-1",
    host_name: "Sam",
    host_birth_month: 3,
    host_birth_day: 14,
    address: "203.0.113.1",
    event_title: "Picnic",
    event_starts_at: "2030-06-06T17:00:00Z",
    event_time_zone: "America/Chicago",
    event_place_name: null,
    event_address: null,
    event_note: null,
    bring_list_on: false,
    new_event_id: EVENT_ID,
  });
});

Deno.test("a legacy service_role JWT also goes as the bearer", async () => {
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, MADE)]);
  await new PostgrestHostStore("http://kong:8000", "a.b.c", fetcher)
    .create("acc-1", { name: null, birth_month: null, birth_day: null }, EVENT, "");
  assertEquals(calls[0].headers.get("Authorization"), "Bearer a.b.c");
});

Deno.test("a refusal throws with its SQLSTATE only", async () => {
  const { fetcher } = scriptedFetch([() => jsonResponse(400, { code: "RD047", message: "too_many_writes" })]);
  const error = await assertRejects(() =>
    new PostgrestHostStore("http://kong:8000", "k", fetcher)
      .create("acc-1", { name: null, birth_month: null, birth_day: null }, EVENT, "")
  );
  assertEquals((error as StoreError).code, "RD047");
  assertEquals((error as StoreError).message, "rpc web_create_event answered 400 RD047");
});
