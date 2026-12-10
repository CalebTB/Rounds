// The client secret Apple's REST API asks for: an ES256 JWT signed with the
// Sign in with Apple key (.p8). Web Crypto only. Never logs the key or the
// secret.

export type SecretInput = {
  teamId: string;
  keyId: string;
  clientId: string;
  now: Date;
};

/** How long the secret lives. Apple allows up to six months; one call needs minutes. */
export const SECRET_LIFETIME_SECONDS = 5 * 60;

export const APPLE_AUDIENCE = "https://appleid.apple.com";

/** base64url without padding, as JWS wants. */
export function base64url(bytes: Uint8Array): string {
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function base64urlJson(value: unknown): string {
  return base64url(new TextEncoder().encode(JSON.stringify(value)));
}

/**
 * The DER bytes inside a PEM. Takes the armour lines off, and the literal
 * "\n" a secret store sometimes leaves in place of line breaks.
 */
export function pemBody(pem: string): Uint8Array<ArrayBuffer> {
  const base64 = pem
    .replace(/-----(BEGIN|END) [A-Z ]+-----/g, "")
    .replace(/\\n/g, "")
    .replace(/\s/g, "");
  const binary = atob(base64);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return bytes;
}

/** Imports the .p8 key. Throws when it isn't a P-256 PKCS#8 key. */
export function importSigningKey(pem: string): Promise<CryptoKey> {
  return crypto.subtle.importKey(
    "pkcs8",
    pemBody(pem),
    { name: "ECDSA", namedCurve: "P-256" },
    false,
    ["sign"],
  );
}

/** Signs the client secret. Web Crypto's ECDSA signature is raw r||s, which JWS needs. */
export async function clientSecret(input: SecretInput, key: CryptoKey): Promise<string> {
  const iat = Math.floor(input.now.getTime() / 1000);
  const header = { alg: "ES256", kid: input.keyId };
  const claims = {
    iss: input.teamId,
    iat,
    exp: iat + SECRET_LIFETIME_SECONDS,
    aud: APPLE_AUDIENCE,
    sub: input.clientId,
  };
  const signingInput = `${base64urlJson(header)}.${base64urlJson(claims)}`;
  const signature = await crypto.subtle.sign(
    { name: "ECDSA", hash: "SHA-256" },
    key,
    new TextEncoder().encode(signingInput),
  );
  return `${signingInput}.${base64url(new Uint8Array(signature))}`;
}
