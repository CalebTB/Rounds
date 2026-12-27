import { assertEquals } from "jsr:@std/assert@1";
import { fromNotification, fromTransaction, type PassNotice, type Read } from "./notice.ts";
import { BUNDLE, DAY, notification, NOW, PURCHASE_UUID, renewal, transaction, unsigned } from "./test_support.ts";

function pass(read: Read): PassNotice {
  if (read.kind !== "pass") throw new Error(`expected a pass, got ${JSON.stringify(read)}`);
  return read.notice;
}

const iso = (time: number) => new Date(time).toISOString();

function notice(type: string, tx: Record<string, unknown>, renew?: Record<string, unknown>, overrides = {}) {
  return notification(type, {
    signedTransactionInfo: unsigned(tx),
    ...(renew ? { signedRenewalInfo: unsigned(renew) } : {}),
  }, overrides);
}

Deno.test("a purchase notice becomes the arguments of record_plus_transaction", () => {
  const read = fromNotification(notice("SUBSCRIBED", transaction(), renewal()), BUNDLE);
  assertEquals(read.kind === "pass" && read.type, "SUBSCRIBED");
  assertEquals(pass(read), {
    environment: "Production",
    original_transaction_id: "2000000000000001",
    product_id: "com.calebbyers.rounds.plus.1.yearly",
    token: PURCHASE_UUID,
    expires_at: iso(NOW + 364 * DAY),
    revoked_at: null,
    signed_at: iso(NOW),
    has_renewal: true,
    renews: true,
    grace_until: null,
    transaction_id: "2000000000000002",
    purchased_at: iso(NOW - DAY),
    price_milli: 39990,
    currency: "USD",
  });
});

Deno.test("what Apple charged is read as Apple signed it, or left out", () => {
  const read = (tx: Record<string, unknown>) => {
    const notice = pass(fromTransaction(transaction(tx), BUNDLE));
    return [notice.transaction_id, notice.purchased_at, notice.price_milli, notice.currency];
  };
  // A renewal: its own id and its own charge, in the storefront's currency.
  assertEquals(
    read({ transactionId: "2000000000000009", purchaseDate: NOW, price: 54990, currency: "cad" }),
    ["2000000000000009", iso(NOW), 54990, "CAD"],
  );
  // Free, as an offer can be: a price of nothing is still Apple's price.
  assertEquals(read({ price: 0 })[2], 0);
  // Apple signs a whole number. Anything else isn't a price.
  for (const price of [undefined, null, "39990", 39.99, -1, Number.NaN, 2 ** 60]) {
    assertEquals(read({ price })[2], null);
  }
  for (const currency of [undefined, 840, "", "US", "USDX", "U$D"]) {
    assertEquals(read({ currency })[3], null);
  }
  assertEquals(read({ transactionId: undefined })[0], null);
  assertEquals(read({ transactionId: 2000000000000002 })[0], null);
  assertEquals(read({ purchaseDate: "yesterday" })[1], null);
});

Deno.test("a subscription Apple signed no charge for is still a pass", () => {
  const read = fromTransaction(
    transaction({ transactionId: undefined, purchaseDate: undefined, price: undefined, currency: undefined }),
    BUNDLE,
  );
  assertEquals(read.kind, "pass");
});

Deno.test("the notice's own signing time is the one kept, not the transaction's", () => {
  const read = fromNotification(
    notice("DID_RENEW", transaction({ signedDate: NOW - DAY }), renewal(), { signedDate: NOW + 5000 }),
    BUNDLE,
  );
  assertEquals(pass(read).signed_at, iso(NOW + 5000));
});

Deno.test("renewal turned off, grace days and a refund are read from what Apple signed", () => {
  const off = fromNotification(
    notice("DID_CHANGE_RENEWAL_STATUS", transaction(), renewal({ autoRenewStatus: 0 })),
    BUNDLE,
  );
  assertEquals(pass(off).renews, false);

  const grace = fromNotification(
    notice(
      "DID_FAIL_TO_RENEW",
      transaction({ expiresDate: NOW - DAY }),
      renewal({ gracePeriodExpiresDate: NOW + 15 * DAY, isInBillingRetryPeriod: true }),
    ),
    BUNDLE,
  );
  assertEquals(pass(grace).grace_until, iso(NOW + 15 * DAY));
  assertEquals(pass(grace).expires_at, iso(NOW - DAY));

  const refund = fromNotification(
    notice("REFUND", transaction({ revocationDate: NOW - 1000, revocationReason: 0 }), renewal()),
    BUNDLE,
  );
  assertEquals(pass(refund).revoked_at, iso(NOW - 1000));
});

Deno.test("the type of a notice decides nothing", () => {
  const a = pass(fromNotification(notice("SUBSCRIBED", transaction(), renewal()), BUNDLE));
  const b = pass(fromNotification(notice("SOMETHING_APPLE_ADDS_LATER", transaction(), renewal()), BUNDLE));
  assertEquals(a, b);
  const odd = fromNotification(notice("did renew; drop table", transaction(), renewal()), BUNDLE);
  assertEquals(odd.kind === "pass" && odd.type, "UNKNOWN");
});

Deno.test("a notice with no renewal information says so", () => {
  const read = pass(fromNotification(notice("DID_RENEW", transaction()), BUNDLE));
  assertEquals([read.has_renewal, read.renews, read.grace_until], [false, null, null]);
});

