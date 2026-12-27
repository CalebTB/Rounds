// What the phone is told when a search is refused: an HTTP status and a
// stable code in {"error": "<code>"}. allow_place_search's SQLSTATEs map
// here; anything not listed is server_error.

export type ErrorCode =
  | "bad_request"
  | "method_not_allowed"
  | "not_signed_in"
  | "not_a_member"
  | "plus_only"
  | "too_many_searches"
  | "not_configured"
  | "search_unavailable"
  | "server_error";

export const STATUS: Record<ErrorCode, number> = {
  bad_request: 400,
  method_not_allowed: 405,
  not_signed_in: 401,
  not_a_member: 403,
  plus_only: 403,
  too_many_searches: 429,
  not_configured: 503,
  search_unavailable: 502,
  server_error: 500,
};

const BY_SQLSTATE: Record<string, ErrorCode> = {
  RD001: "not_signed_in",
  // The API's own refusal of a signed-out caller, before the function runs.
  "42501": "not_signed_in",
  // Not in the group, or no such group: one answer for both.
  RD006: "not_a_member",
  // The group doesn't have Rounds+ now.
  RD105: "plus_only",
  // rate_place_searches_max_count lookups this hour already.
  RD047: "too_many_searches",
};

/** The refusal for what the database said: its SQLSTATE, or the HTTP status when it gave none. */
export function errorFor(sqlstate: string | null, status: number): ErrorCode {
  if (sqlstate && BY_SQLSTATE[sqlstate]) return BY_SQLSTATE[sqlstate];
  // A token the API won't take (expired, badly signed) has no SQLSTATE of ours.
  if (status === 401) return "not_signed_in";
  return "server_error";
}
