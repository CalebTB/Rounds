import { assertEquals, assertRejects } from "jsr:@std/assert@1";
import { PhotoFilesError, SupabasePhotoFiles } from "./photo_files.ts";

const BASE = "https://project.supabase.co";
const PATHS = ["e/a.jpg", "e/a.small.jpg"];

function scripted(next: () => Response | Promise<Response>) {
  const calls: Array<{ url: string; method: string; headers: Record<string, string>; body: unknown }> = [];
  const fetcher = ((input: string | URL | Request, init?: RequestInit) => {
    calls.push({
      url: String(input),
      method: init?.method ?? "GET",
      headers: init?.headers as Record<string, string>,
      body: JSON.parse(String(init?.body)),
    });
    return Promise.resolve().then(next);
  }) as typeof fetch;
  return { calls, fetcher };
}

Deno.test("reads the list through the database's function", async () => {
  const { calls, fetcher } = scripted(() => Response.json(PATHS));
  assertEquals(await new SupabasePhotoFiles(`${BASE}/`, "a.b.c", fetcher).due(), PATHS);
  assertEquals(calls[0].url, `${BASE}/rest/v1/rpc/event_photo_files_due`);
  assertEquals(calls[0].headers["Authorization"], "Bearer a.b.c");
});

Deno.test("deletes through the Storage API, in the photos' bucket", async () => {
  const { calls, fetcher } = scripted(() => Response.json([]));
  await new SupabasePhotoFiles(BASE, "a.b.c", fetcher).remove(PATHS);
  assertEquals([calls[0].method, calls[0].url, calls[0].body], [
    "DELETE",
    `${BASE}/storage/v1/object/event-photos`,
    { prefixes: PATHS },
  ]);
});

Deno.test("crosses off what was deleted", async () => {
  const { calls, fetcher } = scripted(() => new Response(null, { status: 204 }));
  await new SupabasePhotoFiles(BASE, "a.b.c", fetcher).cleared(PATHS);
  assertEquals([calls[0].url, calls[0].body], [
    `${BASE}/rest/v1/rpc/event_photo_files_cleared`,
    { paths: PATHS },
  ]);
});

Deno.test("a new kind of key goes as apikey alone", async () => {
  const { calls, fetcher } = scripted(() => Response.json([]));
  await new SupabasePhotoFiles(BASE, "sb_key", fetcher).due();
  assertEquals(calls[0].headers["apikey"], "sb_key");
  assertEquals("Authorization" in calls[0].headers, false);
});

Deno.test("a refusal, an unreachable server and an odd answer all throw, naming the call", async () => {
  const cases: Array<() => Response | Promise<Response>> = [
    () => new Response("no", { status: 403 }),
    () => Promise.reject(new TypeError("offline")),
    () => Response.json({ not: "a list" }),
    () => Response.json([1]),
  ];
  for (const next of cases) {
    const { fetcher } = scripted(next);
    const error = await assertRejects(() => new SupabasePhotoFiles(BASE, "k", fetcher).due(), PhotoFilesError);
    assertEquals(error.call, "event_photo_files_due");
  }
});
