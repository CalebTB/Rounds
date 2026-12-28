import { assertEquals, assertRejects } from "jsr:@std/assert@1";
import { PostgrestStore } from "./postgrest_store.ts";
import { jsonResponse, scriptedFetch } from "./test_support.ts";

const URL_ = "http://127.0.0.1:54321/";
const JWT_KEY = "header.payload.signature";
const NOW = () => new Date("2026-11-30T12:00:00Z");

Deno.test("claiming is one update that only takes rows still unpushed", async () => {
  const row = { id: "a", user_id: "u", kind: "event_new", event_id: null, data: {} };
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, [row])]);
  const rows = await new PostgrestStore(URL_, JWT_KEY, fetcher, NOW).claim(["a", "b"]);
  assertEquals(rows, [row]);
  const call = calls[0];
  assertEquals(call.init?.method, "PATCH");
  assertEquals(
    call.url,
    'http://127.0.0.1:54321/rest/v1/notifications?select=id,user_id,kind,event_id,actor_id,group_id,data&id=in.("a","b")&pushed_at=is.null',
  );
  assertEquals(call.init?.body, JSON.stringify({ pushed_at: "2026-11-30T12:00:00.000Z" }));
  assertEquals((call.init?.headers as Record<string, string>)["Prefer"], "return=representation");
});

Deno.test("claiming nothing asks nothing", async () => {
  const { fetcher, calls } = scriptedFetch([]);
  assertEquals(await new PostgrestStore(URL_, JWT_KEY, fetcher).claim([]), []);
  assertEquals(calls.length, 0);
});

Deno.test("a legacy JWT key is the bearer too; a new secret key goes as apikey alone", async () => {
  const legacy = scriptedFetch([() => jsonResponse(200, [])]);
  await new PostgrestStore(URL_, JWT_KEY, legacy.fetcher).unpushedIds(5);
  const legacyHeaders = legacy.calls[0].init?.headers as Record<string, string>;
  assertEquals(legacyHeaders["apikey"], JWT_KEY);
  assertEquals(legacyHeaders["Authorization"], `Bearer ${JWT_KEY}`);
  const modern = scriptedFetch([() => jsonResponse(200, [])]);
  await new PostgrestStore(URL_, "sb_secret_abc", modern.fetcher).unpushedIds(5);
  const modernHeaders = modern.calls[0].init?.headers as Record<string, string>;
  assertEquals(modernHeaders["apikey"], "sb_secret_abc");
  assertEquals(modernHeaders["Authorization"], undefined);
  assertEquals(
    modern.calls[0].url,
    "http://127.0.0.1:54321/rest/v1/notifications?select=id&pushed_at=is.null&order=created_at.asc,id.asc&limit=5",
  );
});

Deno.test("only active memberships are read, with muted and nudges_off (nudges-1)", async () => {
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, [])]);
  await new PostgrestStore(URL_, JWT_KEY, fetcher).memberships(["u1"]);
  assertEquals(calls[0].url, 'http://127.0.0.1:54321/rest/v1/memberships?select=user_id,group_id,muted,nudges_off&left_at=is.null&user_id=in.("u1")');
});

Deno.test("the settings read includes the chat switch", async () => {
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, [])]);
  await new PostgrestStore(URL_, JWT_KEY, fetcher).prefs(["u1"]);
  assertEquals(
    calls[0].url,
    'http://127.0.0.1:54321/rest/v1/notification_prefs?select=user_id,event_reminders,rsvp_nudges,chat_messages,balance_reminders&user_id=in.("u1")',
  );
});

Deno.test("a chat message's words are asked of the SQL, for either chat and the cards (chat-2)", async () => {
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, [{ id: "m1", body: "Hi" }])]);
  const bodies = await new PostgrestStore(URL_, JWT_KEY, fetcher).messageBodies(["m1", "m2", "m1"]);
  assertEquals([...bodies], [["m1", "Hi"]]);
  assertEquals(calls[0].url, "http://127.0.0.1:54321/rest/v1/rpc/push_message_texts");
  assertEquals(calls[0].init?.method, "POST");
  assertEquals(JSON.parse(String(calls[0].init?.body)), { message_ids: ["m1", "m2"] });
});

Deno.test("phones are read with their app version (chat-2)", async () => {
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, [])]);
  await new PostgrestStore(URL_, JWT_KEY, fetcher).devices(["u1"]);
  assertEquals(
    calls[0].url,
    'http://127.0.0.1:54321/rest/v1/device_tokens?select=token,user_id,platform,time_zone,app_version&user_id=in.("u1")',
  );
});

Deno.test("the first app version with crew pushes is read from app_config (chat-2)", async () => {
  const { fetcher, calls } = scriptedFetch([
    () => jsonResponse(200, [{ value: "1.6.0" }]),
    () => jsonResponse(200, []),
  ]);
  const store = new PostgrestStore(URL_, JWT_KEY, fetcher);
  assertEquals(await store.crewPushesMinVersion(), "1.6.0");
  assertEquals(
    calls[0].url,
    "http://127.0.0.1:54321/rest/v1/app_config?select=value&key=eq.crew_pushes_min_app_version",
  );
  assertEquals(await store.crewPushesMinVersion(), null, "not set");
});

Deno.test("the first app version with the birthday plan's pushes is read from app_config (bday-1)", async () => {
  const { fetcher, calls } = scriptedFetch([
    () => jsonResponse(200, [{ value: "1.7.0" }]),
    () => jsonResponse(200, [{ value: 7 }]),
  ]);
  const store = new PostgrestStore(URL_, JWT_KEY, fetcher);
  assertEquals(await store.birthdayPlanMinVersion(), "1.7.0");
  assertEquals(
    calls[0].url,
    "http://127.0.0.1:54321/rest/v1/app_config?select=value&key=eq.birthday_plan_min_app_version",
  );
  assertEquals(await store.birthdayPlanMinVersion(), null, "not a string");
});

