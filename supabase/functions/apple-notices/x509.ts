// Reads the parts of an X.509 certificate that checking Apple's chain
// needs: what was signed, the signature, the key, who issued it and to
// whom, when it is good, and which extensions it carries.

import { type Bytes, children, DerError, expectTag, oidText, readTlv, TAG, timeValue, type Tlv, whole } from "./der.ts";

export type Certificate = {
  /** The signed part (tbsCertificate), header included: what the issuer signed. */
  tbs: Bytes;
  /** The signature's algorithm, as an object identifier. */
  signatureAlgorithm: string;
  /** The issuer's signature over tbs, as DER SEQUENCE { r, s }. */
  signature: Bytes;
  /** The subject's public key (subjectPublicKeyInfo), header included. */
  spki: Bytes;
  /** The key's curve, as an object identifier; "" when it isn't an EC key. */
  curve: string;
  /** The issuer's and the subject's names, header included, to compare byte for byte. */
  issuer: Bytes;
  subject: Bytes;
  notBefore: Date;
  notAfter: Date;
  /** Every extension's object identifier. */
  extensions: Set<string>;
  /** basicConstraints says this certificate may sign others. */
  isCa: boolean;
};

const EC_PUBLIC_KEY = "1.2.840.10045.2.1";
const BASIC_CONSTRAINTS = "2.5.29.19";
const CONTEXT_0 = 0xa0;
const CONTEXT_3 = 0xa3;

function bitStringBytes(data: Bytes, tlv: Tlv, what: string): Bytes {
  expectTag(tlv, TAG.bitString, what);
  if (tlv.end - tlv.start < 1 || data[tlv.start] !== 0) throw new DerError(`${what} has spare bits`);
  return data.slice(tlv.start + 1, tlv.end);
}

function readExtensions(data: Bytes, wrapper: Tlv): { oids: Set<string>; isCa: boolean } {
  const oids = new Set<string>();
  let isCa = false;
  const [list] = children(data, wrapper);
  for (const extension of children(data, expectTag(list, TAG.sequence, "the extensions"))) {
    const parts = children(data, expectTag(extension, TAG.sequence, "an extension"));
    const oid = oidText(data, parts[0]);
    oids.add(oid);
    if (oid !== BASIC_CONSTRAINTS) continue;
    const value = expectTag(parts[parts.length - 1], TAG.octetString, "basicConstraints");
    const constraints = expectTag(readTlv(data, value.start, value.end), TAG.sequence, "basicConstraints");
    const [ca] = children(data, constraints);
    isCa = ca !== undefined && ca.tag === TAG.boolean && ca.end - ca.start === 1 && data[ca.start] !== 0;
  }
  return { oids, isCa };
}

/** The certificate in `der`, or a DerError when it can't be read as one. */
export function parseCertificate(der: Bytes): Certificate {
  const certificate = expectTag(readTlv(der, 0), TAG.sequence, "the certificate");
  if (certificate.end !== der.length) throw new DerError("bytes after the certificate");
  const [tbs, algorithm, signature, ...rest] = children(der, certificate);
  if (rest.length > 0) throw new DerError("a certificate with extra parts");
  expectTag(tbs, TAG.sequence, "the signed part");
  expectTag(algorithm, TAG.sequence, "the signature's algorithm");

  const fields = children(der, tbs);
  let at = fields[0]?.tag === CONTEXT_0 ? 1 : 0;
  expectTag(fields[at++], TAG.integer, "the serial number");
  expectTag(fields[at++], TAG.sequence, "the signed part's algorithm");
  const issuer = expectTag(fields[at++], TAG.sequence, "the issuer");
  const validity = children(der, expectTag(fields[at++], TAG.sequence, "the validity"));
  const subject = expectTag(fields[at++], TAG.sequence, "the subject");
  const spki = expectTag(fields[at++], TAG.sequence, "the public key");
  if (validity.length !== 2) throw new DerError("a validity without two times");

  const [keyAlgorithm] = children(der, spki);
  const keyParts = children(der, expectTag(keyAlgorithm, TAG.sequence, "the key's algorithm"));
  const isEc = keyParts.length === 2 && oidText(der, keyParts[0]) === EC_PUBLIC_KEY && keyParts[1].tag === TAG.oid;

  const wrapper = fields.slice(at).find((field) => field.tag === CONTEXT_3);
  const { oids, isCa } = wrapper ? readExtensions(der, wrapper) : { oids: new Set<string>(), isCa: false };

  return {
    tbs: whole(der, tbs),
    signatureAlgorithm: oidText(der, children(der, algorithm)[0]),
    signature: bitStringBytes(der, signature, "the signature"),
    spki: whole(der, spki),
    curve: isEc ? oidText(der, keyParts[1]) : "",
    issuer: whole(der, issuer),
    subject: whole(der, subject),
    notBefore: timeValue(der, validity[0]),
    notAfter: timeValue(der, validity[1]),
    extensions: oids,
    isCa,
  };
}
