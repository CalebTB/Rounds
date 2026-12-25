import { assertEquals, assertRejects } from "jsr:@std/assert@1";
import { ChainError, INTERMEDIATE_MARKER, LEAF_MARKER, P256, verifyChain } from "./chain.ts";
import { parseCertificate } from "./x509.ts";
import { certificate, chain, DAY, fromBase64, keyPair, NOW } from "./test_support.ts";

const at = new Date(NOW);

Deno.test("parseCertificate reads the parts the chain check needs", async () => {
  const made = await chain();
  const leaf = parseCertificate(fromBase64(made.x5c[0]));
  const intermediate = parseCertificate(fromBase64(made.x5c[1]));
  assertEquals(leaf.curve, P256);
  assertEquals(leaf.isCa, false);
  assertEquals(leaf.extensions.has(LEAF_MARKER), true);
  assertEquals(leaf.issuer, intermediate.subject);
  assertEquals(intermediate.isCa, true);
  assertEquals(intermediate.extensions.has(INTERMEDIATE_MARKER), true);
  assertEquals(leaf.notBefore.getTime(), NOW - 365 * DAY);
  assertEquals(leaf.notAfter.getTime(), NOW + 365 * DAY);
});

Deno.test("a chain in Apple's shape, back to a root held here, gives its leaf", async () => {
  const made = await chain();
  const leaf = await verifyChain(made.x5c, [made.root], at);
  assertEquals(leaf.curve, P256);
});

Deno.test("the root in the chain is never the one trusted", async () => {
  const apple = await chain();
  const attacker = await chain();
  // A whole chain of the attacker's own, its own root included, against Apple's root.
  await assertRejects(() => verifyChain(attacker.x5c, [apple.root], at), ChainError);
  // The attacker's leaf and intermediate with Apple's root put last.
  await assertRejects(
    () => verifyChain([attacker.x5c[0], attacker.x5c[1], apple.x5c[2]], [apple.root], at),
    ChainError,
  );
  // No root held at all.
  await assertRejects(() => verifyChain(apple.x5c, [], at), ChainError);
});

Deno.test("a leaf from another intermediate is refused", async () => {
  const apple = await chain();
  const other = await chain();
  await assertRejects(() => verifyChain([other.x5c[0], apple.x5c[1], apple.x5c[2]], [apple.root], at), ChainError);
});

Deno.test("a leaf signed by the root's own key under the intermediate's name is refused", async () => {
  const apple = await chain();
  const keys = await keyPair("P-256");
  const leaf = await certificate({
    subject: "Test Leaf",
    publicKey: keys.publicKey,
    issuer: { ...apple.rootSigner, name: "Test Intermediate" },
    markers: [LEAF_MARKER],
  });
  await assertRejects(() => verifyChain([leaf, apple.x5c[1], apple.x5c[2]], [apple.root], at), ChainError);
});

Deno.test("a chain that isn't three certificates is refused", async () => {
  const made = await chain();
  await assertRejects(() => verifyChain([made.x5c[0], made.x5c[1]], [made.root], at), ChainError);
  await assertRejects(() => verifyChain([...made.x5c, made.x5c[2]], [made.root], at), ChainError);
  await assertRejects(() => verifyChain(undefined, [made.root], at), ChainError);
  await assertRejects(() => verifyChain("abc", [made.root], at), ChainError);
  await assertRejects(() => verifyChain([made.x5c[0], 7, made.x5c[2]], [made.root], at), ChainError);
});

Deno.test("certificates that can't be read are refused, not thrown as something else", async () => {
  const made = await chain();
  await assertRejects(() => verifyChain(["AAAA", made.x5c[1], made.x5c[2]], [made.root], at), ChainError);
  await assertRejects(() => verifyChain(["not base64!", made.x5c[1], made.x5c[2]], [made.root], at), ChainError);
  await assertRejects(
    () => verifyChain([made.x5c[0], made.x5c[0].slice(0, 80), made.x5c[2]], [made.root], at),
    ChainError,
  );
});

Deno.test("a leaf without Apple's App Store marker is refused", async () => {
  const made = await chain({ leaf: { markers: [] } });
  await assertRejects(() => verifyChain(made.x5c, [made.root], at), ChainError);
});

Deno.test("an intermediate without Apple's marker, or that may not sign others, is refused", async () => {
  const unmarked = await chain({ intermediate: { markers: [] } });
  await assertRejects(() => verifyChain(unmarked.x5c, [unmarked.root], at), ChainError);
  const notCa = await chain({ intermediate: { isCa: false } });
  await assertRejects(() => verifyChain(notCa.x5c, [notCa.root], at), ChainError);
});

Deno.test("an intermediate handed in as its own leaf is refused", async () => {
  const made = await chain();
  await assertRejects(() => verifyChain([made.x5c[1], made.x5c[1], made.x5c[2]], [made.root], at), ChainError);
});

Deno.test("every certificate must be good at the time asked", async () => {
  const expiredLeaf = await chain({ leaf: { notAfter: NOW - DAY } });
  await assertRejects(() => verifyChain(expiredLeaf.x5c, [expiredLeaf.root], at), ChainError);
  // The same leaf was good two days before.
  await verifyChain(expiredLeaf.x5c, [expiredLeaf.root], new Date(NOW - 2 * DAY));
  const notYet = await chain({ leaf: { notBefore: NOW + DAY } });
  await assertRejects(() => verifyChain(notYet.x5c, [notYet.root], at), ChainError);
  const expiredIntermediate = await chain({ intermediate: { notAfter: NOW - DAY } });
  await assertRejects(() => verifyChain(expiredIntermediate.x5c, [expiredIntermediate.root], at), ChainError);
  const good = await chain();
  await assertRejects(() => verifyChain(good.x5c, [good.root], new Date(NOW + 400 * DAY)), ChainError);
});
