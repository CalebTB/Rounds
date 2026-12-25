import { assertEquals } from "jsr:@std/assert@1";
import { isAlways, needsAnswer } from "./always.ts";
import type { Answer } from "./store.ts";
import type { Notification } from "./types.ts";

function row(kind: string, event_id: string | null = "e1"): Notification {
  return { id: "n1", user_id: "ana", kind, event_id, data: {} };
}

const answer = (response: string, event_id = "e1", user_id = "ana"): Answer => ({ event_id, user_id, response });

Deno.test("a mention is always on the list, in an event chat and in the crew chat", () => {
  assertEquals(isAlways(row("chat_mention"), []), true);
  assertEquals(isAlways(row("chat_mention", null), []), true);
  assertEquals(needsAnswer(row("chat_mention")), false);
});

Deno.test("a change or a cancel is on the list for Going and Maybe only", () => {
  for (const kind of ["event_changed", "event_cancelled"]) {
    assertEquals(isAlways(row(kind), [answer("going")]), true, `${kind}, going`);
    assertEquals(isAlways(row(kind), [answer("maybe")]), true, `${kind}, maybe`);
    assertEquals(isAlways(row(kind), [answer("no")]), false, `${kind}, can't`);
    assertEquals(isAlways(row(kind), []), false, `${kind}, no answer`);
    assertEquals(needsAnswer(row(kind)), true);
  }
});

Deno.test("only the person's own answer to that event counts", () => {
  assertEquals(isAlways(row("event_changed"), [answer("going", "e2")]), false, "another event");
  assertEquals(isAlways(row("event_changed"), [answer("going", "e1", "ben")]), false, "someone else");
});

Deno.test("nothing else is on the list", () => {
  const kinds = [
    "event_new", "reminder", "rsvp_nudge", "santa_nudge", "santa_drawn", "poll_new", "poll_nudge", "poll_picked",
    "birthday", "chat_message", "crew_message", "chat_reaction", "event_nudge", "expense_new", "balance_paid",
    "balance_nudge", "slot_removed", "guest_answered", "constructor", "toString",
  ];
  for (const kind of kinds) {
    assertEquals(isAlways(row(kind), [answer("going")]), false, kind);
    assertEquals(needsAnswer(row(kind)), false, kind);
  }
});

Deno.test("the birthday card's push is always on the list (bday-1); the friends' birthday pushes aren't", () => {
  const birthday = (kind: string): Notification => ({ id: "n", user_id: "ana", kind, event_id: null, group_id: "g1", data: {} });
  assertEquals(isAlways(birthday("birthday_card"), []), true);
  assertEquals(isAlways(birthday("birthday_heads_up"), []), false);
  assertEquals(isAlways(birthday("birthday_last_call"), []), false);
  assertEquals(isAlways(birthday("birthday_today"), []), false);
  assertEquals(isAlways(birthday("birthday"), []), false);
  assertEquals(needsAnswer(birthday("birthday_card")), false);
});
