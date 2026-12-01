import { assertEquals } from "jsr:@std/assert@1";
import { handle } from "./handler.ts";
import type { Summary } from "./send_pending.ts";

const SUMMARY: Summary = { claimed: 2, sent: 1, skipped: 1, gone: 0, failed: 0 };

function deps(secret: string | undefined) {
  const calls = { runs: 0 };
  return {
    calls,
    deps: {
      secret,
      run: () => {
        calls.runs++;
        return Promise.resolve(SUMMARY);
      },
    },
  };
}

function post(headers: Record<string, string> = {}, method = "POST") {
  return new Request("http://localhost/send-push", { method, headers, body: method === "GET" ? undefined : "{}" });
}

Deno.test("a call without the secret is refused and does nothing", async () => {
  const { calls, deps: d } = deps("right");
  const response = await handle(post(), d);
  assertEquals(response.status, 401);
  assertEquals(calls.runs, 0);
});

Deno.test("a call with the wrong secret is refused and does nothing", async () => {
  const { calls, deps: d } = deps("right");
  const response = await handle(post({ "x-send-push-secret": "wrong" }), d);
  assertEquals(response.status, 401);
  assertEquals(calls.runs, 0);
});

Deno.test("with no secret set, every call is refused", async () => {
  const { calls, deps: d } = deps(undefined);
  assertEquals((await handle(post({ "x-send-push-secret": "" }), d)).status, 401);
  assertEquals(calls.runs, 0);
});

Deno.test("the right secret runs one wake and answers its summary", async () => {
  const { calls, deps: d } = deps("right");
  const response = await handle(post({ "x-send-push-secret": "right" }), d);
  assertEquals(response.status, 200);
  assertEquals(await response.json(), SUMMARY);
  assertEquals(calls.runs, 1);
});

Deno.test("the right secret on a GET is refused as a method", async () => {
  const { calls, deps: d } = deps("right");
  assertEquals((await handle(post({ "x-send-push-secret": "right" }, "GET"), d)).status, 405);
  assertEquals(calls.runs, 0);
});

Deno.test("a wake that fails answers 500 without its message", async () => {
  const response = await handle(post({ "x-send-push-secret": "right" }), {
    secret: "right",
    run: () => Promise.reject(new Error("SUPABASE_URL is not set")),
  });
  assertEquals(response.status, 500);
  assertEquals(await response.json(), { error: "send_failed" });
});
