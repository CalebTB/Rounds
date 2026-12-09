import { assertEquals, assertRejects } from "jsr:@std/assert@1";
import { jsonResponse, scriptedFetch } from "./test_support.ts";
import { CloudflareTurnstile, SITEVERIFY_URL } from "./turnstile.ts";

// Cloudflare's always-pass test secret: not a real one.
const SECRET = "1x0000000000000000000000000000000AA";

Deno.test("the token goes to siteverify with the secret and the address, as a form", async () => {
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, { success: true })]);
  const passed = await new CloudflareTurnstile(SECRET, fetcher).verify("tok", "203.0.113.7");
  assertEquals(passed, true);
  assertEquals(calls.length, 1);
  assertEquals(calls[0].url, SITEVERIFY_URL);
  assertEquals(calls[0].method, "POST");
  const form = new URLSearchParams(calls[0].body);
  assertEquals(form.get("secret"), SECRET);
  assertEquals(form.get("response"), "tok");
  assertEquals(form.get("remoteip"), "203.0.113.7");
});

Deno.test("with no address, no remoteip is sent", async () => {
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, { success: true })]);
  await new CloudflareTurnstile(SECRET, fetcher).verify("tok", "");
  assertEquals(new URLSearchParams(calls[0].body).has("remoteip"), false);
});

Deno.test("Cloudflare saying no is false", async () => {
  const { fetcher } = scriptedFetch([
    () => jsonResponse(200, { success: false, "error-codes": ["invalid-input-response"] }),
    () => jsonResponse(200, { success: "true" }),
    () => jsonResponse(200, {}),
  ]);
  const turnstile = new CloudflareTurnstile(SECRET, fetcher);
  assertEquals(await turnstile.verify("tok", ""), false);
  assertEquals(await turnstile.verify("tok", ""), false);
  assertEquals(await turnstile.verify("tok", ""), false);
});

Deno.test("an error status from Cloudflare throws, without the token or the secret", async () => {
  const { fetcher } = scriptedFetch([() => new Response("down", { status: 503 })]);
  const error = await assertRejects(() => new CloudflareTurnstile(SECRET, fetcher).verify("tok", ""));
  assertEquals((error as Error).message, "siteverify answered 503");
});
