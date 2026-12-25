import { assertEquals } from "jsr:@std/assert@1";
import { AuthAccountLookup } from "./account.ts";
import { jsonResponse, scriptedFetch } from "./test_support.ts";

const USER = "6f1c1a52-2f7e-4d5b-9a51-0c4f1e9b2d11";

Deno.test("a bearer token is checked with Auth, with the key, and gives the account's id", async () => {
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, { id: USER, email: "a@example.test" })]);
  const lookup = new AuthAccountLookup("http://kong:8000/", "service-key", fetcher);
  assertEquals(await lookup.idFor("Bearer the.jwt.here"), USER);
  assertEquals(calls[0].url, "http://kong:8000/auth/v1/user");
  assertEquals(calls[0].headers.get("Authorization"), "Bearer the.jwt.here");
  assertEquals(calls[0].headers.get("apikey"), "service-key");
});

Deno.test("no token, or not a bearer one, is nobody, without asking", async () => {
  const { fetcher, calls } = scriptedFetch([]);
  const lookup = new AuthAccountLookup("http://kong:8000", "k", fetcher);
  for (const value of [null, "", "Bearer ", "Basic abc", "the.jwt.here"]) {
    assertEquals(await lookup.idFor(value), null);
  }
  assertEquals(calls, []);
});

Deno.test("Auth turning the token down, or answering junk, is nobody", async () => {
  const { fetcher } = scriptedFetch([
    () => jsonResponse(401, { msg: "invalid JWT" }),
    () => jsonResponse(200, { id: "" }),
    () => new Response("not json", { status: 200 }),
  ]);
  const lookup = new AuthAccountLookup("http://kong:8000", "k", fetcher);
  assertEquals(await lookup.idFor("Bearer a"), null);
  assertEquals(await lookup.idFor("Bearer b"), null);
  assertEquals(await lookup.idFor("Bearer c"), null);
});

Deno.test("Auth that can't be reached is nobody", async () => {
  const lookup = new AuthAccountLookup("http://kong:8000", "k", () => Promise.reject(new Error("down")));
  assertEquals(await lookup.idFor("Bearer a"), null);
});
