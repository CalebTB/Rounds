// The shared secret between the database's kick_send_push and send-push:
// the Vault secret send_push_secret, sent in the x-send-push-secret header,
// and the function secret SEND_PUSH_SECRET. Nothing runs without it.

export const SECRET_HEADER = "x-send-push-secret";

/**
 * Whether [given] is the expected secret. Never true when no secret is set,
 * so a function deployed without one refuses everyone. Compares every byte
 * whatever the first difference, so the time taken says nothing.
 */
export function secretMatches(given: string | null, expected: string | undefined): boolean {
  if (!expected || given === null) return false;
  const a = new TextEncoder().encode(given);
  const b = new TextEncoder().encode(expected);
  let difference = a.length ^ b.length;
  for (let i = 0; i < b.length; i++) {
    difference |= (a[i] ?? 0) ^ b[i];
  }
  return difference === 0;
}
