import { assertEquals } from "jsr:@std/assert@1";
import {
  aboutMessageId,
  chatPushes,
  headcountSendingIds,
  messagePushes,
  PUSH_MESSAGE_MAX,
  sendingIds,
  shorten,
} from "./chat.ts";
import type { Notification } from "./types.ts";

function chatRow(data: Record<string, unknown>): Notification {
  return { id: "c1", user_id: "u1", kind: "chat_message", event_id: "e1", data: { title: "Friendsgiving", ...data } };
}

Deno.test("the messages to push are the claimed row's sending, in order", () => {
  const row = chatRow({
    sending: [{ message_id: "m1", actor_name: "Priya" }, { message_id: "m2", actor_name: "Jordan" }],
    pending: [{ message_id: "m3", actor_name: "Sam" }],
  });
  assertEquals(sendingIds(row), ["m1", "m2"]);
});

Deno.test("a row with no sending, or a broken one, has nothing to push", () => {
  assertEquals(sendingIds(chatRow({})), []);
  assertEquals(sendingIds(chatRow({ sending: "m1" })), []);
  assertEquals(sendingIds(chatRow({ sending: [{ message_id: 1, actor_name: "Priya" }, null] })), []);
});

Deno.test("each message becomes its own row, with its sender and its words", () => {
  const row = chatRow({
    actor_name: "Jordan",
    sending: [{ message_id: "m1", actor_name: "Priya" }, { message_id: "m2", actor_name: "Jordan" }],
  });
  const pushes = chatPushes(row, new Map([["m1", "Pie?"], ["m2", "Yes"]]));
  assertEquals(pushes.map((p) => [p.id, p.data["actor_name"], p.data["message"], p.data["title"]]), [
    ["c1", "Priya", "Pie?", "Friendsgiving"],
    ["c1", "Jordan", "Yes", "Friendsgiving"],
  ]);
});

Deno.test("a message no longer there is left out", () => {
  const row = chatRow({ sending: [{ message_id: "m1", actor_name: "Priya" }] });
  assertEquals(chatPushes(row, new Map()), []);
});

Deno.test("a long message is cut to fit a push, whole characters only", () => {
  assertEquals(shorten("Short"), "Short");
  assertEquals(shorten("a".repeat(PUSH_MESSAGE_MAX)), "a".repeat(PUSH_MESSAGE_MAX));
  assertEquals(shorten("a".repeat(PUSH_MESSAGE_MAX + 1)), `${"a".repeat(PUSH_MESSAGE_MAX)}…`);
  assertEquals(shorten("one two three", 4), "one…");
  // A family emoji is one character of several code points; it is never split.
  const family = "👨‍👩‍👧";
  assertEquals(shorten(family.repeat(3), 2), `${family}${family}…`);
});

Deno.test("the longest message of emoji still makes a push well under FCM's 4,096 bytes", () => {
  const worst = "😀".repeat(1000);
  const row = chatRow({ sending: [{ message_id: "m1", actor_name: "Priya" }] });
  const [push] = chatPushes(row, new Map([["m1", worst]]));
  const bytes = new TextEncoder().encode(String(push.data["message"])).length;
  assertEquals(bytes < 1024, true);
});

Deno.test("a reaction or a mention pushes once, with its message's words", () => {
  // chat-1
  const reaction: Notification = {
    id: "r1", user_id: "u1", kind: "chat_reaction", event_id: "e1",
    data: { title: "Friendsgiving", actor_name: "Priya", message_id: "m1", reaction: "love" },
  };
  assertEquals(aboutMessageId(reaction), "m1");
  assertEquals(messagePushes(reaction, new Map([["m1", "Pie?"]])).map((p) => p.data["message"]), ["Pie?"]);
  assertEquals(messagePushes(reaction, new Map()), []);
  assertEquals(aboutMessageId(chatRow({ message_id: "m1" })), null);
});

Deno.test("each message's row names its message, and a row's headcount cards can be listed (act-1)", () => {
  const row = chatRow({
    sending: [
      { message_id: "m1", actor_name: "Priya" },
      { message_id: "m2", actor_name: "Jordan", card: "headcount" },
      { message_id: "m3", actor_name: "Jordan", card: "poll" },
    ],
  });
  const pushes = chatPushes(row, new Map([["m1", "Pie?"], ["m2", "Tacos tonight?"], ["m3", "Which pie?"]]));
  assertEquals(pushes.map((p) => [p.data["message_id"], p.data["card"]]), [
    ["m1", undefined],
    ["m2", "headcount"],
    ["m3", "poll"],
  ]);
  assertEquals(headcountSendingIds(row), ["m2"]);
  assertEquals(headcountSendingIds(chatRow({})), []);
});
