// Apple signs each notice, transaction and renewal as a JWS: a header with
// the certificate chain, the payload, and an ES256 signature, each
// base64url, joined with dots. verifyAppleJws proves one and returns its
// payload; payloadOf only reads one that was inside a proven payload.

import type { Bytes } from "./der.ts";
import { ChainError, P256, verifyChain, verifyKey } from "./chain.ts";

export class JwsError extends Error {}

export type Payload = Record<string, unknown>;

function fromBase64url(text: string): Bytes {
  if (!/^[A-Za-z0-9_-]*$/.test(text)) throw new JwsError("a part isn't base64url");
  const base64 = text.replace(/-/g, "+").replace(/_/g, "/").padEnd(Math.ceil(text.length / 4) * 4, "=");
  let binary: string;
  try {
    binary = atob(base64);
  } catch {
    throw new JwsError("a part isn't base64url");
  }
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return bytes;
}

function jsonObject(part: string, what: string): Payload {
  let value: unknown;
  try {
    value = JSON.parse(new TextDecoder("utf-8", { fatal: true }).decode(fromBase64url(part)));
  } catch (error) {
    if (error instanceof JwsError) throw error;
    throw new JwsError(`${what} isn't JSON`);
  }
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    throw new JwsError(`${what} isn't an object`);
  }
  return value as Payload;
}

function parts(jws: unknown): [string, string, string] {
  const split = typeof jws === "string" ? jws.split(".") : [];
  if (split.length !== 3 || split.some((part) => part === "")) throw new JwsError("not three parts");
  return split as [string, string, string];
}

/** The payload of a JWS that was itself inside a payload already proven. Checks no signature. */
export function payloadOf(jws: unknown): Payload {
  return jsonObject(parts(jws)[1], "the payload");
}

/**
 * The payload of a JWS, once its chain leads to one of `roots` and its
 * signature is the leaf's. The certificates must be good when Apple signed
 * it (the payload's signedDate), or now when it carries no date, as Apple's
 * own library checks without its online revocation check.
 * Throws JwsError otherwise.
 */
export async function verifyAppleJws(jws: unknown, roots: Bytes[], now: Date): Promise<Payload> {
  const [headerPart, payloadPart, signaturePart] = parts(jws);
  const header = jsonObject(headerPart, "the header");
  if (header.alg !== "ES256") throw new JwsError("not signed with ES256");
  const payload = jsonObject(payloadPart, "the payload");
  const signedDate = payload.signedDate;
  const at = typeof signedDate === "number" && Number.isFinite(signedDate) ? new Date(signedDate) : now;

  let key: CryptoKey | null;
  try {
    const leaf = await verifyChain(header.x5c, roots, at);
    key = leaf.curve === P256 ? await verifyKey(leaf) : null;
  } catch (error) {
    if (error instanceof ChainError) throw new JwsError(error.message);
    throw error;
  }
  if (!key) throw new JwsError("the leaf's key can't sign ES256");

  const signature = fromBase64url(signaturePart);
  const signed = new TextEncoder().encode(`${headerPart}.${payloadPart}`);
  if (
    signature.length !== 64 || !await crypto.subtle.verify({ name: "ECDSA", hash: "SHA-256" }, key, signature, signed)
  ) {
    throw new JwsError("the signature doesn't match");
  }
  return payload;
}
