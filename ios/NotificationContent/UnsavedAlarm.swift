import Foundation
import UserNotifications

/// The notification that says an answer didn't go through (board
/// `V2ActFailedLater`).
///
/// It is set at the press and taken back when the answer saves, or when
/// the failure already shows in the opened notification. So if the
/// notification is closed first, or the phone stops the extension half
/// way, it still arrives (act-1, Decided 20).
enum UnsavedAlarm {
  /// Push data the new notification doesn't carry: Apple's own part, and
  /// the answers, which this one doesn't offer.
  private static let leftOut: Set<String> = ["aps", "buttons"]

  /// Sets it for one press and gives back its id, to take it back by.
  ///
  /// It carries the push's own data, so a tap on it opens what the push
  /// was about, as a tap on the push would: the plan, or the crew chat.
  static func set(for note: AnswerNote) -> String {
    let content = UNMutableNotificationContent()
    content.title = AnswerWords.failedTitle
    content.body =
      note.isPlan
      ? AnswerWords.failedPlanBody(title: note.subject)
      : AnswerWords.failedHeadcountBody(question: note.subject)
    content.sound = .default
    content.userInfo = note.data.filter { key, _ in
      !((key as? String).map(leftOut.contains) ?? false)
    }
    let id = "answer-unsaved-\(UUID().uuidString)"
    UNUserNotificationCenter.current().add(
      UNNotificationRequest(
        identifier: id, content: content,
        trigger: UNTimeIntervalNotificationTrigger(
          timeInterval: AnswerTiming.alarmAfter, repeats: false)))
    return id
  }

  static func takeBack(_ id: String) {
    UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
  }
}