Deno.test("renewal information about another subscription is left out", () => {
  const read = pass(fromNotification(
    notice(
      "DID_RENEW",
      transaction(),
      renewal({ originalTransactionId: "999", gracePeriodExpiresDate: NOW + 30 * DAY }),
    ),
    BUNDLE,
  ));
  assertEquals([read.has_renewal, read.renews, read.grace_until], [false, null, null]);
});

Deno.test("a sandbox notice keeps its environment", () => {
  const read = pass(fromNotification(notice("SUBSCRIBED", transaction({ environment: "Sandbox" }), renewal()), BUNDLE));
  assertEquals(read.environment, "Sandbox");
});

Deno.test("a token that isn't a UUID is dropped; one in capitals is lowered", () => {
  assertEquals(pass(fromTransaction(transaction({ appAccountToken: "group-7" }), BUNDLE)).token, null);
  assertEquals(pass(fromTransaction(transaction({ appAccountToken: undefined }), BUNDLE)).token, null);
  assertEquals(pass(fromTransaction(transaction({ appAccountToken: 42 }), BUNDLE)).token, null);
  assertEquals(
    pass(fromTransaction(transaction({ appAccountToken: PURCHASE_UUID.toUpperCase() }), BUNDLE)).token,
    PURCHASE_UUID,
  );
});

Deno.test("a transaction from the phone is read the same way, with no renewal information", () => {
  assertEquals(pass(fromTransaction(transaction({ signedDate: NOW - 60000 }), BUNDLE)), {
    environment: "Production",
    original_transaction_id: "2000000000000001",
    product_id: "com.calebbyers.rounds.plus.1.yearly",
    token: PURCHASE_UUID,
    expires_at: iso(NOW + 364 * DAY),
    revoked_at: null,
    signed_at: iso(NOW - 60000),
    has_renewal: false,
    renews: null,
    grace_until: null,
    transaction_id: "2000000000000002",
    purchased_at: iso(NOW - DAY),
    price_milli: 39990,
    currency: "USD",
  });
});

Deno.test("another app's notice or transaction is wrong_app", () => {
  assertEquals(fromTransaction(transaction({ bundleId: "com.example.other" }), BUNDLE), { kind: "wrong_app" });
  assertEquals(
    fromNotification(
      notification("SUBSCRIBED", { bundleId: "com.example.other", signedTransactionInfo: unsigned(transaction()) }),
      BUNDLE,
    ),
    { kind: "wrong_app" },
  );
  // The notice says Rounds, the transaction inside it doesn't.
  assertEquals(
    fromNotification(notice("SUBSCRIBED", transaction({ bundleId: "com.example.other" }), renewal()), BUNDLE),
    { kind: "wrong_app" },
  );
  assertEquals(fromTransaction(transaction({ bundleId: undefined }), BUNDLE), { kind: "wrong_app" });
});

Deno.test("there is nothing to do for a test notice, or one with no transaction", () => {
  assertEquals(fromNotification(notification("TEST", {}), BUNDLE), { kind: "skip", why: "test", type: "TEST" });
  assertEquals(fromNotification(notification("EXTERNAL_PURCHASE_TOKEN", null), BUNDLE), {
    kind: "skip",
    why: "no_transaction",
    type: "EXTERNAL_PURCHASE_TOKEN",
  });
  assertEquals(fromNotification(notification("RENEWAL_EXTENSION", { summary: {} }), BUNDLE), {
    kind: "skip",
    why: "no_transaction",
    type: "RENEWAL_EXTENSION",
  });
  assertEquals(fromNotification(notification("X", null, { data: [1] }), BUNDLE).kind, "skip");
});

Deno.test("there is nothing to do for what isn't a bought subscription, or isn't a store", () => {
  const skip = (tx: Record<string, unknown>) => {
    const read = fromTransaction(transaction(tx), BUNDLE);
    return read.kind === "skip" ? read.why : read.kind;
  };
  assertEquals(skip({ type: "Consumable" }), "not_a_subscription");
  assertEquals(skip({ type: "Non-Consumable" }), "not_a_subscription");
  assertEquals(skip({ inAppOwnershipType: "FAMILY_SHARED" }), "family_shared");
  assertEquals(skip({ environment: "Xcode" }), "environment");
  assertEquals(skip({ environment: "LocalTesting" }), "environment");
  assertEquals(skip({ environment: undefined }), "environment");
});

Deno.test("a subscription missing an id, a product, an end or a signing time is bad", () => {
  for (const missing of ["originalTransactionId", "productId", "expiresDate", "signedDate"]) {
    assertEquals(fromTransaction(transaction({ [missing]: undefined }), BUNDLE), { kind: "bad" });
  }
  assertEquals(fromTransaction(transaction({ expiresDate: "2027-01-01" }), BUNDLE), { kind: "bad" });
  assertEquals(fromTransaction(transaction({ expiresDate: 8.7e15 }), BUNDLE), { kind: "bad" });
  assertEquals(fromTransaction(transaction({ originalTransactionId: 2000000000000001 }), BUNDLE), { kind: "bad" });
});

Deno.test("a notice whose inner parts can't be read is bad", () => {
  assertEquals(fromNotification(notification("SUBSCRIBED", { signedTransactionInfo: "not.a-jws" }), BUNDLE), {
    kind: "bad",
  });
  assertEquals(
    fromNotification(
      notification("SUBSCRIBED", { signedTransactionInfo: unsigned(transaction()), signedRenewalInfo: "x.y" }),
      BUNDLE,
    ),
    { kind: "bad" },
  );
});
