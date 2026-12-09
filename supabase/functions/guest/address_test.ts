import { assertEquals } from "jsr:@std/assert@1";
import { clientAddress } from "./address.ts";

Deno.test("cf-connecting-ip comes first", () => {
  const headers = new Headers({
    "cf-connecting-ip": " 203.0.113.7 ",
    "x-forwarded-for": "198.51.100.1, 198.51.100.2",
    "x-real-ip": "198.51.100.3",
  });
  assertEquals(clientAddress(headers), "203.0.113.7");
});

Deno.test("else the last x-forwarded-for entry, the one the gateway added", () => {
  const headers = new Headers({ "x-forwarded-for": "10.0.0.1, 198.51.100.1,  198.51.100.2 ", "x-real-ip": "1.1.1.1" });
  assertEquals(clientAddress(headers), "198.51.100.2");
  assertEquals(clientAddress(new Headers({ "x-forwarded-for": "2001:db8::1" })), "2001:db8::1");
});

Deno.test("an empty last x-forwarded-for entry falls through to x-real-ip", () => {
  const headers = new Headers({ "x-forwarded-for": "198.51.100.1, ", "x-real-ip": "198.51.100.3" });
  assertEquals(clientAddress(headers), "198.51.100.3");
});

Deno.test("with none of them the address is empty", () => {
  assertEquals(clientAddress(new Headers()), "");
  assertEquals(clientAddress(new Headers({ "cf-connecting-ip": "  " })), "");
});
