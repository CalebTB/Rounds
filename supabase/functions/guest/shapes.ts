// The shapes the function checks before the database is asked, so junk
// costs no query. The database checks everything again.

import type { Answer } from "./guest_store.ts";

/** A link code: 8 characters from the group invite code's alphabet. */
const CODE_SHAPE = /^[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{8}$/;
/** A guest token as guest_answer makes it: 64 lowercase hex characters. */
const TOKEN_SHAPE = /^[0-9a-f]{64}$/;
const UUID_SHAPE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
/** Cloudflare's tokens are at most 2048 characters. */
const TURNSTILE_MAX = 2048;
/** Far over guest_name_max_length: the database has the real limit. */
const NAME_MAX = 200;
/** Far over plus_ones_max: the database has the real limit. */
const PLUS_ONES_MAX = 99;
const ANSWERS: readonly string[] = ["going", "maybe", "no"];

/**
 * The code as the database reads it (any case, spaces and hyphens
 * ignored), or null when it can't be one.
 */
export function codeFrom(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const code = value.toUpperCase().replace(/[\s-]+/g, "");
  return CODE_SHAPE.test(code) ? code : null;
}

export function isToken(value: unknown): value is string {
  return typeof value === "string" && TOKEN_SHAPE.test(value);
}

export function isSlotId(value: unknown): value is string {
  return typeof value === "string" && UUID_SHAPE.test(value);
}

export function isAnswer(value: unknown): value is Answer {
  return typeof value === "string" && ANSWERS.includes(value);
}

export function isName(value: unknown): value is string {
  return typeof value === "string" && value.trim() !== "" && value.length <= NAME_MAX;
}

/** Plus-ones: a whole number from 0, or nothing (0). */
export function plusOnesFrom(value: unknown): number | null {
  if (value === undefined || value === null) return 0;
  return typeof value === "number" && Number.isInteger(value) && value >= 0 && value <= PLUS_ONES_MAX ? value : null;
}

export function isTurnstileToken(value: unknown): value is string {
  return typeof value === "string" && value !== "" && value.length <= TURNSTILE_MAX;
}

/** Far over 254 characters is never an email; the database has the real rule. */
const EMAIL_MAX = 320;
const EMAIL_SHAPE = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;
/** A code as email_code_send makes it: 6 digits. */
const EMAIL_CODE_SHAPE = /^[0-9]{6}$/;

export function isEmail(value: unknown): value is string {
  return typeof value === "string" && value.length <= EMAIL_MAX && EMAIL_SHAPE.test(value.trim());
}

/** The code as typed: spaces are dropped, then it must be 6 digits. */
export function emailCodeFrom(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const code = value.replace(/\s+/g, "");
  return EMAIL_CODE_SHAPE.test(code) ? code : null;
}
