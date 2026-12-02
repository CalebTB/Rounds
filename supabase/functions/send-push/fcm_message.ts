// One push as the FCM HTTP v1 API takes it: the words as a notification for
// both platforms, the app's push data (kind, event_id, notification_id,
// and a money push's expense_id or actor_id),
// the default sound on iPhone and Android, and high priority on Android so
// it shows on a locked phone.

import type { PushMessage } from "./types.ts";

export function fcmMessage(message: PushMessage): Record<string, unknown> {
  return {
    message: {
      token: message.token,
      notification: { title: message.title, body: message.body },
      data: message.data,
      android: {
        priority: "high",
        notification: { sound: "default" },
      },
      apns: {
        headers: { "apns-priority": "10" },
        payload: { aps: { sound: "default" } },
      },
    },
  };
}
