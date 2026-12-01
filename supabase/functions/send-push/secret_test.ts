import { assertEquals } from "jsr:@std/assert@1";
import { secretMatches } from "./secret.ts";

Deno.test("the right secret matches", () => {
  assertEquals(secretMatches("s3cret-value", "s3cret-value"), true);
});

Deno.test("a wrong, longer, shorter or missing secret doesn't", () => {
  assertEquals(secretMatches("s3cret-valuf", "s3cret-value"), false);
  assertEquals(secretMatches("s3cret-value!", "s3cret-value"), false);
  assertEquals(secretMatches("s3cret", "s3cret-value"), false);
  assertEquals(secretMatches("", "s3cret-value"), false);
  assertEquals(secretMatches(null, "s3cret-value"), false);
});

Deno.test("with no secret set, nothing matches, not even an empty header", () => {
  assertEquals(secretMatches("", undefined), false);
  assertEquals(secretMatches("", ""), false);
  assertEquals(secretMatches("anything", undefined), false);
});
