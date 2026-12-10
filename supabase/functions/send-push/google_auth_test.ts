import { assertEquals } from "jsr:@std/assert@1";
import { FCM_SCOPE, GoogleAccessTokens, signedJwt } from "./google_auth.ts";
import { jsonResponse, scriptedFetch, throwawayAccount } from "./test_support.ts";

function decode(part: string): Record<string, unknown> {
  return JSON.parse(atob(part.replace(/-/g, "+").replace(/_/g, "/")));
}

function bytes(base64url: string): Uint8Array<ArrayBuffer> {
  const binary = atob(base64url.replace(/-/g, "+").replace(/_/g, "/"));
  return Uint8Array.from(binary, (c) => c.charCodeAt(0));
}

Deno.test("the JWT asks for FCM's scope and is signed with the account's key", async () => {
  const { account, publicKey } = await throwawayAccount();
  const jwt = await signedJwt(account, "https://oauth2.googleapis.com/token", 1_800_000_000);
  const [header, claims, signature] = jwt.split(".");
  assertEquals(decode(header), { alg: "RS256", typ: "JWT" });
  assertEquals(decode(claims), {
    iss: account.client_email,
    scope: FCM_SCOPE,
    aud: "https://oauth2.googleapis.com/token",
    iat: 1_800_000_000,
    exp: 1_800_003_600,
  });
  const valid = await crypto.subtle.verify(
    "RSASSA-PKCS1-v1_5",
    publicKey,
    bytes(signature),
    new TextEncoder().encode(`${header}.${claims}`),
  );
  assertEquals(valid, true);
});

Deno.test("an access token is fetched once and kept until a minute before it ends", async () => {
  const { account } = await throwawayAccount();
  const { fetcher, calls } = scriptedFetch([
    () => jsonResponse(200, { access_token: "first", expires_in: 3600 }),
    () => jsonResponse(200, { access_token: "second", expires_in: 3600 }),
  ]);
  let now = 1_800_000_000_000;
  const tokens = new GoogleAccessTokens(account, fetcher, () => now);
  assertEquals(await tokens.token(), "first");
  now += 3_500_000;
  assertEquals(await tokens.token(), "first");
  now += 100_000;
  assertEquals(await tokens.token(), "second");
  assertEquals(calls.length, 2);
  assertEquals(String(calls[0].init?.body).includes("grant_type=urn%3Aietf%3Aparams%3Aoauth%3Agrant-type%3Ajwt-bearer"), true);
});
