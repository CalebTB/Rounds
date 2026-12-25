import { assertEquals } from "jsr:@std/assert@1";
import { eventFrom, hostFrom } from "./shapes.ts";

const BASE = { title: "Picnic", starts_at: "2030-06-06T17:00:00.000Z", time_zone: "America/Chicago" };

Deno.test("an event needs a title, a start time with its offset and a zone; the rest is optional", () => {
  assertEquals(eventFrom(BASE), {
    id: null,
    title: "Picnic",
    starts_at: "2030-06-06T17:00:00.000Z",
    time_zone: "America/Chicago",
    place_name: null,
    address: null,
    note: null,
    bring_list_on: false,
  });
  assertEquals(eventFrom({ ...BASE, starts_at: "2030-06-06T12:00-05:00" })?.starts_at, "2030-06-06T12:00-05:00");
});

Deno.test("an all-day event, or a time without its offset, isn't a start time", () => {
  for (const starts_at of ["2030-06-06", "2030-06-06T12:00", "tomorrow", "2030-13-45T12:00:00Z", 1780000000]) {
    assertEquals(eventFrom({ ...BASE, starts_at }), null, String(starts_at));
  }
});

Deno.test("text of the wrong shape, or far too long, is refused", () => {
  assertEquals(eventFrom({ ...BASE, title: "" }), null);
  assertEquals(eventFrom({ ...BASE, note: "x".repeat(5000) }), null);
  assertEquals(eventFrom({ ...BASE, place_name: 7 }), null);
  assertEquals(eventFrom({ ...BASE, time_zone: "" }), null);
  assertEquals(eventFrom(null), null);
});

Deno.test("the host's part: nothing, or a name and a birthday that could be one", () => {
  assertEquals(hostFrom(undefined), { name: null, birth_month: null, birth_day: null });
  assertEquals(hostFrom({ name: "Maya", birth_month: 2, birth_day: 29 }), { name: "Maya", birth_month: 2, birth_day: 29 });
  assertEquals(hostFrom({ name: "Maya", birth_month: 0, birth_day: 1 }), null);
  assertEquals(hostFrom({ name: "Maya", birth_month: 1, birth_day: 32 }), null);
  assertEquals(hostFrom({ name: "Maya", birth_month: 1.5, birth_day: 1 }), null);
  assertEquals(hostFrom([]), null);
});
