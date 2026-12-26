// One push as the FCM HTTP v1 API takes it: the words as a notification for
// both platforms, the app's push data (kind, event_id, notification_id,
// and a money push's expense_id or actor_id),
// the default sound on iPhone and Android, and high priority on Android so
// it shows on a locked phone.
//
// A push with buttons (act-1, buttons.ts: its data names them) differs by
// phone:
//   iPhone   the same notification, with the buttons' name as aps.category:
//            the phone draws the buttons of the category the app registered
//   Android  data alone, with the words in the data as title and body and
//            no notification: Firebase then draws nothing and hands the
//            push to the app, closed or not, which draws the notification
//            and its buttons itself. High priority, so it is handed over on
//            a phone that is asleep

import type { PushMessage } from "./types.ts";

export function fcmMessage(message: PushMessage): Record<string, unknown> {
  const buttons = message.data.buttons;
  if (buttons !== undefined && message.platform === "android") {
    return {
      message: {
        token: message.token,
        data: { ...message.data, title: message.title, body: message.body },
        android: { priority: "high" },
      },
    };
  }
  const aps = buttons !== undefined && message.platform === "ios"
    ? { sound: "default", category: buttons }
    : { sound: "default" };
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
        payload: { aps },
      },
    },
  };
}
