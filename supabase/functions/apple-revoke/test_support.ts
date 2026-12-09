// Fakes shared by the tests: a P-256 key made with Web Crypto, a recording
// fetch, and a JWT decoder. Not imported by the function.

export type Call = { url: string; method: string; headers: Headers; body: string };

export type Route = (call: Call) => Response | Promise<Response>;

/** A fetch that records every call and answers from routes keyed by URL. Unrouted URLs throw. */
export function fakeFetch(routes: Record<string, Route>) {
  const calls: Call[] = [];
  const fetchFn = async (input: RequestInfo | URL, init?: RequestInit): Promise<Response> => {
    const url = input instanceof Request ? input.url : String(input);
    const call: Call = {
      url,
      method: init?.method ?? "GET",
      headers: new Headers(init?.headers),
      body: typeof init?.body === "string" ? init.body : "",
    };
    calls.push(call);
    const route = routes[url];
    if (!route) throw new TypeError(`no route for ${url}`);
    return await route(call);
  };
  return { calls, fetch: fetchFn as typeof fetch };
}

export function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });
}

function pem(der: ArrayBuffer): string {
  let binary = "";
  for (const byte of new Uint8Array(der)) binary += String.fromCharCode(byte);
  const lines = btoa(binary).match(/.{1,64}/g) ?? [];
  return `-----BEGIN PRIVATE KEY-----\n${lines.join("\n")}\n-----END PRIVATE KEY-----\n`;
}

/** A fresh P-256 key pair, the private half as .p8-style PEM text. */
export async function testKey(): Promise<{ pem: string; publicKey: CryptoKey }> {
  const pair = await crypto.subtle.generateKey({ name: "ECDSA", namedCurve: "P-256" }, true, ["sign", "verify"]);
  return { pem: pem(await crypto.subtle.exportKey("pkcs8", pair.privateKey)), publicKey: pair.publicKey };
}

function fromBase64url(text: string): Uint8Array<ArrayBuffer> {
  const base64 = text.replace(/-/g, "+").replace(/_/g, "/").padEnd(Math.ceil(text.length / 4) * 4, "=");
  const binary = atob(base64);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return bytes;
}

/** The JWT's header and claims, and whether its ES256 signature verifies with the key. */
export async function decodeJwt(jwt: string, publicKey: CryptoKey) {
  const [header, claims, signature] = jwt.split(".");
  const decode = (part: string) => JSON.parse(new TextDecoder().decode(fromBase64url(part)));
  const verified = await crypto.subtle.verify(
    { name: "ECDSA", hash: "SHA-256" },
    publicKey,
    fromBase64url(signature),
    new TextEncoder().encode(`${header}.${claims}`),
  );
  return { header: decode(header), claims: decode(claims), signatureBytes: fromBase64url(signature).length, verified };
}
