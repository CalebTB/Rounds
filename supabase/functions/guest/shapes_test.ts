import { assertEquals } from "jsr:@std/assert@1";
import { codeFrom, emailCodeFrom, isEmail, isSlotId, isToken, plusOnesFrom } from "./shapes.ts";
import { SLOT, TOKEN } from "./test_support.ts";

Deno.test("a code is read in any case, with spaces and hyphens ignored", () => {
  assertEquals(codeFrom("k7pq-2mxd"), "K7PQ2MXD");
  assertEquals(codeFrom(" K7PQ 2MXD "), "K7PQ2MXD");
});

Deno.test("a code that can't be one is null", () => {
  for (const bad of ["K7PQ2MX", "K7PQ2MXDD", "K7PQ2MX0", "K7PQ2MXI", "K7PQ2MX1", "", null, 12345678]) {
    assertEquals(codeFrom(bad), null, String(bad));
  }
});

Deno.test("a token is 64 lowercase hex characters", () => {
  assertEquals(isToken(TOKEN), true);
  assertEquals(isToken(TOKEN.toUpperCase()), false);
  assertEquals(isToken(TOKEN.slice(1)), false);
  assertEquals(isToken(`${TOKEN.slice(1)}g`), false);
  assertEquals(isToken(null), false);
});

Deno.test("a slot id is a uuid", () => {
  assertEquals(isSlotId(SLOT), true);
  assertEquals(isSlotId("6f1c1a52"), false);
  assertEquals(isSlotId(7), false);
});

Deno.test("plus-ones is a whole number from 0, and nothing is 0", () => {
  assertEquals(plusOnesFrom(undefined), 0);
  assertEquals(plusOnesFrom(null), 0);
  assertEquals(plusOnesFrom(3), 3);
  assertEquals(plusOnesFrom(-1), null);
  assertEquals(plusOnesFrom(1.5), null);
  assertEquals(plusOnesFrom("2"), null);
  assertEquals(plusOnesFrom(100), null);
});

Deno.test("an email has one @ and a dot after it, and no spaces inside", () => {
  for (const ok of ["a@b.co", " Alex@Example.TEST ", "x.y+z@mail.example.test"]) assertEquals(isEmail(ok), true);
  for (const bad of ["", "a@b", "a b@c.d", "a@@b.c", "@b.c", null, 42, "a@b.c".padStart(400, "x")]) {
    assertEquals(isEmail(bad), false);
  }
});

Deno.test("an email code is 6 digits once spaces are dropped", () => {
  assertEquals(emailCodeFrom("042917"), "042917");
  assertEquals(emailCodeFrom(" 042 917 "), "042917");
  for (const bad of ["", "12345", "1234567", "12345a", null, 42917]) assertEquals(emailCodeFrom(bad), null);
});
