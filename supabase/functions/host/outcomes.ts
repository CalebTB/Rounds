// What the website is told when making an event is refused: an HTTP status
// and a stable code in {"error": "<code>"}. web_create_event's SQLSTATEs map
// here; anything not listed is server_error.

export type ErrorCode =
  | "bad_request"
  | "origin_not_allowed"
  | "method_not_allowed"
  | "not_configured"
  | "not_signed_in"
  | "turnstile_failed"
  | "turnstile_unavailable"
  | "too_many_tries"
  | "too_many_events"
  | "profile_needed"
  | "event_id_taken"
  | "invalid_event"
  | "server_error";

export const STATUS: Record<ErrorCode, number> = {
  bad_request: 400,
  origin_not_allowed: 403,
  method_not_allowed: 405,
  not_configured: 503,
  not_signed_in: 401,
  turnstile_failed: 403,
  turnstile_unavailable: 502,
  too_many_tries: 429,
  too_many_events: 429,
  profile_needed: 422,
  event_id_taken: 409,
  invalid_event: 422,
  server_error: 500,
};

const BY_SQLSTATE: Record<string, ErrorCode> = {
  // The address is over the guest pages' miss limit.
  RD052: "too_many_tries",
  RD001: "not_signed_in",
  // No profile yet, and no name and birthday to make one with.
  RD002: "profile_needed",
  // web_events_account or web_events_address: too many one-offs today.
  RD047: "too_many_events",
  RD008: "event_id_taken",
  // A field breaks its rule: the title, a place, the note, the zone, no
  // start time, or a new profile's name or birthday.
  "23514": "invalid_event",
};

export function errorFor(sqlstate: string | null): ErrorCode {
  return (sqlstate && BY_SQLSTATE[sqlstate]) || "server_error";
}
