import { assertEquals } from "jsr:@std/assert@1";
import { accountCodeEmail, guestCodeEmail } from "./email_words.ts";

Deno.test("the guest's email names the event, with the code, and nothing else about it", () => {
  const email = guestCodeEmail("alex@example.test", "042917", "Maya’s housewarming");
  assertEquals(email.to, "alex@example.test");
  assertEquals(email.subject, "042917 is your Rounds code");
  assertEquals(email.text.includes("“Maya’s housewarming”"), true);
  assertEquals(email.text.includes("042917"), true);
  assertEquals(email.html.includes("042917"), true);
});

Deno.test("the event's name is escaped in the HTML", () => {
  const email = guestCodeEmail("a@b.test", "000001", "<b>Tom & Jo's</b>");
  assertEquals(email.html.includes("&lt;b&gt;Tom &amp; Jo&#39;s&lt;/b&gt;"), true);
  assertEquals(email.html.includes("<b>Tom"), false);
});

Deno.test("the app's email is about bringing web answers in", () => {
  const email = accountCodeEmail("riley@example.test", "123456");
  assertEquals(email.subject, "123456 is your Rounds code");
  assertEquals(email.text.includes("answered on the web"), true);
});