Deno.test("the first app version sent the push about a split of the pass is read from app_config (plus-3)", async () => {
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, [{ value: "2.0.0" }]), () => jsonResponse(200, [])]);
  const store = new PostgrestStore(URL_, JWT_KEY, fetcher);
  assertEquals(await store.passSplitMinVersion(), "2.0.0");
  assertEquals(
    calls[0].url,
    "http://127.0.0.1:54321/rest/v1/app_config?select=value&key=eq.pass_split_min_app_version",
  );
  assertEquals(await store.passSplitMinVersion(), null, "not set");
});

Deno.test("no message ids asks nothing", async () => {
  const { fetcher, calls } = scriptedFetch([]);
  assertEquals((await new PostgrestStore(URL_, JWT_KEY, fetcher).messageBodies([])).size, 0);
  assertEquals(calls.length, 0);
});

Deno.test("a dead token is deleted by its value", async () => {
  const { fetcher, calls } = scriptedFetch([() => new Response(null, { status: 204 })]);
  await new PostgrestStore(URL_, JWT_KEY, fetcher).forgetToken("abc:DEF-1_2");
  assertEquals(calls[0].init?.method, "DELETE");
  assertEquals(calls[0].url, "http://127.0.0.1:54321/rest/v1/device_tokens?token=eq.abc%3ADEF-1_2");
});

Deno.test("an error names the table and status, never the filter or key", async () => {
  const { fetcher } = scriptedFetch([() => jsonResponse(500, { message: "boom" })]);
  const error = await assertRejects(() => new PostgrestStore(URL_, JWT_KEY, fetcher).devices(["u1"]));
  assertEquals((error as Error).message, "send-push: GET device_tokens answered 500");
});

Deno.test("guest reach is asked of the SQL, and one-offs are left out of the event groups (Sprint 17)", async () => {
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, []), () => jsonResponse(200, [])]);
  const store = new PostgrestStore(URL_, JWT_KEY, fetcher);
  await store.guestReach(["e1", "e1", "e2"]);
  assertEquals(calls[0].url, "http://127.0.0.1:54321/rest/v1/rpc/event_guest_reach");
  assertEquals(calls[0].init?.method, "POST");
  assertEquals(JSON.parse(String(calls[0].init?.body)), { event_ids: ["e1", "e2"] });
  await store.eventGroups(["e1"]);
  assertEquals(calls[1].url, 'http://127.0.0.1:54321/rest/v1/events?select=id,group_id&group_id=not.is.null&id=in.("e1")');
  assertEquals((await store.guestReach([])).length, 0);
});

Deno.test("the answers of a change's or a cancel's people are read from rsvps (notify-1)", async () => {
  const answer = { event_id: "e1", user_id: "u1", response: "maybe" };
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, [answer])]);
  const store = new PostgrestStore(URL_, JWT_KEY, fetcher);
  assertEquals(await store.answers(["e1", "e1"], ["u1", "u2"]), [answer]);
  assertEquals(
    calls[0].url,
    'http://127.0.0.1:54321/rest/v1/rsvps?select=event_id,user_id,response&event_id=in.("e1")&user_id=in.("u1","u2")',
  );
  assertEquals(await store.answers([], ["u1"]), []);
  assertEquals(await store.answers(["e1"], []), []);
  assertEquals(calls.length, 1);
});

Deno.test("the first app version that draws buttons on a push is read from app_config (act-1)", async () => {
  const { fetcher, calls } = scriptedFetch([
    () => jsonResponse(200, [{ value: "2.0.0" }]),
    () => jsonResponse(200, []),
  ]);
  const store = new PostgrestStore(URL_, JWT_KEY, fetcher);
  assertEquals(await store.pushButtonsMinVersion(), "2.0.0");
  assertEquals(
    calls[0].url,
    "http://127.0.0.1:54321/rest/v1/app_config?select=value&key=eq.push_buttons_min_app_version",
  );
  assertEquals(await store.pushButtonsMinVersion(), null, "not set");
});

Deno.test("headcounts are read by their cards' messages, with whether each is open (act-1)", async () => {
  const { fetcher, calls } = scriptedFetch([
    () =>
      jsonResponse(200, [
        { id: "h1", message_id: "m1", closed_at: null },
        { id: "h2", message_id: "m2", closed_at: "2026-12-25T18:00:00Z" },
      ]),
  ]);
  const store = new PostgrestStore(URL_, JWT_KEY, fetcher);
  assertEquals(
    await store.headcounts(["m1", "m2", "m3"]),
    new Map([["m1", { id: "h1", open: true }], ["m2", { id: "h2", open: false }]]),
  );
  assertEquals(
    calls[0].url,
    'http://127.0.0.1:54321/rest/v1/headcounts?select=id,message_id,closed_at&message_id=in.("m1","m2","m3")',
  );
  assertEquals(await store.headcounts([]), new Map(), "no cards asks nothing");
  assertEquals(calls.length, 1);
});

Deno.test("the first app version that opens an ask for photos is read from app_config (photos-2)", async () => {
  const { fetcher, calls } = scriptedFetch([
    () => jsonResponse(200, [{ value: "2.0.0" }]),
    () => jsonResponse(200, []),
  ]);
  const store = new PostgrestStore(URL_, JWT_KEY, fetcher);
  assertEquals(await store.photoAskMinVersion(), "2.0.0");
  assertEquals(
    calls[0].url,
    "http://127.0.0.1:54321/rest/v1/app_config?select=value&key=eq.photo_ask_min_app_version",
  );
  assertEquals(await store.photoAskMinVersion(), null, "not set");
});
