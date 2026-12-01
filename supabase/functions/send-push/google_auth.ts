// An OAuth2 access token for FCM from a Firebase service account: a JWT
// signed with the account's private key (RS256, Web Crypto), traded at
// Google's token endpoint. The token is kept until a minute before it ends.

export const FCM_SCOPE = "https://www.googleapis.com/auth/firebase.messaging";
const DEFAULT_TOKEN_URI = "https://oauth2.googleapis.com/token";

/** The fields of a service account's JSON key that send-push uses. */
export type ServiceAccount = {
  project_id: string;
  client_email: string;
  private_key: string;
  token_uri?: string;
};

/** The service account in [json], or an error naming what is missing. */
export function parseServiceAccount(json: string): ServiceAccount {
  const value = JSON.parse(json);
  for (const field of ["project_id", "client_email", "private_key"]) {
    if (typeof value?.[field] !== "string" || value[field] === "") {
      throw new Error(`FIREBASE_SERVICE_ACCOUNT has no ${field}`);
    }
  }
  return value as ServiceAccount;
}

export interface AccessTokens {
  token(): Promise<string>;
}

export class GoogleAccessTokens implements AccessTokens {
  private cached: { token: string; until: number } | null = null;
  private readonly account: ServiceAccount;
  private readonly fetcher: typeof fetch;
  private readonly now: () => number;

  constructor(account: ServiceAccount, fetcher: typeof fetch = fetch, now: () => number = Date.now) {
    this.account = account;
    this.fetcher = fetcher;
    this.now = now;
  }

  async token(): Promise<string> {
    if (this.cached && this.now() < this.cached.until) return this.cached.token;
    const tokenUri = this.account.token_uri ?? DEFAULT_TOKEN_URI;
    const assertion = await signedJwt(this.account, tokenUri, Math.floor(this.now() / 1000));
    const response = await this.fetcher(tokenUri, {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded" },
      body: new URLSearchParams({
        grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
        assertion,
      }),
    });
    if (!response.ok) {
      throw new Error(`Google's token endpoint answered ${response.status}`);
    }
    const body = await response.json();
    const lifetime = Number(body.expires_in ?? 3600);
    this.cached = { token: body.access_token, until: this.now() + (lifetime - 60) * 1000 };
    return body.access_token;
  }
}

/** The JWT that asks for an FCM access token, signed with RS256. */
export async function signedJwt(account: ServiceAccount, audience: string, issuedAt: number): Promise<string> {
  const header = { alg: "RS256", typ: "JWT" };
  const claims = {
    iss: account.client_email,
    scope: FCM_SCOPE,
    aud: audience,
    iat: issuedAt,
    exp: issuedAt + 3600,
  };
  const unsigned = `${base64Url(json(header))}.${base64Url(json(claims))}`;
  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemBytes(account.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(unsigned));
  return `${unsigned}.${base64Url(new Uint8Array(signature))}`;
}

function json(value: unknown): Uint8Array {
  return new TextEncoder().encode(JSON.stringify(value));
}

/** The DER bytes inside a PEM "PRIVATE KEY" block. */
export function pemBytes(pem: string): ArrayBuffer {
  const base64 = pem
    .replace(/-----BEGIN [A-Z ]+-----/, "")
    .replace(/-----END [A-Z ]+-----/, "")
    .replace(/\\n/g, "")
    .replace(/\s+/g, "");
  const binary = atob(base64);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return bytes.buffer;
}

export function base64Url(bytes: Uint8Array): string {
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}
