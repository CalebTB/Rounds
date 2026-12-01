import { assertEquals, assertStringIncludes, assertThrows } from "jsr:@std/assert@1";
import { chooseSender } from "./choose_sender.ts";
import { throwawayAccount } from "./test_support.ts";

Deno.test("with no Firebase service account, pushes are only logged", () => {
  assertEquals(chooseSender(undefined).name, "log");
  assertEquals(chooseSender("").name, "log");
  assertEquals(chooseSender("   ").name, "log");
});

Deno.test("with a Firebase service account, pushes go through FCM", async () => {
  const { account } = await throwawayAccount();
  assertEquals(chooseSender(JSON.stringify(account)).name, "fcm");
});

Deno.test("a service account that can't be read is an error, and the error holds none of it", () => {
  const notJson = "-----BEGIN PRIVATE KEY-----MIIEvQ";
  const error = assertThrows(() => chooseSender(notJson));
  assertEquals((error as Error).message.includes("MIIEvQ"), false);
  assertStringIncludes((error as Error).message, "isn't JSON");
  const missing = assertThrows(() => chooseSender(JSON.stringify({ project_id: "p", private_key: "k" })));
  assertStringIncludes((missing as Error).message, "client_email");
});
