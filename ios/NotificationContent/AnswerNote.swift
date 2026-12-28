import Foundation
import UserNotifications

/// One answer a button gives, by the name the server knows it by
/// (`answer_from_push`, act-1 Part A).
enum Answer: String {
  case going, maybe, no
  case imIn = "in"
  case out

  /// The button's word.
  var label: String {
    switch self {
    case .going: return AnswerWords.going
    case .maybe: return AnswerWords.maybe
    case .no, .out: return AnswerWords.cant
    case .imIn: return AnswerWords.imIn
    }
  }
}

/// What a notification with answers is about, read from its push's data
/// (the keys of `docs/sprints/act-1-part-a.md`).
struct AnswerNote {
  /// What is being answered: a plan, or a crew chat's "who's free".
  enum Ask {
    case plan(eventId: String)
    case headcount(headcountId: String)
  }

  /// The two categories a push with answers is sent under, and the names
  /// the app registers and the extension draws.
  static let planCategory = "answer_plan"
  static let headcountCategory = "answer_headcount"

  let ask: Ask
  /// Who the push was sent to.
  let sentTo: String
  /// The plan's name, or the question.
  let subject: String
  /// The plan's start as the push wrote it. Nil when the push doesn't
  /// know the time, and always for a "who's free".
  let when: String?
  /// The words the notification came with.
  let title: String
  let body: String
  /// When the notification came.
  let cameAt: Date
  /// The notification's own id on this phone.
  let requestId: String
  /// The push's data, for the notification that says an answer didn't go
  /// through.
  let data: [AnyHashable: Any]

  var answers: [Answer] {
    switch ask {
    case .plan: return [.going, .maybe, .no]
    case .headcount: return [.imIn, .out]
    }
  }

  var isPlan: Bool {
    if case .plan = ask { return true }
    return false
  }

  /// Nil when the push names nothing to answer.
  init?(_ notification: UNNotification) {
    let content = notification.request.content
    let data = content.userInfo
    func text(_ key: String) -> String? {
      guard let value = data[key] as? String, !value.isEmpty else { return nil }
      return value
    }
    let buttons = text("buttons") ?? content.categoryIdentifier
    if buttons == AnswerNote.planCategory, let id = text("event_id") {
      ask = .plan(eventId: id)
    } else if buttons == AnswerNote.headcountCategory, let id = text("headcount_id") {
      ask = .headcount(headcountId: id)
    } else {
      return nil
    }
    guard let sentTo = text("user_id") else { return nil }
    self.sentTo = sentTo
    subject = text("subject") ?? content.title
    when = text("when")
    title = content.title
    body = content.body
    cameAt = notification.date
    requestId = notification.request.identifier
    self.data = data
  }
}
