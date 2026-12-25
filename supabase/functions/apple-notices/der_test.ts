import { assertEquals, assertThrows } from "jsr:@std/assert@1";
import { children, DerError, oidText, rawEcdsaSignature, readTlv, TAG, timeValue } from "./der.ts";
import { derSignature, oid, tlv } from "./test_support.ts";

const bytes = (...values: number[]) => new Uint8Array(values);

Deno.test("readTlv reads a short and a long length", () => {
  assertEquals(readTlv(bytes(0x04, 0x02, 1, 2), 0), { tag: 0x04, headerStart: 0, start: 2, end: 4 });
  const long = tlv(0x04, new Uint8Array(300));
  assertEquals(readTlv(long, 0), { tag: 0x04, headerStart: 0, start: 4, end: 304 });
});

Deno.test("readTlv refuses a value that runs past its end, or a length it can't read", () => {
  assertThrows(() => readTlv(bytes(0x04, 0x05, 1, 2), 0), DerError);
  assertThrows(() => readTlv(bytes(0x04), 0), DerError);
  assertThrows(() => readTlv(bytes(0x04, 0x80, 1, 2), 0), DerError);
  assertThrows(() => readTlv(bytes(0x04, 0x84, 0, 0, 0, 1, 9), 0), DerError);
  assertThrows(() => readTlv(bytes(0x1f, 0x01, 0), 0), DerError);
  assertThrows(() => readTlv(bytes(0x04, 0x02, 1, 2), 0, 3), DerError);
});

Deno.test("children walks a sequence and refuses a child that overruns it", () => {
  const data = tlv(0x30, tlv(0x02, bytes(1)), tlv(0x04, bytes(2, 3)));
  assertEquals(children(data, readTlv(data, 0)).map((child) => child.tag), [0x02, 0x04]);
  const broken = bytes(0x30, 0x03, 0x02, 0x05, 1);
  assertThrows(() => children(broken, readTlv(broken, 0)), DerError);
});

Deno.test("oidText reads Apple's marker and refuses one cut short", () => {
  const data = oid("1.2.840.113635.100.6.11.1");
  assertEquals(oidText(data, readTlv(data, 0)), "1.2.840.113635.100.6.11.1");
  const p384 = oid("1.3.132.0.34");
  assertEquals(oidText(p384, readTlv(p384, 0)), "1.3.132.0.34");
  const cut = bytes(0x06, 0x02, 0x2a, 0x86);
  assertThrows(() => oidText(cut, readTlv(cut, 0)), DerError);
  const empty = bytes(0x06, 0x00);
  assertThrows(() => oidText(empty, readTlv(empty, 0)), DerError);
});

Deno.test("timeValue reads both kinds of time, in UTC", () => {
  const text = (tag: number, value: string) => tlv(tag, new TextEncoder().encode(value) as Uint8Array<ArrayBuffer>);
  const utc = text(TAG.utcTime, "390430181906Z");
  assertEquals(timeValue(utc, readTlv(utc, 0)).toISOString(), "2039-04-30T18:19:06.000Z");
  const old = text(TAG.utcTime, "990101000000Z");
  assertEquals(timeValue(old, readTlv(old, 0)).toISOString(), "1999-01-01T00:00:00.000Z");
  const general = text(TAG.generalizedTime, "20510101120000Z");
  assertEquals(timeValue(general, readTlv(general, 0)).toISOString(), "2051-01-01T12:00:00.000Z");
  const local = text(TAG.utcTime, "390430181906+0100");
  assertThrows(() => timeValue(local, readTlv(local, 0)), DerError);
});

Deno.test("rawEcdsaSignature pads short numbers and drops the sign byte", () => {
  const raw = new Uint8Array(64);
  raw[1] = 0x7f; // r starts with a zero byte: DER writes it shorter
  raw[32] = 0x80; // s has its top bit set: DER adds a zero in front
  raw[63] = 0x01;
  assertEquals(rawEcdsaSignature(derSignature(raw), 32), raw);
});

Deno.test("rawEcdsaSignature refuses what isn't a signature of that size", () => {
  const raw = crypto.getRandomValues(new Uint8Array(96));
  raw[0] |= 1;
  assertEquals(rawEcdsaSignature(derSignature(raw), 32), null);
  assertEquals(rawEcdsaSignature(bytes(0x30, 0x03, 0x02, 0x01, 0x01), 32), null);
  assertEquals(rawEcdsaSignature(bytes(0x04, 0x00), 32), null);
  assertEquals(rawEcdsaSignature(new Uint8Array([...derSignature(new Uint8Array(64).fill(1)), 0]), 32), null);
});
