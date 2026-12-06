import { assert, assertEquals, assertFalse, assertStringIncludes } from "jsr:@std/assert@1";
import { APPLE_REVOKE_URL, APPLE_TOKEN_URL } from "./apple_client.ts";
import { apiKeyFrom, handle } from "./handler.ts";
import { type Call, decodeJwt, fakeFetch, json, type Route, testKey } from "./test_support.ts";

const NOW = new Date("2026-12-06T10:00:00Z");
const SUPABASE_URL = "http://supabase.test";
const AUTH_URL = `${SUPABASE_URL}/auth/v1/user`;
const JWT = "caller.jwt.value";
const CODE = "c0de-from-apples-sheet";
const REFRESH = "r.refresh-token-value";
const ACCESS = "a.access-token-value";

const KEY = await testKey();

const ENV: Record<string, string> = {
  SUPABASE_URL,
  SUPABASE_ANON_KEY: "anon-key",
  APPLE_TEAM_ID: "8BMWV7FR7N",
  APPLE_KEY_ID: "KEYID12345",
  APPLE_CLIENT_ID: "com.calebbyers.rounds",
  APPLE_PRIVATE_KEY: KEY.pem,
};

const APPLE_USER = {
  id: "11111111-1111-1111-1111-111111111111",
  app_metadata: { provider: "apple", providers: ["apple"] },
  identities: [{ provider: "apple" }],
};

type Setup = { env?: Record<string, string | undefined>; routes?: Record<string, Route> };

function setup({ env = ENV, routes = {} }: Setup = {}) {
  const lines: string[] = [];
  const fake = fakeFetch({
    [AUTH_URL]: () => json(200, APPLE_USER),
    [APPLE_TOKEN_URL]: () => json(200, { access_token: ACCESS, refresh_token: REFRESH, token_type: "Bearer" }),
    [APPLE_REVOKE_URL]: () => new Response(null, { status: 200 }),
    ...routes,
  });
  const deps = {
    env: (name: string) => env[name],
    fetch: fake.fetch,
    now: () => NOW,
    log: (line: string) => lines.push(line),
  };
  return { calls: fake.calls, lines, deps };
}

function post(body: unknown, auth: string | null = `Bearer ${JWT}`): Request {
  const headers: Record<string, string> = { "Content-Type": "application/json" };
  if (auth !== null) headers.Authorization = auth;
  return new Request("http://localhost/functions/v1/apple-revoke", {
    method: "POST",
    headers,
    body: typeof body === "string" ? body : JSON.stringify(body),
  });
}

const VALID = { authorization_code: CODE };

async function expectError(response: Response, status: number, error: string) {
  assertEquals(response.status, status);
  assertEquals(response.headers.get("Content-Type"), "application/json");
  assertEquals(await response.json(), { error });
}

function form(call: Call): Record<string, string> {
  return Object.fromEntries(new URLSearchParams(call.body));
}

function urls(calls: Call[]): string[] {
  return calls.map((call) => call.url);
}

/** Nothing secret reaches the log: only "apple-revoke: <outcome>". */
function assertQuietLog(lines: string[], outcome: string) {
  assertEquals(lines, [`apple-revoke: ${outcome}`]);
}

