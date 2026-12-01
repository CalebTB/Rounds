import { assertEquals, assertStringIncludes } from "jsr:@std/assert@1";
import { LogSender } from "./log_sender.ts";

Deno.test("LogSender logs the words and the token's end, never the whole token, and sends nothing", async () => {
  const lines: string[] = [];
  const token = "dQw4w9WgXcQ:APA91bHPRgkF3JUikC4ENAHEeMrd41Zxv3hVZjC9KtT8OvPVGJ-hQMRKRrZuJAEcl7B338qju59zJMjw2DELjzEvxwYv7hH5Ynpc1ODQ0aT4U4OFEeco8ohsN5PjL1iC2dNtk2BAokeMCg2ZXKqpc8FXKmhX94kIxQ";
  const result = await new LogSender((line) => lines.push(line)).send({
    token,
    platform: "android",
    title: "Holiday party",
    body: "Marcus invited you. Sat, Dec 12 · 7 PM.",
    data: { kind: "event_new", event_id: "e1", notification_id: "n1" },
  });
  assertEquals(result, "sent");
  assertEquals(lines.length, 1);
  assertEquals(lines[0].includes(token), false);
  assertEquals(lines[0].includes(token.slice(0, 12)), false);
  assertStringIncludes(lines[0], "…94kIxQ");
  assertStringIncludes(lines[0], "Marcus invited you. Sat, Dec 12 · 7 PM.");
  assertStringIncludes(lines[0], "nothing sent");
});
