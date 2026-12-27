// What apple-notices' tests need and the function doesn't: a DER writer, a
// certificate chain made the way Apple's is (a P-384 root and intermediate,
// a P-256 leaf, with Apple's markers), a signer for a JWS in Apple's shape,
// and a store that records what it was handed. Not imported by the function.

import type { Bytes } from "./der.ts";
import { INTERMEDIATE_MARKER, LEAF_MARKER } from "./chain.ts";
import type { HandlerDeps } from "./handler.ts";
import type { PassNotice } from "./notice.ts";
import type { PassStore, Recorded } from "./pass_store.ts";

export const BUNDLE = "com.calebbyers.rounds";
export const PURCHASE_UUID = "7f1c2d3e-4a5b-4c6d-8e9f-0a1b2c3d4e5f";
/** The moment the tests run at, and Apple signs at unless told otherwise. */
export const NOW = Date.UTC(2026, 11, 25, 21, 0, 0);
export const DAY = 24 * 60 * 60 * 1000;

// ---- DER, written ----

function join(parts: Bytes[]): Bytes {
  const out = new Uint8Array(parts.reduce((sum, part) => sum + part.length, 0));
  let at = 0;
  for (const part of parts) {
    out.set(part, at);
    at += part.length;
  }
  return out;
}

export function tlv(tag: number, ...content: Bytes[]): Bytes {
  const body = join(content);
  const length = body.length < 0x80
    ? [body.length]
    : body.length < 0x100
    ? [0x81, body.length]
    : [0x82, body.length >> 8, body.length & 0xff];
  return join([new Uint8Array([tag, ...length]), body]);
}

const sequence = (...content: Bytes[]) => tlv(0x30, ...content);
const ascii = (text: string) => new TextEncoder().encode(text) as Bytes;

/** A whole number as DER writes it: no spare leading zeros, never negative. */
export function integer(bytes: Bytes): Bytes {
  let start = 0;
  while (start < bytes.length - 1 && bytes[start] === 0) start++;
  const trimmed = bytes.slice(start);
  return tlv(0x02, trimmed[0] & 0x80 ? join([new Uint8Array([0]), trimmed]) : trimmed);
}

export function oid(dotted: string): Bytes {
  const [first, second, ...rest] = dotted.split(".").map(Number);
  const bytes = [first * 40 + second];
  for (const part of rest) {
    const groups = [part & 0x7f];
    for (let left = Math.floor(part / 128); left > 0; left = Math.floor(left / 128)) {
      groups.unshift((left & 0x7f) | 0x80);
    }
    bytes.push(...groups);
  }
  return tlv(0x06, new Uint8Array(bytes));
}

function utcTime(time: number): Bytes {
  const text = new Date(time).toISOString().replace(/[-:T]/g, "").slice(2, 14) + "Z";
  return tlv(0x17, ascii(text));
}

function name(commonName: string): Bytes {
  return sequence(tlv(0x31, sequence(oid("2.5.4.3"), tlv(0x0c, ascii(commonName)))));
}

/** The DER form of a signature Web Crypto made (r then s). */
export function derSignature(raw: Bytes): Bytes {
  const half = raw.length / 2;
  return sequence(integer(raw.slice(0, half)), integer(raw.slice(half)));
}

// ---- certificates ----

export type Signer = { name: string; key: CryptoKey; hash: "SHA-256" | "SHA-384" };
type Pair = { publicKey: CryptoKey; privateKey: CryptoKey };

export async function keyPair(curve: "P-256" | "P-384"): Promise<Pair> {
  return await crypto.subtle.generateKey({ name: "ECDSA", namedCurve: curve }, true, ["sign", "verify"]) as Pair;
}

const SIGNATURE_OID = { "SHA-256": "1.2.840.10045.4.3.2", "SHA-384": "1.2.840.10045.4.3.3" };

export type CertificateOptions = {
  subject: string;
  publicKey: CryptoKey;
  issuer: Signer;
  notBefore?: number;
  notAfter?: number;
  isCa?: boolean;
  /** Extensions to carry, each with an empty value. */
  markers?: string[];
};

/** A version 3 certificate, as base64 of its DER: what an x5c entry is. */
export async function certificate(options: CertificateOptions): Promise<string> {
  const algorithm = sequence(oid(SIGNATURE_OID[options.issuer.hash]));
  const spki = new Uint8Array(await crypto.subtle.exportKey("spki", options.publicKey));
  const extensions: Bytes[] = [];
  if (options.isCa) {
    extensions.push(
      sequence(
        oid("2.5.29.19"),
        tlv(0x01, new Uint8Array([0xff])),
        tlv(0x04, sequence(tlv(0x01, new Uint8Array([0xff])))),
      ),
    );
  }
  for (const marker of options.markers ?? []) {
    extensions.push(sequence(oid(marker), tlv(0x04, new Uint8Array([0x05, 0x00]))));
  }
  const tbs = sequence(
    tlv(0xa0, tlv(0x02, new Uint8Array([2]))),
    integer(crypto.getRandomValues(new Uint8Array(8))),
    algorithm,
    name(options.issuer.name),
    sequence(utcTime(options.notBefore ?? NOW - 365 * DAY), utcTime(options.notAfter ?? NOW + 365 * DAY)),
    name(options.subject),
    spki,
    ...(extensions.length ? [tlv(0xa3, sequence(...extensions))] : []),
  );
  const raw = new Uint8Array(
    await crypto.subtle.sign({ name: "ECDSA", hash: options.issuer.hash }, options.issuer.key, tbs),
  );
  const der = sequence(tbs, algorithm, tlv(0x03, new Uint8Array([0]), derSignature(raw)));
  return toBase64(der);
}

