import { assertEquals } from "jsr:@std/assert@1";
import { fcmMessage } from "./fcm_message.ts";
import { errorCode, FcmSender, tokenGone } from "./fcm_sender.ts";
import { jsonResponse, scriptedFetch } from "./test_support.ts";
import type { PushMessage } from "./types.ts";

const MESSAGE: PushMessage = {
  token: "fcm-token-abcdef123456",
  platform: "ios",
  title: "Holiday party",
  body: "It’s tomorrow. Sat, Nov 28 · 9 PM.",
  data: { kind: "reminder", event_id: "e1", notification_id: "n1" },
};

const tokens = { token: () => Promise.resolve("access-token") };

function fcmError(status: number, code: string, detail?: string, message?: string) {
  return () =>
    jsonResponse(status, {
      error: {
        code: status,
        status: code,
        message,
        details: detail ? [{ "@type": "type.googleapis.com/google.firebase.fcm.v1.FcmError", errorCode: detail }] : [],
      },
    });
}

Deno.test("the FCM message carries the words, the app's data keys and the default sound", () => {
  assertEquals(fcmMessage(MESSAGE), {
    message: {
      token: MESSAGE.token,
      notification: { title: "Holiday party", body: "It’s tomorrow. Sat, Nov 28 · 9 PM." },
      data: { kind: "reminder", event_id: "e1", notification_id: "n1" },
      android: { priority: "high", notification: { sound: "default" } },
      apns: { headers: { "apns-priority": "10" }, payload: { aps: { sound: "default" } } },
    },
  });
});

Deno.test("a push is posted to the project's messages:send with the access token", async () => {
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, { name: "projects/p/messages/1" })]);
  const lines: string[] = [];
  const result = await new FcmSender("rounds-test", tokens, fetcher, (l) => lines.push(l)).send(MESSAGE);
  assertEquals(result, "sent");
  assertEquals(calls[0].url, "https://fcm.googleapis.com/v1/projects/rounds-test/messages:send");
  assertEquals((calls[0].init?.headers as Record<string, string>)["Authorization"], "Bearer access-token");
  assertEquals(lines, []);
});

const NOT_A_TOKEN = "The registration token is not a valid FCM registration token";

Deno.test("UNREGISTERED, and an INVALID_ARGUMENT about the token, mean the token is gone", async () => {
  for (
    const respond of [
      fcmError(404, "NOT_FOUND", "UNREGISTERED"),
      fcmError(400, "INVALID_ARGUMENT", "INVALID_ARGUMENT", NOT_A_TOKEN),
      fcmError(400, "INVALID_ARGUMENT", undefined, NOT_A_TOKEN),
    ]
  ) {
    const { fetcher } = scriptedFetch([respond]);
    assertEquals(await new FcmSender("p", tokens, fetcher, () => {}).send(MESSAGE), "gone");
  }
});

Deno.test("an INVALID_ARGUMENT about the push, not the token, fails and keeps the token", async () => {
  for (
    const respond of [
      fcmError(400, "INVALID_ARGUMENT", "INVALID_ARGUMENT", "Android message is too big"),
      fcmError(400, "INVALID_ARGUMENT", undefined, "Invalid value at 'message.data[0].value' (TYPE_STRING), 12"),
      fcmError(400, "INVALID_ARGUMENT"),
    ]
  ) {
    const { fetcher } = scriptedFetch([respond]);
    const lines: string[] = [];
    assertEquals(await new FcmSender("p", tokens, fetcher, (l) => lines.push(l)).send(MESSAGE), "failed");
    assertEquals(lines.length, 1);
  }
  assertEquals(tokenGone(null), false);
  assertEquals(tokenGone({ error: { status: "INVALID_ARGUMENT", message: 12 } }), false);
});

Deno.test("anything else fails and keeps the token; the log holds only its end", async () => {
  for (const respond of [fcmError(429, "RESOURCE_EXHAUSTED", "QUOTA_EXCEEDED"), fcmError(503, "UNAVAILABLE"), fcmError(401, "UNAUTHENTICATED", "THIRD_PARTY_AUTH_ERROR")]) {
    const { fetcher } = scriptedFetch([respond]);
    const lines: string[] = [];
    assertEquals(await new FcmSender("p", tokens, fetcher, (l) => lines.push(l)).send(MESSAGE), "failed");
    assertEquals(lines.length, 1);
    assertEquals(lines[0].includes(MESSAGE.token), false);
    assertEquals(lines[0].includes("access-token"), false);
  }
});

