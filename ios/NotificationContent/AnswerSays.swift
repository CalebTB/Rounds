import Foundation

/// What the opened notification says and offers at one moment: its two
/// lines of words and what sits under them. Every word is the boards',
/// from `AnswerWords` (`docs/sprints/act-1-part-g.md`, "The words").
struct AnswerSays: Equatable {
  /// What sits under the words.
  enum Row: Equatable {
    /// The answers in a row, with the picked one filled.
    case answers(picked: Answer?)
    /// One button that opens Rounds.
    case open(label: String, Opens)
    /// Nothing: the row closes up.
    case none
  }

  /// Where a button that opens Rounds goes.
  enum Opens: Equatable {
    /// Where a tap on the notification itself goes.
    case app
    /// The plan a "who's free" became.
    case event(id: String)
  }

  let title: String
  let body: String
  let row: Row

  /// Whether the notification has been answered for good, and so leaves
  /// the list once it is closed.
  let isSettled: Bool

  /// As the notification came, with the answer already given picked.
  static func asked(_ note: AnswerNote, given: Answer? = nil) -> AnswerSays {
    AnswerSays(title: note.title, body: note.body, row: .answers(picked: given), isSettled: false)
  }

  /// While an answer is on its way.
  static func saving(_ answer: Answer, _ note: AnswerNote) -> AnswerSays {
    AnswerSays(
      title: note.subject, body: AnswerWords.saving, row: .answers(picked: answer),
      isSettled: false)
  }

  /// Once the press has heard back, or given up.
  static func after(_ outcome: AnswerOutcome, _ note: AnswerNote) -> AnswerSays {
    switch outcome {
    case .saved(let answer, let title):
      return saved(answer, title ?? note.subject, note)
    case .cancelled(let title):
      return ended(AnswerWords.cancelledTitle(title: title ?? note.subject), AnswerWords.notSaved)
    case .past(let title):
      return ended(AnswerWords.pastTitle(title: title ?? note.subject), AnswerWords.notSaved)
    case .closed(let title, let eventId):
      let question = title ?? note.subject
      guard let eventId else {
        return ended(AnswerWords.closedTitle, AnswerWords.closedBody(question: question))
      }
      return AnswerSays(
        title: AnswerWords.nowEventTitle(question: question), body: AnswerWords.nowEventBody,
        row: .open(label: AnswerWords.seeEvent, .event(id: eventId)), isSettled: true)
    case .gone:
      return ended(AnswerWords.goneTitle, AnswerWords.goneBody)
    case .otherAccount:
      return ended(AnswerWords.otherAccountTitle, AnswerWords.notSaved)
    case .signedOut:
      return AnswerSays(
        title: AnswerWords.signedOutTitle,
        body: note.isPlan
          ? AnswerWords.signedOutPlanBody(title: note.subject)
          : AnswerWords.signedOutHeadcountBody(question: note.subject),
        row: .open(label: AnswerWords.openApp, .app), isSettled: false)
    case .failed:
      return AnswerSays(
        title: AnswerWords.failedTitle, body: AnswerWords.failedBody,
        row: .answers(picked: nil), isSettled: false)
    }
  }

  private static func saved(_ answer: Answer, _ name: String, _ note: AnswerNote) -> AnswerSays {
    let title: String
    let body: String
    switch answer {
    case .going: title = AnswerWords.goingTitle(title: name)
    case .maybe: title = AnswerWords.maybeTitle(title: name)
    case .no: title = AnswerWords.cantTitle(title: name)
    case .imIn: title = AnswerWords.inTitle
    case .out: title = AnswerWords.outTitle
    }
    if note.isPlan {
      // An event nudge's push carries no time, so there is none to say.
      body = note.when.map { AnswerWords.savedPlanBody(time: $0) } ?? AnswerWords.change
    } else {
      body = AnswerWords.savedHeadcountBody(question: name)
    }
    return AnswerSays(title: title, body: body, row: .answers(picked: answer), isSettled: true)
  }

  private static func ended(_ title: String, _ body: String) -> AnswerSays {
    AnswerSays(title: title, body: body, row: .none, isSettled: true)
  }
}
