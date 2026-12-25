import { assertEquals } from "jsr:@std/assert@1";
import { handle } from "./handler.ts";
import { StoreError } from "./pass_store.ts";
import {
  chain,
  DAY,
  notification,
  NOW,
  post,
  PURCHASE_UUID,
  renewal,
  sign,
  transaction,
  unsigned,
  world,
} from "./test_support.ts";

const apple = await chain();

async function signedNotice(
  type: string,
  tx: Record<string, unknown> | null,
  renew?: Record<string, unknown>,
  from = apple,
) {
  const data = tx
    ? { signedTransactionInfo: unsigned(tx), ...(renew ? { signedRenewalInfo: unsigned(renew) } : {}) }
    : null;
  return { signedPayload: await sign(notification(type, type === "TEST" ? {} : data), from) };
}

async function answer(response: Response): Promise<[number, unknown]> {
  return [response.status, response.status === 405 ? null : await response.json()];
}

Deno.test("Apple's purchase notice is recorded", async () => {
  const { store, logs, deps } = world([apple.root]);
  const response = await handle(post(await signedNotice("SUBSCRIBED", transaction(), renewal())), deps);
  assertEquals(await answer(response), [200, { status: "recorded" }]);
  assertEquals(response.headers.get("Cache-Control"), "no-store");
  assertEquals(store!.calls.length, 1);
  assertEquals(store!.calls[0].token, PURCHASE_UUID);
  assertEquals(store!.calls[0].product_id, "com.calebbyers.rounds.plus.1.yearly");
  assertEquals(store!.calls[0].expires_at, new Date(NOW + 364 * DAY).toISOString());
  assertEquals(store!.calls[0].has_renewal, true);
  assertEquals(logs, ["apple-notices: notice SUBSCRIBED recorded"]);
});

Deno.test("the phone's signed transaction is recorded the same way", async () => {
  const { store, logs, deps } = world([apple.root]);
  const response = await handle(post({ signedTransaction: await sign(transaction(), apple) }), deps);
  assertEquals(await answer(response), [200, { status: "recorded" }]);
  assertEquals(store!.calls.length, 1);
  assertEquals([store!.calls[0].token, store!.calls[0].has_renewal], [PURCHASE_UUID, false]);
  assertEquals(logs, ["apple-notices: phone TRANSACTION recorded"]);
});

Deno.test("what the database made of it is passed back, with 200 so Apple doesn't send it again", async () => {
  for (const outcome of ["noted", "stale", "unknown_token", "unknown_product"] as const) {
    const { store, deps } = world([apple.root]);
    store!.answer = outcome;
    const response = await handle(post(await signedNotice("DID_RENEW", transaction(), renewal())), deps);
    assertEquals(await answer(response), [200, { status: outcome }]);
  }
});

Deno.test("a notice nobody at Apple signed changes nothing", async () => {
  const attacker = await chain();
  const { store, logs, deps } = world([apple.root]);
  const forged = await handle(post(await signedNotice("SUBSCRIBED", transaction(), renewal(), attacker)), deps);
  assertEquals(await answer(forged), [400, { error: "not_apple" }]);
  const transactionOnly = await handle(post({ signedTransaction: await sign(transaction(), attacker) }), deps);
  assertEquals(await answer(transactionOnly), [400, { error: "not_apple" }]);
  const plain = await handle(post({ signedTransaction: unsigned(transaction()) }), deps);
  assertEquals(await answer(plain), [400, { error: "not_apple" }]);
  assertEquals(store!.calls.length, 0);
  assertEquals(logs, [
    "apple-notices: notice not_apple",
    "apple-notices: phone not_apple",
    "apple-notices: phone not_apple",
  ]);
});

Deno.test("a pass can't be asked for in plain words", async () => {
  const { store, deps } = world([apple.root]);
  for (
    const body of [
      { group_id: "1d3f5a7c-9e2b-4d6f-8a1c-3e5f7a9b1c2d", state: "active" },
      { signedPayload: { notificationType: "SUBSCRIBED" } },
      { signedTransaction: transaction() },
      transaction(),
      [await sign(transaction(), apple)],
      "signedPayload",
      null,
    ]
  ) {
    const response = await handle(post(body), deps);
    assertEquals(await answer(response), [400, { error: "bad_request" }]);
  }
  assertEquals((await handle(post(null, { raw: "{" }), deps)).status, 400);
  assertEquals((await handle(post(null, { raw: "" }), deps)).status, 400);
  assertEquals(store!.calls.length, 0);
});

Deno.test("a signed notice is not taken as a transaction, nor the other way round", async () => {
  const { store, deps } = world([apple.root]);
  const notice = await signedNotice("SUBSCRIBED", transaction(), renewal());
  // A notice's own payload has no bundle id at its top: it isn't this app's transaction.
  assertEquals(await answer(await handle(post({ signedTransaction: notice.signedPayload }), deps)), [400, {
    error: "wrong_app",
  }]);
  // A transaction has no data: as a notice there is nothing in it.
  const asNotice = await handle(post({ signedPayload: await sign(transaction(), apple) }), deps);
  assertEquals(await answer(asNotice), [200, { status: "ignored" }]);
  assertEquals(store!.calls.length, 0);
});

