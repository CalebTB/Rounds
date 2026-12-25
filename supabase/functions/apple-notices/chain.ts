// Checks the certificate chain Apple sends with everything it signs (the
// x5c header of a JWS): the leaf, signed by Apple's intermediate, signed by
// a root this function already holds. The root in the chain itself is never
// trusted. The same checks as Apple's own App Store Server Library makes
// without its online revocation check.

import { type Bytes, DerError, rawEcdsaSignature } from "./der.ts";
import { type Certificate, parseCertificate } from "./x509.ts";

export class ChainError extends Error {}

/** Apple's marker on a leaf that signs App Store receipts and notices. */
export const LEAF_MARKER = "1.2.840.113635.100.6.11.1";
/** Apple's marker on the Worldwide Developer Relations intermediate. */
export const INTERMEDIATE_MARKER = "1.2.840.113635.100.6.2.1";

export const P256 = "1.2.840.10045.3.1.7";
const CURVES: Record<string, { name: string; size: number }> = {
  [P256]: { name: "P-256", size: 32 },
  "1.3.132.0.34": { name: "P-384", size: 48 },
};
const HASHES: Record<string, string> = {
  "1.2.840.10045.4.3.2": "SHA-256",
  "1.2.840.10045.4.3.3": "SHA-384",
};

export function fromBase64(text: string): Bytes {
  const binary = atob(text);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return bytes;
}

function sameBytes(a: Bytes, b: Bytes): boolean {
  return a.length === b.length && a.every((byte, i) => byte === b[i]);
}

/** The certificate's public key, for checking an ECDSA signature made with it. */
export async function verifyKey(certificate: Certificate): Promise<CryptoKey | null> {
  const curve = CURVES[certificate.curve];
  if (!curve) return null;
  try {
    return await crypto.subtle.importKey("spki", certificate.spki, { name: "ECDSA", namedCurve: curve.name }, false, [
      "verify",
    ]);
  } catch {
    return null;
  }
}

/** Whether `issuer` is named as the certificate's issuer and its key signed it. */
export async function signedBy(certificate: Certificate, issuer: Certificate): Promise<boolean> {
  if (!sameBytes(certificate.issuer, issuer.subject)) return false;
  const hash = HASHES[certificate.signatureAlgorithm];
  const curve = CURVES[issuer.curve];
  const key = await verifyKey(issuer);
  if (!hash || !curve || !key) return false;
  const signature = rawEcdsaSignature(certificate.signature, curve.size);
  if (!signature) return false;
  return await crypto.subtle.verify({ name: "ECDSA", hash }, key, signature, certificate.tbs);
}

function goodAt(certificate: Certificate, at: Date): boolean {
  return certificate.notBefore.getTime() <= at.getTime() && at.getTime() <= certificate.notAfter.getTime();
}

/**
 * The leaf of an x5c chain, once the chain is proven back to one of
 * `roots` (DER certificates) and every certificate is good at `at`.
 * Throws ChainError otherwise.
 */
export async function verifyChain(x5c: unknown, roots: Bytes[], at: Date): Promise<Certificate> {
  if (!Array.isArray(x5c) || x5c.length !== 3 || x5c.some((entry) => typeof entry !== "string")) {
    throw new ChainError("the chain isn't three certificates");
  }
  let leaf: Certificate;
  let intermediate: Certificate;
  try {
    leaf = parseCertificate(fromBase64(x5c[0]));
    intermediate = parseCertificate(fromBase64(x5c[1]));
  } catch (error) {
    if (error instanceof DerError || error instanceof DOMException) {
      throw new ChainError("a certificate can't be read");
    }
    throw error;
  }
  if (!leaf.extensions.has(LEAF_MARKER)) throw new ChainError("the leaf isn't Apple's for the App Store");
  if (!intermediate.extensions.has(INTERMEDIATE_MARKER) || !intermediate.isCa) {
    throw new ChainError("the intermediate isn't Apple's");
  }
  if (!goodAt(leaf, at) || !goodAt(intermediate, at)) throw new ChainError("a certificate isn't good at that time");

  let rooted = false;
  for (const der of roots) {
    const root = parseCertificate(der);
    if (goodAt(root, at) && await signedBy(intermediate, root)) {
      rooted = true;
      break;
    }
  }
  if (!rooted) throw new ChainError("the intermediate isn't signed by a root held here");
  if (!await signedBy(leaf, intermediate)) throw new ChainError("the leaf isn't signed by the intermediate");
  return leaf;
}
