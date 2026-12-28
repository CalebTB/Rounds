import Foundation

/// What became of a press.
enum AnswerOutcome: Equatable {
  /// Saved, as if answered in the app. `title` is the plan's name or the
  /// question, when the server sent it.
  case saved(Answer, title: String?)
  case cancelled(title: String?)
  case past(title: String?)
  /// The "who's free" is closed. `eventId` is the plan it became.
  case closed(title: String?, eventId: String?)
  case gone
  case otherAccount
  case signedOut
  /// Anything else: no signal, a refusal, an outcome this build doesn't
  /// know.
  case failed
}

/// The times a press is held to.
enum AnswerTiming {
  /// A press that hasn't heard back by now is "didn't go through".
  static let sendWithin: TimeInterval = 16
  /// When the notification that says so arrives, unless it is taken back
  /// first. Later than `sendWithin`, so an answer that saves is never
  /// followed by it.
  static let alarmAfter: TimeInterval = 20
}

/// Sends answers with the person's own sign-in, one at a time, so two
/// quick presses never renew the sign-in twice at once.
actor AnswerSender {
  private let server: Server?
  private let store: SignInStore?

  init(settings: ServerSettings?) {
    server = settings.map(Server.init)
    store = settings.map { SignInStore(account: $0.sessionAccount) }
  }

  /// Sends the answer and says what became of it. Never throws: whatever
  /// goes wrong is an outcome the notification can say.
  func send(_ answer: Answer, for note: AnswerNote) async -> AnswerOutcome {
    guard let server, let store else { return .failed }
    do {
      guard var signIn = try store.read() else { return .signedOut }
      var renewed = false
      if !signIn.isFresh {
        guard let fresh = try await renew(signIn, server, store) else { return .signedOut }
        signIn = fresh
        renewed = true
      }
      var reply = try await server.answer(answer, to: note, as: signIn)
      if reply.status == 401 && !renewed {
        // A sign-in that looked fresh and wasn't: renew once, send again.
        guard let fresh = try await renew(signIn, server, store) else { return .signedOut }
        reply = try await server.answer(answer, to: note, as: fresh)
      }
      return Self.outcome(of: reply, to: answer)
    } catch {
      return .failed
    }
  }

  /// The answer already given, to show it picked. Only with a sign-in
  /// that is still fresh: this never renews one.
  func given(for note: AnswerNote) async -> Answer? {
    guard let server, let store, let signIn = try? store.read(), signIn.isFresh,
      signIn.userId == note.sentTo
    else { return nil }
    return try? await server.given(to: note, as: signIn)
  }

  /// A new sign-in, written back to the Keychain before anything else is
  /// done with it. Nil when the person is signed out. Throws when the
  /// server couldn't be reached or the new sign-in couldn't be kept.
  private func renew(
    _ signIn: KeptSignIn, _ server: Server, _ store: SignInStore
  ) async throws -> KeptSignIn? {
    let reply = try await server.renew(signIn)
    if reply.isOk {
      guard var json = reply.object else { throw URLError(.cannotParseResponse) }
      if json["expires_at"] == nil, let lasts = (json["expires_in"] as? NSNumber)?.doubleValue {
        json["expires_at"] = Int(Date().timeIntervalSince1970 + lasts)
      }
      let data = try JSONSerialization.data(withJSONObject: json)
      guard let fresh = KeptSignIn(data: data) else { throw URLError(.cannotParseResponse) }
      try store.write(data)
      return fresh
    }
    guard (400..<404).contains(reply.status) else { throw URLError(.badServerResponse) }
    // Refused. If Rounds renewed it in the meantime, the kept one is
    // newer than the one just tried: use that. Otherwise nobody is
    // signed in any more.
    if let kept = try store.read(), kept.refreshToken != signIn.refreshToken, kept.isFresh {
      return kept
    }
    return nil
  }

  private static func outcome(of reply: Server.Reply, to answer: Answer) -> AnswerOutcome {
    guard reply.status == 200, let object = reply.object,
      let name = object["outcome"] as? String
    else { return .failed }
    let title = object["title"] as? String
    switch name {
    case "saved":
      let saved = (object["answer"] as? String).flatMap(Answer.init(rawValue:)) ?? answer
      return .saved(saved, title: title)
    case "cancelled": return .cancelled(title: title)
    case "past": return .past(title: title)
    case "closed": return .closed(title: title, eventId: object["event_id"] as? String)
    case "gone": return .gone
    case "other_account": return .otherAccount
    default: return .failed
    }
  }
}
