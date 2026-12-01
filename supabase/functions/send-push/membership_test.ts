import { assertEquals } from "jsr:@std/assert@1";
import { stillMember } from "./membership.ts";
import type { Notification } from "./types.ts";

const groups = new Map([["e1", "g1"]]);

function row(event_id: string | null): Notification {
  return { id: "n1", user_id: "ana", kind: "event_new", event_id, data: {} };
}

Deno.test("an active member of the event's group is told", () => {
  assertEquals(stillMember(row("e1"), groups, [{ user_id: "ana", group_id: "g1" }]), true);
});

Deno.test("someone who left the event's group is not, even while in another", () => {
  assertEquals(stillMember(row("e1"), groups, []), false);
  assertEquals(stillMember(row("e1"), groups, [{ user_id: "ana", group_id: "g2" }]), false);
  assertEquals(stillMember(row("e1"), groups, [{ user_id: "ben", group_id: "g1" }]), false);
});

Deno.test("an event that is gone tells nobody", () => {
  assertEquals(stillMember(row("e9"), groups, [{ user_id: "ana", group_id: "g1" }]), false);
});

Deno.test("a row with no event needs an active membership of any group", () => {
  assertEquals(stillMember(row(null), groups, [{ user_id: "ana", group_id: "g2" }]), true);
  assertEquals(stillMember(row(null), groups, []), false);
});