Deno.test("the error code is the FcmError detail's, else the status", () => {
  assertEquals(errorCode({ error: { status: "NOT_FOUND", details: [{ errorCode: "UNREGISTERED" }] } }), "UNREGISTERED");
  assertEquals(errorCode({ error: { status: "INVALID_ARGUMENT", details: [] } }), "INVALID_ARGUMENT");
  assertEquals(errorCode(null), null);
  assertEquals(errorCode({}), null);
});

// act-1: a push with buttons ---------------------------------------------------------------

const WITH_BUTTONS: PushMessage = {
  token: "fcm-token-abcdef123456",
  platform: "ios",
  title: "Holiday party",
  body: "Marcus invited you. Sat, Nov 28 · 9 PM.",
  data: {
    kind: "event_new", event_id: "e1", notification_id: "n1", group_id: "g1",
    buttons: "answer_plan", user_id: "u1", subject: "Holiday party", when: "Sat, Nov 28 · 9 PM",
  },
};

Deno.test("an iPhone's push with buttons names them in aps.category, and is otherwise the same notification", () => {
  assertEquals(fcmMessage(WITH_BUTTONS), {
    message: {
      token: WITH_BUTTONS.token,
      notification: { title: "Holiday party", body: "Marcus invited you. Sat, Nov 28 · 9 PM." },
      data: WITH_BUTTONS.data,
      android: { priority: "high", notification: { sound: "default" } },
      apns: { headers: { "apns-priority": "10" }, payload: { aps: { sound: "default", category: "answer_plan" } } },
    },
  });
});

Deno.test("an Android phone's push with buttons is data alone, with its words in the data, at high priority", () => {
  assertEquals(fcmMessage({ ...WITH_BUTTONS, platform: "android" }), {
    message: {
      token: WITH_BUTTONS.token,
      data: {
        ...WITH_BUTTONS.data,
        title: "Holiday party",
        body: "Marcus invited you. Sat, Nov 28 · 9 PM.",
      },
      android: { priority: "high" },
    },
  });
});

Deno.test("without buttons, both phones get the notification Firebase draws, with no category", () => {
  for (const platform of ["ios", "android"]) {
    const message = fcmMessage({ ...MESSAGE, platform }) as { message: Record<string, unknown> };
    assertEquals(message.message["notification"], { title: MESSAGE.title, body: MESSAGE.body });
    assertEquals(message.message["apns"], { headers: { "apns-priority": "10" }, payload: { aps: { sound: "default" } } });
    assertEquals(message.message["data"], MESSAGE.data);
  }
});

Deno.test("every value of a data-only push is a string, as FCM requires, and none is a notification's own key", () => {
  const { message } = fcmMessage({ ...WITH_BUTTONS, platform: "android" }) as {
    message: { data: Record<string, unknown>; notification?: unknown };
  };
  assertEquals(message.notification, undefined);
  assertEquals(Object.values(message.data).every((value) => typeof value === "string"), true);
  const reserved = Object.keys(message.data).filter((key) =>
    key === "from" || key === "notification" || key === "message_type" || key.startsWith("google") || key.startsWith("gcm")
  );
  assertEquals(reserved, []);
});

Deno.test("the longest plan name and headcount question still make a push with buttons well under FCM's 4,096 bytes", () => {
  // event_title_max_length is 60 characters as the database counts them, and
  // a headcount's question follows it: at most 4 bytes each.
  const longest = "😀".repeat(60);
  for (const platform of ["ios", "android"]) {
    const message = fcmMessage({
      ...WITH_BUTTONS,
      platform,
      title: longest,
      body: `Marcus asked who’s free: ${longest}`,
      data: {
        kind: "crew_message", notification_id: "00000000-0000-4000-8000-000000000001",
        group_id: "00000000-0000-4000-8000-000000000002", buttons: "answer_headcount",
        user_id: "00000000-0000-4000-8000-000000000004", subject: longest,
        headcount_id: "00000000-0000-4000-8000-000000000003",
      },
    });
    const bytes = new TextEncoder().encode(JSON.stringify(message)).length;
    assertEquals(bytes < 4096, true, `${platform}: ${bytes} bytes`);
  }
});