export function toBase64(bytes: Uint8Array): string {
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary);
}

export function fromBase64(text: string): Bytes {
  const binary = atob(text);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return bytes;
}

export type Chain = {
  /** The root, as the function holds it: DER. */
  root: Bytes;
  /** Leaf, intermediate, root, as base64: the x5c header. */
  x5c: [string, string, string];
  leafKey: CryptoKey;
  rootSigner: Signer;
  intermediateSigner: Signer;
};

export type ChainOptions = {
  leaf?: Partial<CertificateOptions>;
  intermediate?: Partial<CertificateOptions>;
  leafCurve?: "P-256" | "P-384";
};

/** A chain in Apple's shape. Options bend one certificate to make a bad one. */
export async function chain(options: ChainOptions = {}): Promise<Chain> {
  const rootKeys = await keyPair("P-384");
  const intermediateKeys = await keyPair("P-384");
  const leafKeys = await keyPair(options.leafCurve ?? "P-256");
  const rootSigner: Signer = { name: "Test Root", key: rootKeys.privateKey, hash: "SHA-384" };
  const intermediateSigner: Signer = { name: "Test Intermediate", key: intermediateKeys.privateKey, hash: "SHA-384" };
  const root = await certificate({
    subject: "Test Root",
    publicKey: rootKeys.publicKey,
    issuer: rootSigner,
    isCa: true,
  });
  const intermediate = await certificate({
    subject: "Test Intermediate",
    publicKey: intermediateKeys.publicKey,
    issuer: rootSigner,
    isCa: true,
    markers: [INTERMEDIATE_MARKER],
    ...options.intermediate,
  });
  const leaf = await certificate({
    subject: "Test Leaf",
    publicKey: leafKeys.publicKey,
    issuer: intermediateSigner,
    markers: [LEAF_MARKER],
    ...options.leaf,
  });
  return {
    root: fromBase64(root),
    x5c: [leaf, intermediate, root],
    leafKey: leafKeys.privateKey,
    rootSigner,
    intermediateSigner,
  };
}

// ---- JWS ----

export function base64url(bytes: Uint8Array): string {
  return toBase64(bytes).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

const part = (value: unknown) => base64url(new TextEncoder().encode(JSON.stringify(value)));

/** A JWS as Apple makes one: ES256, with the chain in its header. */
export async function sign(
  payload: Record<string, unknown>,
  from: Pick<Chain, "x5c" | "leafKey">,
  header: Record<string, unknown> = {},
): Promise<string> {
  const signed = `${part({ alg: "ES256", x5c: from.x5c, ...header })}.${part(payload)}`;
  const signature = await crypto.subtle.sign(
    { name: "ECDSA", hash: "SHA-256" },
    from.leafKey,
    new TextEncoder().encode(signed),
  );
  return `${signed}.${base64url(new Uint8Array(signature))}`;
}

/** A JWS nobody signed, as the ones inside a notification are read. */
export function unsigned(payload: Record<string, unknown>): string {
  return `${part({ alg: "ES256" })}.${part(payload)}.${base64url(new Uint8Array(64))}`;
}

// ---- Apple's payloads ----

export function transaction(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    transactionId: "2000000000000002",
    originalTransactionId: "2000000000000001",
    bundleId: BUNDLE,
    productId: "com.calebbyers.rounds.plus.1.yearly",
    type: "Auto-Renewable Subscription",
    inAppOwnershipType: "PURCHASED",
    appAccountToken: PURCHASE_UUID,
    purchaseDate: NOW - DAY,
    price: 39990,
    currency: "USD",
    expiresDate: NOW + 364 * DAY,
    signedDate: NOW,
    environment: "Production",
    ...overrides,
  };
}

export function renewal(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    originalTransactionId: "2000000000000001",
    autoRenewProductId: "com.calebbyers.rounds.plus.1.yearly",
    productId: "com.calebbyers.rounds.plus.1.yearly",
    autoRenewStatus: 1,
    signedDate: NOW,
    environment: "Production",
    ...overrides,
  };
}

export function notification(
  type: string,
  data: Record<string, unknown> | null,
  overrides: Record<string, unknown> = {},
): Record<string, unknown> {
  return {
    notificationType: type,
    notificationUUID: "0f0e0d0c-0b0a-4908-8706-050403020100",
    version: "2.0",
    signedDate: NOW,
    ...(data ? { data: { bundleId: BUNDLE, environment: "Production", ...data } } : {}),
    ...overrides,
  };
}

// ---- the handler's world ----

export class FakePassStore implements PassStore {
  calls: PassNotice[] = [];
  answer: Recorded = "recorded";
  failure: Error | null = null;

  record(notice: PassNotice): Promise<Recorded> {
    this.calls.push(notice);
    return this.failure ? Promise.reject(this.failure) : Promise.resolve(this.answer);
  }
}

export function world(roots: Bytes[], options: { store?: FakePassStore | null } = {}) {
  const store = options.store === undefined ? new FakePassStore() : options.store;
  const logs: string[] = [];
  const deps: HandlerDeps = {
    store,
    roots,
    bundleId: BUNDLE,
    maxBodyBytes: 128 * 1024,
    now: () => new Date(NOW),
    log: (line) => logs.push(line),
  };
  return { store, logs, deps };
}

export function post(body: unknown, init: { method?: string; raw?: string } = {}): Request {
  const method = init.method ?? "POST";
  return new Request("https://example.test/functions/v1/apple-notices", {
    method,
    headers: { "Content-Type": "application/json" },
    body: method === "POST" ? init.raw ?? JSON.stringify(body) : undefined,
  });
}

export function jsonResponse(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });
}