Deno.test("204: exchanges the code, then revokes the refresh token, with the exact form bodies", async () => {
  const { calls, lines, deps } = setup();
  const response = await handle(post(VALID), deps);
  assertEquals(response.status, 204);
  assertEquals(await response.text(), "");
  assertEquals(urls(calls), [AUTH_URL, APPLE_TOKEN_URL, APPLE_REVOKE_URL]);

  const [auth, token, revoke] = calls;
  assertEquals(auth.method, "GET");
  assertEquals(auth.headers.get("Authorization"), `Bearer ${JWT}`);
  assertEquals(auth.headers.get("apikey"), "anon-key");

  for (const call of [token, revoke]) {
    assertEquals(call.method, "POST");
    assertEquals(call.headers.get("Content-Type"), "application/x-www-form-urlencoded");
  }
  const tokenForm = form(token);
  assertEquals(Object.keys(tokenForm).sort(), ["client_id", "client_secret", "code", "grant_type"]);
  assertEquals(tokenForm.client_id, "com.calebbyers.rounds");
  assertEquals(tokenForm.code, CODE);
  assertEquals(tokenForm.grant_type, "authorization_code");

  const revokeForm = form(revoke);
  assertEquals(Object.keys(revokeForm).sort(), ["client_id", "client_secret", "token", "token_type_hint"]);
  assertEquals(revokeForm.client_id, "com.calebbyers.rounds");
  assertEquals(revokeForm.token, REFRESH);
  assertEquals(revokeForm.token_type_hint, "refresh_token");
  assertEquals(revokeForm.client_secret, tokenForm.client_secret);

  const secret = await decodeJwt(tokenForm.client_secret, KEY.publicKey);
  assertEquals(secret.header, { alg: "ES256", kid: "KEYID12345" });
  assertEquals(secret.claims, {
    iss: "8BMWV7FR7N",
    iat: NOW.getTime() / 1000,
    exp: NOW.getTime() / 1000 + 300,
    aud: "https://appleid.apple.com",
    sub: "com.calebbyers.rounds",
  });
  assert(secret.verified);
  assertQuietLog(lines, "revoked");
});

Deno.test("204: with no refresh token, revokes the access token instead", async () => {
  const { calls, lines, deps } = setup({
    routes: { [APPLE_TOKEN_URL]: () => json(200, { access_token: ACCESS, token_type: "Bearer" }) },
  });
  const response = await handle(post(VALID), deps);
  assertEquals(response.status, 204);
  const revokeForm = form(calls[2]);
  assertEquals(revokeForm.token, ACCESS);
  assertEquals(revokeForm.token_type_hint, "access_token");
  assertQuietLog(lines, "revoked");
});

Deno.test("400: a missing, empty or non-string code, or a body that isn't JSON", async () => {
  for (const body of [{}, { authorization_code: "" }, { authorization_code: "   " }, { authorization_code: 7 }, "not json", "null"]) {
    const { calls, lines, deps } = setup();
    await expectError(await handle(post(body), deps), 400, "bad_request");
    assertEquals(calls.length, 0, `no call for ${JSON.stringify(body)}`);
    assertQuietLog(lines, "bad_request");
  }
});

Deno.test("401: no bearer, without calling anyone", async () => {
  for (const auth of [null, "", "Basic abc", "Bearer "]) {
    const { calls, lines, deps } = setup();
    await expectError(await handle(post(VALID, auth), deps), 401, "not_signed_in");
    assertEquals(calls.length, 0);
    assertQuietLog(lines, "not_signed_in");
  }
});

Deno.test("401: Auth refuses the JWT, answers without a user, or can't be reached; Apple is never called", async () => {
  const answers: Route[] = [
    () => json(401, { msg: "invalid JWT" }),
    () => json(403, { msg: "forbidden" }),
    () => json(200, {}),
    () => new Response("not json", { status: 200 }),
    () => Promise.reject(new TypeError("network down")),
  ];
  for (const route of answers) {
    const { calls, lines, deps } = setup({ routes: { [AUTH_URL]: route } });
    await expectError(await handle(post(VALID), deps), 401, "not_signed_in");
    assertEquals(urls(calls), [AUTH_URL]);
    assertQuietLog(lines, "not_signed_in");
  }
});

Deno.test("409: a user with no Apple identity; Apple is never called", async () => {
  const { calls, lines, deps } = setup({
    routes: {
      [AUTH_URL]: () =>
        json(200, { id: "u", app_metadata: { provider: "email", providers: ["email"] }, identities: [{ provider: "email" }] }),
    },
  });
  await expectError(await handle(post(VALID), deps), 409, "not_apple");
  assertEquals(urls(calls), [AUTH_URL]);
  assertQuietLog(lines, "not_apple");
});

Deno.test("an Apple identity counts from identities or from app_metadata.providers", async () => {
  const users = [
    { id: "u", app_metadata: { provider: "email", providers: ["email"] }, identities: [{ provider: "email" }, { provider: "apple" }] },
    { id: "u", app_metadata: { provider: "email", providers: ["email", "apple"] }, identities: [] },
  ];
  for (const user of users) {
    const { deps } = setup({ routes: { [AUTH_URL]: () => json(200, user) } });
    assertEquals((await handle(post(VALID), deps)).status, 204);
  }
});

