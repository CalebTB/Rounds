import { assertEquals } from "jsr:@std/assert@1";
import { oneLine, requestFrom, type SearchRequest, spotFrom } from "./shapes.ts";
import { GROUP, searchBody } from "./test_support.ts";

Deno.test("a whole request is read, trimmed and lower-cased", () => {
  assertEquals(
    requestFrom(searchBody({
      group_id: GROUP.toUpperCase(),
      words: "  river   side ",
      box: "address",
      country: "US",
      near: " 12 Canal Street,  Springfield, IL 62701 ",
    })),
    {
      groupId: GROUP,
      words: "river side",
      box: "address",
      country: "us",
      near: "12 Canal Street, Springfield, IL 62701",
      spot: null,
    },
  );
});

Deno.test("near and spot may be left out, or null", () => {
  const plain: SearchRequest = { groupId: GROUP, words: "river", box: "name", country: "us", near: null, spot: null };
  assertEquals(requestFrom(searchBody()), plain);
  assertEquals(requestFrom(searchBody({ near: null, spot: null })), plain);
  assertEquals(requestFrom(searchBody({ near: "   " })), plain);
});

Deno.test("a spot is rounded to a town, and with one the address isn't kept", () => {
  const asked = requestFrom(searchBody({ near: "12 Canal Street", spot: { lat: 39.7817213, lon: -89.6501481 } }));
  assertEquals(asked?.spot, { lat: 39.78, lon: -89.65 });
  assertEquals(asked?.near, null);
});

Deno.test("empty words are a request: the handler answers them with nothing", () => {
  assertEquals(requestFrom(searchBody({ words: "" }))?.words, "");
  assertEquals(requestFrom(searchBody({ words: "   " }))?.words, "");
});

Deno.test("a missing or misshapen part makes the whole request a bad one", () => {
  const bad: unknown[] = [
    null,
    "river",
    [searchBody()],
    searchBody({ group_id: undefined }),
    searchBody({ group_id: "the-usuals" }),
    searchBody({ group_id: `${GROUP}0` }),
    searchBody({ words: undefined }),
    searchBody({ words: 7 }),
    searchBody({ words: "a".repeat(1025) }),
    searchBody({ box: undefined }),
    searchBody({ box: "note" }),
    searchBody({ country: undefined }),
    searchBody({ country: "usa" }),
    searchBody({ country: "u1" }),
    searchBody({ country: "" }),
    searchBody({ near: 12 }),
    searchBody({ near: "a".repeat(1025) }),
    searchBody({ spot: "39.78,-89.65" }),
    searchBody({ spot: { lat: 39.78 } }),
    searchBody({ spot: { lat: "39.78", lon: "-89.65" } }),
    searchBody({ spot: { lat: 91, lon: 0 } }),
    searchBody({ spot: { lat: 0, lon: -181 } }),
    searchBody({ spot: { lat: Number.NaN, lon: 0 } }),
  ];
  for (const body of bad) assertEquals(requestFrom(body), null, JSON.stringify(body));
});

Deno.test("spotFrom takes only a place on the map", () => {
  assertEquals(spotFrom({ lat: -33.8688, lon: 151.2093 }), { lat: -33.87, lon: 151.21 });
  assertEquals(spotFrom({ lat: 90, lon: -180 }), { lat: 90, lon: -180 });
  assertEquals(spotFrom({ lat: Infinity, lon: 0 }), null);
  assertEquals(spotFrom(undefined), null);
});

Deno.test("oneLine makes one clean line", () => {
  assertEquals(oneLine("  12 Canal\tStreet\r\nSpringfield\u0000 "), "12 Canal Street Springfield");
  assertEquals(oneLine("\u2028"), "");
});
