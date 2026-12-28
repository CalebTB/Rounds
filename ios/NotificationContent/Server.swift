import Foundation

/// The three calls the extension makes, each with the headers the app's
/// own calls carry (`docs/sprints/act-1-part-a.md`, "What a press sends").
struct Server {
  let settings: ServerSettings

  /// A call's answer: its status and what came back.
  struct Reply {
    let status: Int
    let data: Data

    var isOk: Bool { (200..<300).contains(status) }
    var object: [String: Any]? {
      (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    }
  }

  /// How long one call may take. Three in a row (a call, a renewal and
  /// the call again) still end before `AnswerTiming.sendWithin`.
  private static let callTimeout: TimeInterval = 5

  /// Sends one answer through `answer_from_push`.
  func answer(_ answer: Answer, to note: AnswerNote, as signIn: KeptSignIn) async throws -> Reply {
    var body: [String: Any] = ["answer": answer.rawValue, "sent_to": note.sentTo]
    switch note.ask {
    case .plan(let eventId): body["event_id"] = eventId
    case .headcount(let headcountId): body["headcount_id"] = headcountId
    }
    return try await post("/rest/v1/rpc/answer_from_push", body, bearer: signIn.accessToken)
  }

  /// Asks for a new sign-in with the kept one's refresh token.
  func renew(_ signIn: KeptSignIn) async throws -> Reply {
    try await post(
      "/auth/v1/token?grant_type=refresh_token", ["refresh_token": signIn.refreshToken],
      bearer: nil)
  }

  /// The answer the person has already given, or nil with none. A plain
  /// read of their own row, as the app reads it.
  func given(to note: AnswerNote, as signIn: KeptSignIn) async throws -> Answer? {
    let table: String
    let column: String
    let match: URLQueryItem
    switch note.ask {
    case .plan(let eventId):
      table = "rsvps"
      column = "response"
      match = URLQueryItem(name: "event_id", value: "eq.\(eventId)")
    case .headcount(let headcountId):
      table = "headcount_answers"
      column = "answer"
      match = URLQueryItem(name: "headcount_id", value: "eq.\(headcountId)")
    }
    guard var parts = URLComponents(string: "\(settings.url)/rest/v1/\(table)") else {
      throw URLError(.badURL)
    }
    parts.queryItems = [
      URLQueryItem(name: "select", value: column), match,
      URLQueryItem(name: "user_id", value: "eq.\(signIn.userId)"),
    ]
    guard let url = parts.url else { throw URLError(.badURL) }
    let reply = try await send(URLRequest(url: url), bearer: signIn.accessToken)
    guard reply.isOk,
      let rows = (try? JSONSerialization.jsonObject(with: reply.data)) as? [[String: Any]],
      let name = rows.first?[column] as? String
    else { return nil }
    return Answer(rawValue: name)
  }

  private func post(_ path: String, _ body: [String: Any], bearer: String?) async throws -> Reply {
    guard let url = URL(string: settings.url + path) else { throw URLError(.badURL) }
    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.httpBody = try JSONSerialization.data(withJSONObject: body)
    return try await send(request, bearer: bearer)
  }

  private func send(_ request: URLRequest, bearer: String?) async throws -> Reply {
    var request = request
    request.timeoutInterval = Server.callTimeout
    request.setValue(settings.key, forHTTPHeaderField: "apikey")
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    if let bearer { request.setValue("Bearer \(bearer)", forHTTPHeaderField: "Authorization") }
    let (data, response) = try await URLSession.shared.data(for: request)
    return Reply(status: (response as? HTTPURLResponse)?.statusCode ?? 0, data: data)
  }
}
