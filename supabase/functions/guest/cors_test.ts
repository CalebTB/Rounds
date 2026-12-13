import { assertEquals } from "jsr:@std/assert@1";
import { allowedOrigins, corsHeaders } from "./cors.ts";

Deno.test("WEB_BASE gives its origin, without the path or a trailing slash", () => {
  assertEquals([...allowedOrigins("https://roundsapp.net/")], ["https://roundsapp.net"]);
  assertEquals([...allowedOrigins("https://roundsapp.net/e")], ["https://roundsapp.net"]);
});

Deno.test("several origins may be given, separated by commas; junk is left out", () => {
  assertEquals(
    [...allowedOrigins(" http://localhost:8000 , not an address,http://192.168.1.20:8000,")],
    ["http://localhost:8000", "http://192.168.1.20:8000"],
  );
});

Deno.test("no WEB_BASE allows no browser page", () => {
  assertEquals(allowedOrigins(undefined).size, 0);
  assertEquals(allowedOrigins("").size, 0);
});

Deno.test("an allowed origin gets the CORS headers, named back", () => {
  const headers = corsHeaders("https://roundsapp.net", new Set(["https://roundsapp.net"]));
  assertEquals(headers["Access-Control-Allow-Origin"], "https://roundsapp.net");
  assertEquals(headers["Access-Control-Allow-Methods"], "GET, POST, OPTIONS");
  assertEquals(headers["Access-Control-Allow-Headers"], "Content-Type, X-Guest-Token");
  assertEquals(headers["Vary"], "Origin");
});

Deno.test("another origin, or none, gets no CORS headers", () => {
  const allowed = new Set(["https://roundsapp.net"]);
  assertEquals(corsHeaders("https://evil.example", allowed), {});
  assertEquals(corsHeaders(null, allowed), {});
});

Deno.test("another function may name its own request headers", () => {
  const headers = corsHeaders("https://roundsapp.net", new Set(["https://roundsapp.net"]), "Content-Type, Authorization");
  assertEquals(headers["Access-Control-Allow-Headers"], "Content-Type, Authorization");
});