Deno.test("another app's purchase, signed by Apple, is refused", async () => {
  const { store, logs, deps } = world([apple.root]);
  const response = await handle(
    post({ signedTransaction: await sign(transaction({ bundleId: "com.example.other" }), apple) }),
    deps,
  );
  assertEquals(await answer(response), [400, { error: "wrong_app" }]);
  assertEquals(store!.calls.length, 0);
  assertEquals(logs, ["apple-notices: phone wrong_app"]);
});

Deno.test("Apple's test notice is answered and nothing is written", async () => {
  const { store, logs, deps } = world([apple.root]);
  const response = await handle(post(await signedNotice("TEST", null)), deps);
  assertEquals(await answer(response), [200, { status: "test" }]);
  assertEquals(store!.calls.length, 0);
  assertEquals(logs, ["apple-notices: notice TEST test"]);
});

Deno.test("a notice there is nothing to do for is answered 200", async () => {
  const { store, logs, deps } = world([apple.root]);
  const consumable = await handle(
    post(await signedNotice("ONE_TIME_CHARGE", transaction({ type: "Consumable" }))),
    deps,
  );
  assertEquals(await answer(consumable), [200, { status: "ignored" }]);
  const shared = await handle(
    post(await signedNotice("SUBSCRIBED", transaction({ inAppOwnershipType: "FAMILY_SHARED" }), renewal())),
    deps,
  );
  assertEquals(await answer(shared), [200, { status: "ignored" }]);
  assertEquals(store!.calls.length, 0);
  assertEquals(logs, [
    "apple-notices: notice ONE_TIME_CHARGE not_a_subscription",
    "apple-notices: notice SUBSCRIBED family_shared",
  ]);
});

Deno.test("a signed subscription that can't be read is a bad request", async () => {
  const { store, deps } = world([apple.root]);
  const response = await handle(
    post({ signedTransaction: await sign(transaction({ expiresDate: undefined }), apple) }),
    deps,
  );
  assertEquals(await answer(response), [400, { error: "bad_request" }]);
  assertEquals(store!.calls.length, 0);
});

Deno.test("when the database can't take it, Apple is told to try again", async () => {
  const { store, logs, deps } = world([apple.root]);
  store!.failure = new StoreError(500, "XX000");
  const response = await handle(post(await signedNotice("DID_RENEW", transaction(), renewal())), deps);
  assertEquals(await answer(response), [503, { error: "store_failed" }]);
  assertEquals(logs, ["apple-notices: notice DID_RENEW store_failed 500 XX000"]);
});

Deno.test("with no database configured, a real notice is asked for again and a forged one still refused", async () => {
  const { logs, deps } = world([apple.root], { store: null });
  const response = await handle(post(await signedNotice("SUBSCRIBED", transaction(), renewal())), deps);
  assertEquals(await answer(response), [503, { error: "not_configured" }]);
  const forged = await handle(post({ signedTransaction: unsigned(transaction()) }), deps);
  assertEquals(forged.status, 400);
  assertEquals(logs[0], "apple-notices: notice SUBSCRIBED not_configured");
});

Deno.test("only POST is answered", async () => {
  const { deps } = world([apple.root]);
  for (const method of ["GET", "PUT", "DELETE", "OPTIONS"]) {
    const response = await handle(post(null, { method }), deps);
    assertEquals([response.status, response.headers.get("Allow")], [405, "POST"]);
  }
});

Deno.test("a body over the limit is refused before anything is checked", async () => {
  const { store, deps } = world([apple.root]);
  const big = {
    signedPayload: (await signedNotice("SUBSCRIBED", transaction(), renewal())).signedPayload,
    padding: "x".repeat(200 * 1024),
  };
  assertEquals(await answer(await handle(post(big), deps)), [400, { error: "bad_request" }]);
  assertEquals(store!.calls.length, 0);
});

Deno.test("a body sent in pieces with no length is cut off at the limit", async () => {
  const { store, deps } = world([apple.root]);
  let sent = 0;
  const piece = new TextEncoder().encode("x".repeat(64 * 1024));
  const body = new ReadableStream<Uint8Array>({
    pull(controller) {
      sent++;
      if (sent > 100) controller.close();
      else controller.enqueue(piece);
    },
  });
  const request = new Request("https://example.test/functions/v1/apple-notices", { method: "POST", body });
  assertEquals(await answer(await handle(request, deps)), [400, { error: "bad_request" }]);
  assertEquals(sent < 10, true);
  assertEquals(store!.calls.length, 0);
});

Deno.test("nothing Apple sent is written to the log", async () => {
  const { logs, deps } = world([apple.root]);
  const notice = await signedNotice("SUBSCRIBED", transaction(), renewal());
  await handle(post(notice), deps);
  await handle(post({ signedTransaction: await sign(transaction(), apple) }), deps);
  await handle(post({ signedTransaction: "aaa.bbb.ccc" }), deps);
  const all = logs.join("\n");
  for (const secret of [PURCHASE_UUID, "2000000000000001", notice.signedPayload.slice(0, 40), "aaa.bbb.ccc"]) {
    assertEquals(all.includes(secret), false);
  }
});
