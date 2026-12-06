import { assert, assertEquals, assertRejects } from "jsr:@std/assert@1";
import { clientSecret, importSigningKey, pemBody } from "./client_secret.ts";
import { decodeJwt, testKey } from "./test_support.ts";

const NOW = new Date("2026-12-06T10:00:00Z");
const NOW_SECONDS = Math.floor(NOW.getTime() / 1000);

Deno.test("the client secret is an ES256 JWT with Apple's header and claims, signed by the key", async () => {
  const { pem, publicKey } = await testKey();
  const secret = await clientSecret(
    { teamId: "8BMWV7FR7N", keyId: "ABC123DEFG", clientId: "com.calebbyers.rounds", now: NOW },
    await importSigningKey(pem),
  );
  const jwt = await decodeJwt(secret, publicKey);
  assertEquals(jwt.header, { alg: "ES256", kid: "ABC123DEFG" });
  assertEquals(jwt.claims, {
    iss: "8BMWV7FR7N",
    iat: NOW_SECONDS,
    exp: NOW_SECONDS + 300,
    aud: "https://appleid.apple.com",
    sub: "com.calebbyers.rounds",
  });
  assertEquals(jwt.signatureBytes, 64, "raw r||s, not DER");
  assert(jwt.verified, "the signature verifies against the test key's public half");
});

Deno.test("a secret signed by another key doesn't verify", async () => {
  const signer = await testKey();
  const other = await testKey();
  const secret = await clientSecret(
    { teamId: "T", keyId: "K", clientId: "C", now: NOW },
    await importSigningKey(signer.pem),
  );
  assertEquals((await decodeJwt(secret, other.publicKey)).verified, false);
});

Deno.test("a PEM whose line breaks were stored as literal \\n still imports", async () => {
  const { pem } = await testKey();
  const flattened = pem.replace(/\n/g, "\\n");
  assertEquals(pemBody(flattened), pemBody(pem));
  await importSigningKey(flattened);
});

Deno.test("a key that isn't PKCS#8 P-256 fails to import", async () => {
  await assertRejects(() => importSigningKey("-----BEGIN PRIVATE KEY-----\nAAAA\n-----END PRIVATE KEY-----"));
});
