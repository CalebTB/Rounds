// The request: POST /functions/v1/apple-revoke with the caller's Supabase JWT
// and {"authorization_code": "<code from Apple's sheet>"}. Revokes the
// caller's Apple token when they delete their account (App Review 5.1.1(v)).
// See README.md for the contract. Logs only the outcome kind: never the
// code, the tokens, the key or the client secret.

import { AppleClient } from "./apple_client.ts";
import { clientSecret, importSigningKey } from "./client_secret.ts";
import { lookupCaller } from "./user_lookup.ts";

export type HandlerDeps = {
  env: (name: string) => string | undefined;
  fetch: typeof fetch;
  now: () => Date;
  log: (line: string) => void;
};

export type Outcome =
  | "revoked"
  | "bad_request"
  | "not_signed_in"
  | "not_apple"
  | "not_configured"
  | "apple_refused";

const STATUS: Record<Outcome, number> = {
  revoked: 204,
  bad_request: 400,
  not_signed_in: 401,
  not_apple: 409,
  not_configured: 503,
  apple_refused: 502,
};

type Config = {
  supabaseUrl: string;
  apiKey: string;
  teamId: string;
  keyId: string;
  clientId: string;
  privateKeyPem: string;
};

/** The caller's JWT from Authorization: Bearer, or null. */
export function bearerFrom(request: Request): string | null {
  const match = /^Bearer\s+(\S+)\s*$/i.exec(request.headers.get("Authorization") ?? "");
  return match ? match[1] : null;
}

/** The authorization code from the JSON body, or null when it's missing or empty. */
export async function codeFrom(request: Request): Promise<string | null> {
  let body: unknown;
  try {
    body = await request.json();
  } catch {
    return null;
  }
  if (typeof body !== "object" || body === null) return null;
  const code = (body as { authorization_code?: unknown }).authorization_code;
  return typeof code === "string" && code.trim() !== "" ? code : null;
}

/**
 * The key Auth wants in its apikey header. SUPABASE_ANON_KEY on the legacy
 * keys; otherwise the "default" entry of SUPABASE_PUBLISHABLE_KEYS, a JSON
 * object the runtime sets once a project has the new API keys.
 */
export function apiKeyFrom(env: HandlerDeps["env"]): string | undefined {
  const anon = env("SUPABASE_ANON_KEY");
  if (anon) return anon;
  const publishable = env("SUPABASE_PUBLISHABLE_KEYS");
  if (!publishable) return undefined;
  try {
    const keys = JSON.parse(publishable) as Record<string, unknown>;
    const key = keys.default ?? Object.values(keys)[0];
    return typeof key === "string" && key !== "" ? key : undefined;
  } catch {
    return undefined;
  }
}

function configFrom(env: HandlerDeps["env"]): Config | null {
  const config = {
    supabaseUrl: env("SUPABASE_URL"),
    apiKey: apiKeyFrom(env),
    teamId: env("APPLE_TEAM_ID"),
    keyId: env("APPLE_KEY_ID"),
    clientId: env("APPLE_CLIENT_ID"),
    privateKeyPem: env("APPLE_PRIVATE_KEY"),
  };
  return Object.values(config).every((value) => typeof value === "string" && value.trim() !== "")
    ? config as Config
    : null;
}

function answer(outcome: Outcome, deps: HandlerDeps): Response {
  deps.log(`apple-revoke: ${outcome}`);
  if (outcome === "revoked") return new Response(null, { status: STATUS.revoked });
  return new Response(JSON.stringify({ error: outcome }), {
    status: STATUS[outcome],
    headers: { "Content-Type": "application/json" },
  });
}

async function revoke(code: string, config: Config, deps: HandlerDeps): Promise<Outcome> {
  let key: CryptoKey;
  try {
    key = await importSigningKey(config.privateKeyPem);
  } catch {
    // A key that isn't a P-256 PKCS#8 .p8 is a setup problem, like a missing one.
    return "not_configured";
  }
  const apple = new AppleClient(deps.fetch, config.clientId);
  try {
    const secret = await clientSecret(
      { teamId: config.teamId, keyId: config.keyId, clientId: config.clientId, now: deps.now() },
      key,
    );
    const token = await apple.exchange(code, secret);
    await apple.revoke(token, secret);
    return "revoked";
  } catch {
    // Apple's answer was no, or it couldn't be reached, or signing failed:
    // all one outcome to the app, which deletes the account either way.
    return "apple_refused";
  }
}

/**
 * Order of checks: the bearer (401), the body (400), the secrets (503), the
 * user behind the bearer (401) and their Apple identity (409), then Apple (502).
 */
export async function handle(request: Request, deps: HandlerDeps): Promise<Response> {
  if (request.method !== "POST") {
    return new Response(null, { status: 405, headers: { Allow: "POST" } });
  }
  const jwt = bearerFrom(request);
  if (jwt === null) return answer("not_signed_in", deps);
  const code = await codeFrom(request);
  if (code === null) return answer("bad_request", deps);
  const config = configFrom(deps.env);
  if (config === null) return answer("not_configured", deps);

  const caller = await lookupCaller(deps.fetch, config.supabaseUrl, config.apiKey, jwt);
  if (caller.kind === "none") return answer("not_signed_in", deps);
  if (!caller.hasApple) return answer("not_apple", deps);

  return answer(await revoke(code, config, deps), deps);
}
