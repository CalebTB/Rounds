// What the page is told when something is refused: an HTTP status and a
// stable code in {"error": "<code>"}. The database's SQLSTATEs map here;
// anything not listed is server_error.

export type ErrorCode =
  | "bad_request"
  | "origin_not_allowed"
  | "method_not_allowed"
  | "not_configured"
  | "turnstile_failed"
  | "turnstile_unavailable"
  | "too_many_tries"
  | "too_many_answers"
  | "too_many_guests"
  | "guest_not_found"
  | "event_cancelled"
  | "bring_list_off"
  | "slot_not_found"
  | "slot_taken"
  | "already_claimed"
  | "not_your_slot"
  | "invalid_answer"
  | "not_signed_in"
  | "invalid_email"
  | "too_many_codes"
  | "email_unavailable"
  | "server_error";

export const STATUS: Record<ErrorCode, number> = {
  bad_request: 400,
  origin_not_allowed: 403,
  method_not_allowed: 405,
  not_configured: 503,
  turnstile_failed: 403,
  turnstile_unavailable: 502,
  too_many_tries: 429,
  too_many_answers: 429,
  too_many_guests: 409,
  guest_not_found: 404,
  event_cancelled: 409,
  bring_list_off: 409,
  slot_not_found: 404,
  slot_taken: 409,
  already_claimed: 409,
  not_your_slot: 409,
  invalid_answer: 422,
  not_signed_in: 401,
  invalid_email: 422,
  too_many_codes: 429,
  email_unavailable: 502,
  server_error: 500,
};

/** The SQLSTATEs the guest functions raise, by the page's code. */
const BY_SQLSTATE: Record<string, ErrorCode> = {
  RD052: "too_many_tries",
  RD053: "too_many_answers",
  // A new guest on an event that already has all the web guests it can.
  RD080: "too_many_guests",
  // A wrong code or a wrong token on the bring list: the SQL no longer
  // tells them apart, so a probe learns nothing about the code.
  RD055: "guest_not_found",
  RD015: "event_cancelled",
  RD039: "bring_list_off",
  RD040: "slot_not_found",
  RD041: "slot_taken",
  RD042: "already_claimed",
  RD043: "not_your_slot",
  // A name that breaks a display-name rule or is too long, or plus-ones
  // over the limit.
  "23514": "invalid_answer",
  // Sprint 18's code actions: no such account, and too many codes sent.
  RD001: "not_signed_in",
  RD047: "too_many_codes",
};

/** On the code actions a 23514 is the email, never a name. */
export function codeErrorFor(sqlstate: string | null): ErrorCode {
  return sqlstate === "23514" ? "invalid_email" : errorFor(sqlstate);
}

export function errorFor(sqlstate: string | null): ErrorCode {
  return (sqlstate && BY_SQLSTATE[sqlstate]) || "server_error";
}
