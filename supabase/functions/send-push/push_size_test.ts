// A push's size. A chat push's message is cut by bytes as well as by
// characters, and every other word a push carries has a limit in the
// database, so the whole push stays inside what FCM takes.

import { assertEquals } from "jsr:@std/assert@1";
import { buttonsOf } from "./buttons.ts";
import { chatPushes, PUSH_MESSAGE_MAX, PUSH_MESSAGE_MAX_BYTES, shorten } from "./chat.ts";
import { fcmMessage } from "./fcm_message.ts";
import pushWords from "./push_words.json" with { type: "json" };
import type { Notification } from "./types.ts";
import { fill, wordsFor } from "./words.ts";

Deno.test("a long message is cut to fit a push in bytes too, between characters", () => {
  const bytes = (text: string) => new TextEncoder().encode(text).length;
  // A family emoji is one character of 25 bytes.
  const family = "👨‍👩‍👧‍👦";
  assertEquals(shorten(family.repeat(3), 200, 60), `${family}${family}…`);
  assertEquals(shorten(family.repeat(2), 200, 50), family.repeat(2));
  assertEquals(shorten("😀".repeat(PUSH_MESSAGE_MAX)), "😀".repeat(PUSH_MESSAGE_MAX));
  const cut = shorten(family.repeat(142));
  assertEquals(cut, `${family.repeat(40)}…`);
  assertEquals(bytes(cut) <= PUSH_MESSAGE_MAX_BYTES + bytes("…"), true);
  // One character too big to fit alone is cut inside, at a code point.
  const stacked = `e${"\u0301".repeat(999)}`;
  assertEquals(shorten(stacked, 200, 9), `e${"\u0301".repeat(4)}…`);
  assertEquals(shorten(`Hi ${stacked}`, 200, 9), "Hi…");
});

Deno.test("the longest message, whatever its characters, still makes a push well under FCM's 4,096 bytes", () => {
  // chat_message_max_length is 1,000 characters as the database counts
  // them, at most 4 bytes each; a title is at most 60 and a name 40.
  const longest = (ofCharacters: number) => "😀".repeat(ofCharacters);
  const messages = [
    longest(1000),
    "👨‍👩‍👧‍👦".repeat(142),
    Array(500).fill("👩").join("\u200D"),
    `🏴${"\u{E0067}".repeat(999)}`,
    `e${"\u0301".repeat(999)}`,
  ];
  for (const kind of ["chat_message", "crew_message"]) {
    for (const body of messages) {
      const row: Notification = {
        id: "00000000-0000-4000-8000-000000000001", user_id: "u1", kind,
        event_id: "00000000-0000-4000-8000-000000000002", group_id: "00000000-0000-4000-8000-000000000003",
        data: { title: longest(60), sending: [{ message_id: "m1", actor_name: longest(40) }] },
      };
      const [push] = chatPushes(row, new Map([["m1", body]]));
      const carried = new TextEncoder().encode(String(push.data["message"])).length;
      assertEquals(carried <= PUSH_MESSAGE_MAX_BYTES + 3, true, `${kind}: a message of ${carried} bytes`);
      const words = wordsFor(push, "America/Chicago");
      assertEquals(words === null, false);
      const message = fcmMessage({
        token: "t".repeat(255), platform: "ios", ...words!,
        data: { kind, notification_id: row.id, event_id: row.event_id!, group_id: row.group_id!, message_id: row.id },
      });
      const bytes = new TextEncoder().encode(JSON.stringify(message)).length;
      assertEquals(bytes < 2560, true, `${kind}: ${bytes} bytes`);
    }
  }
});

Deno.test("every push's words, each at its longest, make a push well under FCM's 4,096 bytes", () => {
  // The longest the database lets each be (app_config), in characters as it
  // counts them, at most 4 bytes each: event_title_max_length 60;
  // display_name_max_length, group_name_max_length and guest_name_max_length
  // 40; expense_note_max_length 60; slot_label_max_length 40; an emoji
  // reaction 24 (is_emoji, limits-1). A new word with no value here fails
  // this test until its limit is added.
  const longest = (ofCharacters: number) => "😀".repeat(ofCharacters);
  const values: Record<string, string> = {
    title: longest(60),
    name: longest(40),
    group: longest(40),
    note: longest(60),
    label: longest(40),
    label2: longest(40),
    message: shorten(longest(1000)),
    emoji: longest(24),
    amount: "$1,000,000.00",
    share: "$1,000,000.00",
    when: "Wed, Sep 30 · 12:30 PM (11:30 AM in Chicago)",
    signed: "1000",
    total: "1000",
    count: "1000",
    days: "1000",
  };
  const words: Record<string, string> = pushWords.words;
  const size = (text: string) => new TextEncoder().encode(text).length;
  // A nudge's body also comes in its voices (voice.ts, plus-2).
  const titles = /Title$/;
  const bodies = /Body(Playful|Dry)?$/;
  const longestOf = (ending: RegExp) =>
    Object.keys(words).filter((key) => ending.test(key)).map((key) => {
      const filled = fill(words[key], values);
      assertEquals(filled === null, false, `${key} has a word with no longest value here`);
      return filled!;
    }).reduce((a, b) => (size(a) >= size(b) ? a : b));
  assertEquals(Object.keys(words).every((key) => titles.test(key) || bodies.test(key)), true);
  // The longest title with the longest body is at least as long as any real pair.
  const id = "00000000-0000-4000-8000-000000000001";
  const message = fcmMessage({
    token: "t".repeat(255), platform: "ios", title: longestOf(titles), body: longestOf(bodies),
    data: {
      kind: "birthday_last_call", notification_id: id, event_id: id, group_id: id,
      expense_id: id, actor_id: id, message_id: id, plan_id: id,
    },
  });
  assertEquals(size(JSON.stringify(message)) < 2560, true, `${size(JSON.stringify(message))} bytes`);
});

Deno.test("a headcount's push with buttons, its question at the longest a message can be, stays under FCM's 4,096 bytes on both phones", () => {
  // Buttons (act-1) add the question as the data's subject, and an Android
  // phone's push carries its words in the data too, so the question goes
  // out twice.
  const longest = (ofCharacters: number) => "😀".repeat(ofCharacters);
  const id = "00000000-0000-4000-8000-000000000001";
  const questions = [longest(1000), "👨‍👩‍👧‍👦".repeat(142), `e${"\u0301".repeat(999)}`];
  for (const question of questions) {
    const row: Notification = {
      id, user_id: id, kind: "crew_message", event_id: null, group_id: id,
      data: { title: longest(60), sending: [{ message_id: id, actor_name: longest(40), card: "headcount" }] },
    };
    const [push] = chatPushes(row, new Map([[id, question]]));
    const buttons = buttonsOf(push, new Map([[id, { id, open: true }]]), "America/Chicago");
    assertEquals(buttons?.buttons, "answer_headcount");
    const words = wordsFor(push, "America/Chicago");
    assertEquals(words === null, false);
    for (const platform of ["ios", "android"]) {
      const message = fcmMessage({
        token: "t".repeat(255), platform, ...words!,
        data: { kind: row.kind, notification_id: id, group_id: id, message_id: id, ...buttons! },
      });
      const bytes = new TextEncoder().encode(JSON.stringify(message)).length;
      assertEquals(bytes < 3584, true, `${platform}: ${bytes} bytes`);
    }
  }
});
