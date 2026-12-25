import { assertEquals, assertRejects, assertThrows } from "jsr:@std/assert@1";
import { JwsError, payloadOf, verifyAppleJws } from "./jws.ts";
import { base64url, chain, DAY, NOW, sign, unsigned } from "./test_support.ts";

const now = new Date(NOW);
const part = (value: unknown) => base64url(new TextEncoder().encode(JSON.stringify(value)));

Deno.test("a JWS signed by the leaf of a proven chain gives its payload", async () => {
  const apple = await chain();
  const jws = await sign({ hello: "there", signedDate: NOW }, apple);
  assertEquals(await verifyAppleJws(jws, [apple.root], now), { hello: "there", signedDate: NOW });
});

Deno.test("a payload changed after signing is refused", async () => {
  const apple = await chain();
  const [header, , signature] = (await sign({ expiresDate: 1 }, apple)).split(".");
  const forged = `${header}.${part({ expiresDate: 9999999999999 })}.${signature}`;
  await assertRejects(() => verifyAppleJws(forged, [apple.root], now), JwsError);
});

Deno.test("a header changed after signing is refused", async () => {
  const apple = await chain();
  const [, payload, signature] = (await sign({ a: 1 }, apple)).split(".");
  const header = part({ alg: "ES256", x5c: apple.x5c, kid: "added" });
  await assertRejects(() => verifyAppleJws(`${header}.${payload}.${signature}`, [apple.root], now), JwsError);
});

Deno.test("a signature by a key that isn't the leaf's is refused", async () => {
  const apple = await chain();
  const other = await chain();
  const jws = await sign({ a: 1 }, { x5c: apple.x5c, leafKey: other.leafKey });
  await assertRejects(() => verifyAppleJws(jws, [apple.root], now), JwsError);
});

Deno.test("someone else's whole chain is refused", async () => {
  const apple = await chain();
  const attacker = await chain();
  const jws = await sign({ a: 1 }, attacker);
  await assertRejects(() => verifyAppleJws(jws, [apple.root], now), JwsError);
});

Deno.test("any algorithm but ES256 is refused, none included", async () => {
  const apple = await chain();
  for (const alg of ["none", "HS256", "ES384", "RS256", undefined]) {
    const jws = await sign({ a: 1 }, apple, { alg });
    await assertRejects(() => verifyAppleJws(jws, [apple.root], now), JwsError);
  }
  const [header, payload] = (await sign({ a: 1 }, apple, { alg: "none" })).split(".");
  await assertRejects(() => verifyAppleJws(`${header}.${payload}.`, [apple.root], now), JwsError);
});

Deno.test("a JWS with no chain, or a key in its header instead, is refused", async () => {
  const apple = await chain();
  await assertRejects(
    async () => verifyAppleJws(await sign({ a: 1 }, apple, { x5c: undefined }), [apple.root], now),
    JwsError,
  );
  await assertRejects(
    async () => verifyAppleJws(await sign({ a: 1 }, apple, { x5c: [], jwk: { kty: "EC" } }), [apple.root], now),
    JwsError,
  );
  await assertRejects(() => verifyAppleJws(unsigned({ a: 1 }), [apple.root], now), JwsError);
});

Deno.test("a leaf whose key isn't P-256 can't sign ES256", async () => {
  const apple = await chain({ leafCurve: "P-384" });
  const signed = `${part({ alg: "ES256", x5c: apple.x5c })}.${part({ a: 1 })}`;
  const signature = await crypto.subtle.sign(
    { name: "ECDSA", hash: "SHA-256" },
    apple.leafKey,
    new TextEncoder().encode(signed),
  );
  const jws = `${signed}.${base64url(new Uint8Array(signature))}`;
  await assertRejects(() => verifyAppleJws(jws, [apple.root], now), JwsError);
});

Deno.test("what isn't a JWS at all is refused", async () => {
  const apple = await chain();
  for (
    const value of ["", "a.b", "a.b.c.d", "..", "a..c", "!!!.e30.AAAA", 7, null, undefined, { signedPayload: "x" }]
  ) {
    await assertRejects(() => verifyAppleJws(value, [apple.root], now), JwsError);
  }
  const good = await sign({ a: 1 }, apple);
  const [header, , signature] = good.split(".");
  await assertRejects(
    () => verifyAppleJws(`${header}.${base64url(new TextEncoder().encode("[1]"))}.${signature}`, [apple.root], now),
    JwsError,
  );
  await assertRejects(
    () => verifyAppleJws(`${header}.${base64url(new TextEncoder().encode("{"))}.${signature}`, [apple.root], now),
    JwsError,
  );
  await assertRejects(() => verifyAppleJws(`${good.slice(0, -4)}`, [apple.root], now), JwsError);
});

Deno.test("the certificates must be good when Apple signed, not when it arrives", async () => {
  // The leaf ran out yesterday. Something signed two days ago is still Apple's.
  const apple = await chain({ leaf: { notAfter: NOW - DAY } });
  const old = await sign({ signedDate: NOW - 2 * DAY }, apple);
  assertEquals((await verifyAppleJws(old, [apple.root], now)).signedDate, NOW - 2 * DAY);
  // Something that says it was signed after the leaf ran out is not.
  await assertRejects(async () => verifyAppleJws(await sign({ signedDate: NOW }, apple), [apple.root], now), JwsError);
  // With no date of its own, now decides.
  await assertRejects(async () => verifyAppleJws(await sign({ a: 1 }, apple), [apple.root], now), JwsError);
  await assertRejects(
    async () => verifyAppleJws(await sign({ signedDate: "long ago" }, apple), [apple.root], now),
    JwsError,
  );
});

Deno.test("payloadOf reads a payload and checks no signature", () => {
  assertEquals(payloadOf(unsigned({ productId: "p" })), { productId: "p" });
  assertThrows(() => payloadOf("a.b"), JwsError);
  assertThrows(() => payloadOf(7), JwsError);
  assertThrows(() => payloadOf(`e30.${base64url(new TextEncoder().encode("7"))}.AAAA`), JwsError);
});
