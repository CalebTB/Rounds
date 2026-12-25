// The website's own request, held against this function's CORS answer: a
// header the answer doesn't name makes the browser drop the call before it
// is sent, and no test that skips the page would see it (Dec 25, 2026: the
// page also sent the project's key).

import { assertEquals } from "jsr:@std/assert@1";
import { handle } from "./handler.ts";
import { SITE, world } from "./test_support.ts";

/** The headers a browser sends across sites without asking first. */
const NEVER_ASKED = ["accept", "accept-language", "content-language"];

Deno.test("the page's create request is one the browser may send", async () => {
  const sent: Array<[string, RequestInit]> = [];
  const page = {
    Rounds: {
      config: { supabaseUrl: "https://project.example", supabaseKey: "sb_publishable_test", requestMs: 1000 },
      auth: { token: () => Promise.resolve("good") },
    } as Record<string, unknown>,
    setTimeout: globalThis.setTimeout.bind(globalThis),
    clearTimeout: globalThis.clearTimeout.bind(globalThis),
    fetch: (url: string, init: RequestInit) => {
      sent.push([url, init]);
      return Promise.resolve(new Response(JSON.stringify({ status: "made", event_id: "e", code: "K7PQ2MXD" })));
    },
  };
  (globalThis as unknown as { window: unknown }).window = page;
  await import("../../../web/js/format.js");
  await import("../../../web/js/api.js");
  await import("../../../web/js/store.js");

  const store = page.Rounds.store as { createEvent: (draft: unknown, captcha: string) => Promise<{ code: string }> };
  const draft = {
    id: "1d3f5a7c-9e2b-4d6f-8a1c-3e5f7a9b1c2d",
    title: "Party",
    date: "2030-06-06",
    startTime: "19:00",
    hostName: "Maya",
    slots: [],
  };
  assertEquals((await store.createEvent(draft, "token")).code, "K7PQ2MXD");
  const [url, init] = sent[0];
  assertEquals([url, init.method], ["https://project.example/functions/v1/host", "POST"]);

  const { deps } = world();
  const preflight = await handle(new Request(url, { method: "OPTIONS", headers: { Origin: SITE } }), deps);
  const named = (preflight.headers.get("Access-Control-Allow-Headers") ?? "").toLowerCase().split(", ");
  const asked = Object.keys(init.headers as Record<string, string>).map((name) => name.toLowerCase());
  assertEquals(asked.filter((name) => !NEVER_ASKED.includes(name) && !named.includes(name)), []);
});
