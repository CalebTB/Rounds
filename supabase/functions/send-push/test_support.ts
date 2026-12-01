// For the tests only: a throwaway service account with a key made on the
// spot, and a fetch that answers from a list.

import type { ServiceAccount } from "./google_auth.ts";

export async function throwawayAccount(): Promise<{ account: ServiceAccount; publicKey: CryptoKey }> {
  const pair = await crypto.subtle.generateKey(
    { name: "RSASSA-PKCS1-v1_5", modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]), hash: "SHA-256" },
    true,
    ["sign", "verify"],
  );
  const der = new Uint8Array(await crypto.subtle.exportKey("pkcs8", pair.privateKey));
  let binary = "";
  for (const byte of der) binary += String.fromCharCode(byte);
  const lines = btoa(binary).match(/.{1,64}/g) ?? [];
  const pem = `-----BEGIN PRIVATE KEY-----\n${lines.join("\n")}\n-----END PRIVATE KEY-----\n`;
  return {
    account: { project_id: "rounds-test", client_email: "push@rounds-test.example", private_key: pem },
    publicKey: pair.publicKey,
  };
}

export type Call = { url: string; init: RequestInit | undefined };

/** A fetch that records each call and answers with the next of [responses]. */
export function scriptedFetch(responses: Array<() => Response>): { fetcher: typeof fetch; calls: Call[] } {
  const calls: Call[] = [];
  const fetcher = ((input: string | URL | Request, init?: RequestInit) => {
    calls.push({ url: String(input), init });
    const next = responses.shift();
    if (!next) throw new Error(`unexpected fetch ${String(input)}`);
    return Promise.resolve(next());
  }) as typeof fetch;
  return { fetcher, calls };
}

export function jsonResponse(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });
}
