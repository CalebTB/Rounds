// A small reader for DER, the encoding of an X.509 certificate and of the
// signature inside one. Only what apple-notices needs: definite lengths,
// one-byte tags. Anything else is refused.

export type Bytes = Uint8Array<ArrayBuffer>;

/** One tag-length-value: its tag, where its header and content start, where it ends. */
export type Tlv = { tag: number; headerStart: number; start: number; end: number };

export class DerError extends Error {}

export const TAG = {
  boolean: 0x01,
  integer: 0x02,
  bitString: 0x03,
  octetString: 0x04,
  oid: 0x06,
  utcTime: 0x17,
  generalizedTime: 0x18,
  sequence: 0x30,
} as const;

/** The value starting at `at`, which must end at or before `limit`. */
export function readTlv(data: Bytes, at: number, limit: number = data.length): Tlv {
  if (at < 0 || at + 2 > limit) throw new DerError("a value runs past its end");
  const tag = data[at];
  if ((tag & 0x1f) === 0x1f) throw new DerError("a tag of more than one byte");
  let length = data[at + 1];
  let start = at + 2;
  if (length & 0x80) {
    const count = length & 0x7f;
    if (count === 0 || count > 3 || start + count > limit) throw new DerError("a length that can't be read");
    length = 0;
    for (let i = 0; i < count; i++) length = (length << 8) | data[start + i];
    start += count;
  }
  const end = start + length;
  if (end > limit) throw new DerError("a value runs past its end");
  return { tag, headerStart: at, start, end };
}

/** The values inside a constructed one, in order. */
export function children(data: Bytes, parent: Tlv): Tlv[] {
  const found: Tlv[] = [];
  let at = parent.start;
  while (at < parent.end) {
    const child = readTlv(data, at, parent.end);
    found.push(child);
    at = child.end;
  }
  return found;
}

/** A value with its header, as the bytes that were signed or compared. */
export function whole(data: Bytes, tlv: Tlv): Bytes {
  return data.slice(tlv.headerStart, tlv.end);
}

export function expectTag(tlv: Tlv | undefined, tag: number, what: string): Tlv {
  if (!tlv || tlv.tag !== tag) throw new DerError(`${what} is missing or the wrong kind`);
  return tlv;
}

/** An object identifier as dotted numbers, "1.2.840.113635.100.6.11.1". */
export function oidText(data: Bytes, tlv: Tlv): string {
  expectTag(tlv, TAG.oid, "an object identifier");
  if (tlv.end === tlv.start) throw new DerError("an empty object identifier");
  const parts: number[] = [];
  let value = 0;
  for (let i = tlv.start; i < tlv.end; i++) {
    value = value * 128 + (data[i] & 0x7f);
    if (value > Number.MAX_SAFE_INTEGER) throw new DerError("an object identifier too large to read");
    if ((data[i] & 0x80) === 0) {
      if (parts.length === 0) {
        const first = value < 80 ? Math.floor(value / 40) : 2;
        parts.push(first, value - first * 40);
      } else {
        parts.push(value);
      }
      value = 0;
    } else if (i === tlv.end - 1) {
      throw new DerError("an object identifier cut short");
    }
  }
  return parts.join(".");
}

/** A UTCTime or GeneralizedTime in UTC ("...Z"), as a Date. */
export function timeValue(data: Bytes, tlv: Tlv): Date {
  let text = "";
  for (let i = tlv.start; i < tlv.end; i++) text += String.fromCharCode(data[i]);
  let match: RegExpExecArray | null;
  let year: number;
  if (tlv.tag === TAG.utcTime && (match = /^(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})Z$/.exec(text))) {
    year = Number(match[1]) + (Number(match[1]) < 50 ? 2000 : 1900);
  } else if (
    tlv.tag === TAG.generalizedTime && (match = /^(\d{4})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})Z$/.exec(text))
  ) {
    year = Number(match[1]);
  } else {
    throw new DerError("a time that can't be read");
  }
  const [month, day, hour, minute, second] = match.slice(2).map(Number);
  const time = Date.UTC(year, month - 1, day, hour, minute, second);
  if (Number.isNaN(time)) throw new DerError("a time that can't be read");
  return new Date(time);
}

/**
 * An ECDSA signature as X.509 writes it, SEQUENCE { r, s }, turned into the
 * r then s of `size` bytes each that Web Crypto verifies. Null when it
 * isn't one, or a number doesn't fit the curve.
 */
export function rawEcdsaSignature(der: Bytes, size: number): Bytes | null {
  try {
    const outer = readTlv(der, 0);
    if (outer.tag !== TAG.sequence || outer.end !== der.length) return null;
    const parts = children(der, outer);
    if (parts.length !== 2 || parts.some((part) => part.tag !== TAG.integer)) return null;
    const raw = new Uint8Array(size * 2);
    for (const [index, part] of parts.entries()) {
      let start = part.start;
      while (start < part.end - 1 && der[start] === 0) start++;
      const length = part.end - start;
      if (length < 1 || length > size) return null;
      raw.set(der.subarray(start, part.end), (index + 1) * size - length);
    }
    return raw;
  } catch {
    return null;
  }
}