Deno.test("503: any Apple secret missing or blank, without calling anyone", async () => {
  for (const name of ["APPLE_TEAM_ID", "APPLE_KEY_ID", "APPLE_CLIENT_ID", "APPLE_PRIVATE_KEY"]) {
    for (const value of [undefined, ""]) {
      const { calls, lines, deps } = setup({ env: { ...ENV, [name]: value } });
      await expectError(await handle(post(VALID), deps), 503, "not_configured");
      assertEquals(calls.length, 0, `${name}=${value}`);
      assertQuietLog(lines, "not_configured");
    }
  }
});

Deno.test("503: a private key that isn't a P-256 .p8, before Apple is called", async () => {
  const { calls, lines, deps } = setup({ env: { ...ENV, APPLE_PRIVATE_KEY: "-----BEGIN PRIVATE KEY-----\nAAAA\n-----END PRIVATE KEY-----" } });
  await expectError(await handle(post(VALID), deps), 503, "not_configured");
  assertEquals(urls(calls), [AUTH_URL]);
  assertQuietLog(lines, "not_configured");
});

Deno.test("502: the token call answers non-2xx, no token, bad JSON, or fails; revoke is never called", async () => {
  const answers: Route[] = [
    () => json(400, { error: "invalid_grant" }),
    () => json(500, {}),
    () => json(200, { token_type: "Bearer" }),
    () => json(200, { access_token: "", refresh_token: "" }),
    () => new Response("<html>", { status: 200 }),
    () => Promise.reject(new TypeError("network down")),
  ];
  for (const route of answers) {
    const { calls, lines, deps } = setup({ routes: { [APPLE_TOKEN_URL]: route } });
    await expectError(await handle(post(VALID), deps), 502, "apple_refused");
    assertEquals(urls(calls), [AUTH_URL, APPLE_TOKEN_URL]);
    assertQuietLog(lines, "apple_refused");
  }
});

Deno.test("502: the revoke call answers non-2xx or fails", async () => {
  const answers: Route[] = [
    () => json(400, { error: "invalid_request" }),
    () => json(503, {}),
    () => Promise.reject(new TypeError("network down")),
  ];
  for (const route of answers) {
    const { calls, lines, deps } = setup({ routes: { [APPLE_REVOKE_URL]: route } });
    await expectError(await handle(post(VALID), deps), 502, "apple_refused");
    assertEquals(urls(calls), [AUTH_URL, APPLE_TOKEN_URL, APPLE_REVOKE_URL]);
    assertQuietLog(lines, "apple_refused");
  }
});

Deno.test("the log never carries the code, the tokens, the JWT, the key or the secret", async () => {
  const { calls, lines, deps } = setup();
  await handle(post(VALID), deps);
  const secret = form(calls[1]).client_secret;
  const log = lines.join("\n");
  for (const value of [CODE, REFRESH, ACCESS, JWT, secret, KEY.pem.split("\n")[1]]) {
    assertFalse(log.includes(value));
  }
  assertStringIncludes(log, "revoked");
});

Deno.test("any method but POST answers 405", async () => {
  const { calls, deps } = setup();
  const response = await handle(new Request("http://localhost/functions/v1/apple-revoke"), deps);
  assertEquals(response.status, 405);
  assertEquals(response.headers.get("Allow"), "POST");
  assertEquals(calls.length, 0);
});

Deno.test("the Auth apikey is SUPABASE_ANON_KEY, else the default publishable key", () => {
  assertEquals(apiKeyFrom((name) => ({ SUPABASE_ANON_KEY: "anon" } as Record<string, string>)[name]), "anon");
  const publishable = JSON.stringify({ default: "sb_publishable_x" });
  assertEquals(apiKeyFrom((name) => ({ SUPABASE_PUBLISHABLE_KEYS: publishable } as Record<string, string>)[name]), "sb_publishable_x");
  assertEquals(apiKeyFrom(() => undefined), undefined);
  assertEquals(apiKeyFrom((name) => ({ SUPABASE_PUBLISHABLE_KEYS: "{bad" } as Record<string, string>)[name]), undefined);
});
