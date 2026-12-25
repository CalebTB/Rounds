import { assertEquals, assertRejects } from "jsr:@std/assert@1";
import { APPLE_ROOT_CA_G3_SHA256, APPLE_ROOTS } from "./apple_root.ts";
import { APPLE_STORE_LEAF_2021, APPLE_WWDR_G6 } from "./apple_certs_fixture.ts";
import { ChainError, P256, signedBy, verifyChain } from "./chain.ts";
import { parseCertificate } from "./x509.ts";
import { chain, toBase64 } from "./test_support.ts";

Deno.test("the root held is Apple Root CA - G3, by its fingerprint", async () => {
  assertEquals(APPLE_ROOTS.length, 1);
  const digest = new Uint8Array(await crypto.subtle.digest("SHA-256", APPLE_ROOTS[0]));
  const hex = [...digest].map((byte) => byte.toString(16).padStart(2, "0")).join("");
  assertEquals(hex, APPLE_ROOT_CA_G3_SHA256);
  assertEquals(hex, "63343abfb89a6a03ebb57e9b3f5fa7be7c4f5c756f3017b3a8c488c3653e9179");
});

Deno.test("the root reads as a certificate, signed itself, good until 2039", async () => {
  const root = parseCertificate(APPLE_ROOTS[0]);
  assertEquals(root.isCa, true);
  assertEquals(root.curve, "1.3.132.0.34");
  assertEquals(root.subject, root.issuer);
  assertEquals(await signedBy(root, root), true);
  assertEquals(root.notBefore.toISOString(), "2014-04-30T18:19:06.000Z");
  assertEquals(root.notAfter.toISOString(), "2039-04-30T18:19:06.000Z");
});

Deno.test("a real chain of Apple's is proven back to the root, while its leaf was good", async () => {
  const x5c = [APPLE_STORE_LEAF_2021, APPLE_WWDR_G6, toBase64(APPLE_ROOTS[0])];
  const leaf = await verifyChain(x5c, APPLE_ROOTS, new Date(Date.UTC(2022, 5, 1)));
  assertEquals(leaf.curve, P256);
  // That leaf ran out in September 2023.
  await assertRejects(() => verifyChain(x5c, APPLE_ROOTS, new Date(Date.UTC(2024, 0, 1))), ChainError);
});

Deno.test("a chain that isn't Apple's doesn't reach Apple's root", async () => {
  const made = await chain();
  await assertRejects(() => verifyChain(made.x5c, APPLE_ROOTS, new Date()), ChainError);
});
