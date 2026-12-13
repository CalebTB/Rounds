import { assertEquals } from "jsr:@std/assert@1";
import type { Device, Notification } from "./types.ts";
import { atLeast, needsNewApp, phonesFor } from "./versions.ts";

function push(kind: string, event_id: string | null, data: Record<string, unknown> = {}): Notification {
  return { id: "n1", user_id: "ana", kind, event_id, group_id: "g1", data };
}

const OLD: Device = { token: "old", user_id: "ana", platform: "ios", time_zone: "UTC" };
const NULL_VERSION: Device = { ...OLD, token: "null", app_version: null };
const V159: Device = { ...OLD, token: "1.5.9", app_version: "1.5.9" };
const V160: Device = { ...OLD, token: "1.6.0", app_version: "1.6.0" };
const V1100: Device = { ...OLD, token: "1.10.0", app_version: "1.10.0" };
const ALL = [OLD, NULL_VERSION, V159, V160, V1100];

Deno.test("versions compare part by part, as numbers", () => {
  assertEquals(atLeast("1.6.0", "1.6.0"), true);
  assertEquals(atLeast("1.10.0", "1.6.0"), true, "10 is more than 6");
  assertEquals(atLeast("2.0.0", "1.6.0"), true);
  assertEquals(atLeast("1.5.9", "1.6.0"), false);
  assertEquals(atLeast("1.6.1", "1.6.0"), true);
  assertEquals(atLeast(null, "1.6.0"), false, "a phone that never told its version is old");
  assertEquals(atLeast("1.6", "1.6.0"), false, "not major.minor.patch reads as old");
  assertEquals(atLeast("1.6.0", null), true, "no minimum set: any version that was told passes");
  assertEquals(atLeast(null, null), false);
});

Deno.test("crew, headcount and poll pushes need a newer app; the rest don't", () => {
  assertEquals(needsNewApp(push("crew_message", null)), true);
  assertEquals(needsNewApp(push("crew_message", null, { card: "headcount" })), true);
  assertEquals(needsNewApp(push("chat_reaction", null)), true, "a reaction on a crew message");
  assertEquals(needsNewApp(push("chat_mention", null)), true, "a mention in a crew message");
  assertEquals(needsNewApp(push("chat_message", "e1", { card: "poll" })), true, "a poll in an event chat");
  assertEquals(needsNewApp(push("chat_message", "e1")), false);
  assertEquals(needsNewApp(push("chat_reaction", "e1")), false);
  assertEquals(needsNewApp(push("chat_mention", "e1")), false);
  assertEquals(needsNewApp(push("event_new", "e1")), false);
  assertEquals(needsNewApp(push("balance_nudge", null)), false);
});

Deno.test("Done when (chat-2, 7): a phone on 1.5 gets no crew, headcount or poll push, and every other push as before", () => {
  const tokens = (p: Notification) => phonesFor(p, ALL, "1.6.0").map((d) => d.token);
  assertEquals(tokens(push("crew_message", null)), ["1.6.0", "1.10.0"]);
  assertEquals(tokens(push("chat_message", "e1", { card: "poll" })), ["1.6.0", "1.10.0"]);
  assertEquals(tokens(push("chat_message", "e1")), ["old", "null", "1.5.9", "1.6.0", "1.10.0"]);
  assertEquals(tokens(push("event_new", "e1")), ["old", "null", "1.5.9", "1.6.0", "1.10.0"]);
});
