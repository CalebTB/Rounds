import { assertEquals } from "jsr:@std/assert@1";
import type { Notification } from "./types.ts";
import { wordsFor } from "./words.ts";

// The words of an event_nudge (nudges-1), as V2NudgePush draws them.

const PHONE = "America/Chicago";

function nudge(asks: string[], extra: Record<string, unknown> = {}): Notification {
  return {
    id: "n1",
    user_id: "u1",
    kind: "event_nudge",
    event_id: "e1",
    data: { title: "Friendsgiving", actor_name: "Caleb", asks, automatic: false, ...extra },
  };
}

function auto(asks: string[], extra: Record<string, unknown> = {}): Notification {
  const row = nudge(asks, { automatic: true, ...extra });
  delete row.data["actor_name"];
  return row;
}

Deno.test("by hand: the event's title, and the host asking (V2NudgePush)", () => {
  assertEquals(wordsFor(nudge(["answer"]), PHONE), {
    title: "Friendsgiving",
    body: "Caleb is checking who’s in. Are you going?",
  });
  assertEquals(wordsFor(nudge(["pay"], { note: "Groceries" }), PHONE)?.body,
    "Caleb sent a reminder about Groceries. Open Rounds to see your share.");
  assertEquals(wordsFor(nudge(["pay"]), PHONE)?.body,
    "Caleb sent a reminder about your share. Open Rounds to see it.");
  assertEquals(wordsFor(nudge(["bring"], { labels: ["Cranberry sauce", "Rolls"], open_count: 2 }), PHONE)?.body,
    "Cranberry sauce and Rolls still need someone. Can you bring one?");
  assertEquals(wordsFor(nudge(["pay", "bring"], { labels: ["Rolls"], open_count: 1 }), PHONE)?.body,
    "Caleb is checking in about your share and the bring list.");
  assertEquals(wordsFor(nudge(["answer", "pay"]), PHONE)?.body,
    "Caleb is checking who’s in and about your share. Are you going?");
});

Deno.test("the bring list names one, two, or the first two and more", () => {
  assertEquals(wordsFor(nudge(["bring"], { labels: ["Pie"], open_count: 1 }), PHONE)?.body,
    "Pie still needs someone. Can you bring it?");
  assertEquals(wordsFor(nudge(["bring"], { labels: ["Pie", "Rolls"], open_count: 5 }), PHONE)?.body,
    "Pie, Rolls and more still need someone. Can you bring one?");
  assertEquals(wordsFor(nudge(["bring"], { labels: ["Pie"], open_count: 2 }), PHONE), null,
    "a row missing a label it needs isn't written");
});

Deno.test("automatic: names nobody, and counts down to the day (V2NudgePush)", () => {
  assertEquals(wordsFor(auto(["answer"], { days_to_go: 3 }), PHONE), {
    title: "Friendsgiving is in 3 days",
    body: "You haven’t answered yet. Are you going?",
  });
  assertEquals(wordsFor(auto(["answer"], { days_to_go: 1 }), PHONE)?.title, "Friendsgiving is tomorrow");
  assertEquals(wordsFor(auto(["answer"], { days_to_go: 0 }), PHONE)?.title, "Friendsgiving is today");
  assertEquals(wordsFor(auto(["pay"]), PHONE), {
    title: "Friendsgiving",
    body: "Your share is still open. Open Rounds to see it.",
  });
  assertEquals(wordsFor(auto(["answer", "pay"], { days_to_go: 2 }), PHONE)?.body,
    "You haven’t answered yet, and your share is still open. Are you going?");
  assertEquals(wordsFor(auto(["pay", "bring"], { labels: ["Pie"], open_count: 1 }), PHONE)?.body,
    "Your share and the bring list are waiting on you. Open Rounds to see them.");
});

Deno.test("Done when 6: no nudge's words carry an amount, whatever the row holds", () => {
  const rows = [
    nudge(["pay"], { note: "Groceries", amount_cents: 3000 }),
    nudge(["pay"], { amount_cents: 3000 }),
    nudge(["answer", "pay"], { amount_cents: 3000 }),
    nudge(["pay", "bring"], { labels: ["Pie"], open_count: 1, amount_cents: 3000 }),
    auto(["pay"], { amount_cents: 3000 }),
    auto(["answer", "pay"], { amount_cents: 3000, days_to_go: 4 }),
    auto(["pay", "bring"], { labels: ["Pie"], open_count: 1, amount_cents: 3000 }),
  ];
  for (const row of rows) {
    const words = wordsFor(row, PHONE);
    assertEquals(words === null, false);
    assertEquals(/\$|30/.test(`${words?.title} ${words?.body}`), false, JSON.stringify(row.data));
  }
});

Deno.test("asks this build doesn't know, or none, have no words", () => {
  assertEquals(wordsFor(nudge([]), PHONE), null);
  assertEquals(wordsFor(nudge(["answer", "dance"]), PHONE), null);
  assertEquals(wordsFor(nudge(["answer"], { actor_name: undefined }), PHONE), null);
});
