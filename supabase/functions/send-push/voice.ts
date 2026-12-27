// The voice a nudge is worded in (plus-2). The owner of a group with
// Rounds+ picks one, and the database writes it into each nudge's data.voice
// as the nudge is made (voice_nudge), so a nudge keeps the voice it was sent
// in. A Standard nudge has none.
//
// Only a nudge's body has voices: its key with Playful or Dry on the end.
// Titles, and every other kind of push, read the same in all of them.

import type { Notification } from "./types.ts";

const NUDGES = new Set(["rsvp_nudge", "event_nudge", "poll_nudge", "santa_nudge", "balance_nudge"]);

/**
 * The key of [row]'s body in its voice: [bodyKey]'s own voiced key when the
 * row is a nudge with a voice and [words] has it, else [bodyKey] itself, so
 * a voice this build doesn't know reads as Standard.
 */
export function voicedBody(row: Notification, bodyKey: string, words: Record<string, string>): string {
  const ending = NUDGES.has(row.kind) ? voiceEnding(row.data["voice"]) : null;
  const voiced = `${bodyKey}${ending ?? ""}`;
  return words[voiced] === undefined ? bodyKey : voiced;
}

function voiceEnding(voice: unknown): string | null {
  switch (voice) {
    case "playful":
      return "Playful";
    case "dry":
      return "Dry";
    default:
      return null;
  }
}
