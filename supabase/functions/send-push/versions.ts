// Which phones can open a push (chat-2). A crew chat push, and a headcount
// or poll push, opens a screen version 1.5 doesn't have, so it goes only to
// a phone whose app version is at or above app_config's
// crew_pushes_min_app_version. A phone tells its version when it registers
// (register_device); a 1.5 phone never does, so its version is null and it
// gets none of them. Every other push goes to every phone.

import type { Device, Notification } from "./types.ts";

/** The app_config key of the first version that opens crew, headcount and poll pushes. */
export const CREW_PUSHES_MIN_VERSION_KEY = "crew_pushes_min_app_version";

/**
 * Whether [push] needs a newer app: a crew message or card (crew_message),
 * a reaction or mention on a crew message (no event), or a poll in an
 * event chat (a chat_message push whose card is poll).
 */
export function needsNewApp(push: Notification): boolean {
  if (push.kind === "crew_message") return true;
  if ((push.kind === "chat_reaction" || push.kind === "chat_mention") && push.event_id === null) return true;
  return push.kind === "chat_message" && push.data["card"] !== undefined;
}

/**
 * The phones of [phones] that can open [push]: all of them, unless it
 * needs a newer app, when only those at or above [minVersion]. With no
 * minimum set, any phone that told its version passes.
 */
export function phonesFor(push: Notification, phones: Device[], minVersion: string | null): Device[] {
  if (!needsNewApp(push)) return phones;
  return phones.filter((phone) => atLeast(phone.app_version ?? null, minVersion));
}

/**
 * Whether [version] (major.minor.patch) is at or above [min]. A missing or
 * unreadable version is below everything; a missing or unreadable minimum
 * lets any readable version through.
 */
export function atLeast(version: string | null, min: string | null): boolean {
  const have = parts(version);
  if (have === null) return false;
  const want = parts(min);
  if (want === null) return true;
  for (let i = 0; i < 3; i++) {
    if (have[i] !== want[i]) return have[i] > want[i];
  }
  return true;
}

function parts(version: string | null): number[] | null {
  if (typeof version !== "string" || !/^\d{1,4}\.\d{1,4}\.\d{1,4}$/.test(version)) return null;
  return version.split(".").map(Number);
}
