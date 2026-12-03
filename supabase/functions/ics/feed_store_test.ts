import { assertEquals, assertRejects } from "jsr:@std/assert@1";
import { PostgrestFeedStore } from "./feed_store.ts";

function fakeFetch(status: number, body: string) {
  const calls: { url: string; init: RequestInit }[] = [];
  const fetcher = ((url: string, init: RequestInit) => {
    calls.push({ url, init });
    return Promise.resolve(new Response(body, { status }));
  }) as unknown as typeof fetch;
  return { calls, fetcher };
}

Deno.test("calls calendar_feed by RPC with the token, as the service role", async () => {
  const { calls, fetcher } = fakeFetch(200, '{"display_name":"Caleb","events":[],"birthdays":[]}');
  const store = new PostgrestFeedStore("https://x.supabase.co/", "a.b.c", fetcher);
  const feed = await store.feed("tok");
  assertEquals(feed, { display_name: "Caleb", events: [], birthdays: [] });
  assertEquals(calls[0].url, "https://x.supabase.co/rest/v1/rpc/calendar_feed");
  assertEquals(calls[0].init.method, "POST");
  assertEquals(calls[0].init.body, '{"token":"tok"}');
  const headers = calls[0].init.headers as Record<string, string>;
  assertEquals(headers.apikey, "a.b.c");
  assertEquals(headers.Authorization, "Bearer a.b.c");
});

Deno.test("a new secret key goes as apikey alone", async () => {
  const { calls, fetcher } = fakeFetch(200, "null");
  await new PostgrestFeedStore("https://x.supabase.co", "sb_secret_abc", fetcher).feed("tok");
  const headers = calls[0].init.headers as Record<string, string>;
  assertEquals(headers.apikey, "sb_secret_abc");
  assertEquals(headers.Authorization, undefined);
});

Deno.test("an unknown token is null", async () => {
  const { fetcher } = fakeFetch(200, "null");
  assertEquals(await new PostgrestFeedStore("https://x.supabase.co", "k", fetcher).feed("tok"), null);
});

Deno.test("an error answer throws, without the token in the message", async () => {
  const { fetcher } = fakeFetch(500, "boom");
  const error = await assertRejects(() => new PostgrestFeedStore("https://x.supabase.co", "k", fetcher).feed("secret-tok"));
  assertEquals((error as Error).message, "ics: rpc calendar_feed answered 500");
});
