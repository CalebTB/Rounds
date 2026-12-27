// Turns what Apple signed into the one row record_plus_transaction takes. Two
// things arrive: an App Store Server Notification (version 2), whose
// payload carries a signed transaction and, usually, signed renewal
// information; and a signed transaction on its own, handed over by the
// phone that made the purchase. Both are already proven by the time they
// get here (jws.ts).

import { type Payload, payloadOf } from "./jws.ts";

/**
 * The arguments of the SQL function record_plus_transaction: the pass, as
 * record_plus_notice took it (plus-1), and what Apple charged for this
 * transaction (plus-3), which the buyer may share with the group.
 */
export type PassNotice = {
  environment: "Production" | "Sandbox";
  original_transaction_id: string;
  product_id: string;
  token: string | null;
  expires_at: string;
  revoked_at: string | null;
  signed_at: string;
  has_renewal: boolean;
  renews: boolean | null;
  grace_until: string | null;
  /** This transaction's own id: a renewal has a new one. */
  transaction_id: string | null;
  /** When Apple charged for it. */
  purchased_at: string | null;
  /** Apple's price times 1000, in currency. Null when Apple signed none. */
  price_milli: number | null;
  /** ISO 4217, in capitals. */
  currency: string | null;
};

/**
 * What a payload came to: a pass to record, something there is nothing to
 * do for, or something that isn't this app's.
 *   test                Apple's test notification
 *   no_transaction      a notification with no transaction in it
 *   not_a_subscription  a purchase that isn't an auto-renewable subscription
 *   family_shared       a subscription shared through Family Sharing
 *   environment         neither Production nor Sandbox (Xcode's local tests)
 */
export type Skip = "test" | "no_transaction" | "not_a_subscription" | "family_shared" | "environment";
export type Read =
  | { kind: "pass"; notice: PassNotice; type: string }
  | { kind: "skip"; why: Skip; type: string }
  | { kind: "wrong_app" }
  | { kind: "bad" };

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function text(value: unknown): string | null {
  return typeof value === "string" && value !== "" ? value : null;
}

/** Apple's times are milliseconds since 1970. */
function time(value: unknown): string | null {
  if (typeof value !== "number" || !Number.isFinite(value)) return null;
  const date = new Date(value);
  return Number.isNaN(date.getTime()) ? null : date.toISOString();
}

/** Apple's price: a whole number, the price times 1000. */
function milli(value: unknown): number | null {
  return typeof value === "number" && Number.isSafeInteger(value) && value >= 0 ? value : null;
}

/** A currency as ISO 4217 writes it: three letters. */
function currencyCode(value: unknown): string | null {
  return typeof value === "string" && /^[A-Za-z]{3}$/.test(value) ? value.toUpperCase() : null;
}

/** A notification type as a short word for the log: letters and underscores only. */
function typeWord(value: unknown): string {
  return typeof value === "string" && /^[A-Z_]{1,40}$/.test(value) ? value : "UNKNOWN";
}

type Renewal = { renews: boolean; grace_until: string | null };

function fromTransactionPayload(
  transaction: Payload,
  bundleId: string,
  signedAt: string | null,
  renewal: Renewal | null,
  type: string,
): Read {
  if (transaction.bundleId !== bundleId) return { kind: "wrong_app" };
  if (transaction.environment !== "Production" && transaction.environment !== "Sandbox") {
    return { kind: "skip", why: "environment", type };
  }
  if (transaction.type !== "Auto-Renewable Subscription") return { kind: "skip", why: "not_a_subscription", type };
  if (transaction.inAppOwnershipType === "FAMILY_SHARED") return { kind: "skip", why: "family_shared", type };

  const originalTransactionId = text(transaction.originalTransactionId);
  const productId = text(transaction.productId);
  const expiresAt = time(transaction.expiresDate);
  const signed = signedAt ?? time(transaction.signedDate);
  if (!originalTransactionId || !productId || !expiresAt || !signed) return { kind: "bad" };

  const token = text(transaction.appAccountToken);
  return {
    kind: "pass",
    type,
    notice: {
      environment: transaction.environment,
      original_transaction_id: originalTransactionId,
      product_id: productId,
      token: token && UUID.test(token) ? token.toLowerCase() : null,
      expires_at: expiresAt,
      revoked_at: time(transaction.revocationDate),
      signed_at: signed,
      has_renewal: renewal !== null,
      renews: renewal ? renewal.renews : null,
      grace_until: renewal ? renewal.grace_until : null,
      transaction_id: text(transaction.transactionId),
      purchased_at: time(transaction.purchaseDate),
      price_milli: milli(transaction.price),
      currency: currencyCode(transaction.currency),
    },
  };
}

/** A signed transaction on its own, as the phone hands it over. */
export function fromTransaction(transaction: Payload, bundleId: string): Read {
  return fromTransactionPayload(transaction, bundleId, null, null, "TRANSACTION");
}

/**
 * A version 2 notification. Its type isn't used to decide anything: the
 * transaction's own dates and the renewal information say what the pass is
 * now, whatever the notification was sent for.
 */
export function fromNotification(notification: Payload, bundleId: string): Read {
  const type = typeWord(notification.notificationType);
  if (type === "TEST") return { kind: "skip", why: "test", type };
  const data = notification.data;
  if (typeof data !== "object" || data === null || Array.isArray(data)) {
    return { kind: "skip", why: "no_transaction", type };
  }
  const { bundleId: dataBundleId, signedTransactionInfo, signedRenewalInfo } = data as Payload;
  if (dataBundleId !== bundleId) return { kind: "wrong_app" };
  if (typeof signedTransactionInfo !== "string") return { kind: "skip", why: "no_transaction", type };

  let transaction: Payload;
  let renewal: Renewal | null = null;
  try {
    transaction = payloadOf(signedTransactionInfo);
    if (typeof signedRenewalInfo === "string") {
      const info = payloadOf(signedRenewalInfo);
      // The renewal information must be about the same subscription.
      if (info.originalTransactionId === transaction.originalTransactionId) {
        renewal = { renews: info.autoRenewStatus === 1, grace_until: time(info.gracePeriodExpiresDate) };
      }
    }
  } catch {
    return { kind: "bad" };
  }
  return fromTransactionPayload(transaction, bundleId, time(notification.signedDate), renewal, type);
}
