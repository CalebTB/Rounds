import CryptoKit
import Foundation
import Security

// act-0b, the across test (throwaway, never merged).
//
// Compiled into both programs: Rounds itself and the notification content
// extension that draws the opened notification. Everything the two share
// goes through the Keychain, because the extension cannot read the app's
// files:
//
// - the Supabase session, in the item `flutter_secure_storage` writes
//   (generic password, service `flutter_secure_storage_service`, account
//   `sb-<project>-auth-token`), which lives in the app's own Keychain
//   group and is opened to the extension by its entitlement;
// - where the server is, and a log, in two items of the test's own.
enum Act0bCore {
  static let category = "ACT0B_PLAN"
  static let sessionService = "flutter_secure_storage_service"
  static let ownService = "rounds.act0b"

  struct Config: Codable {
    let url: String
    let key: String
    let sessionKey: String
  }

  struct Session {
    let json: [String: Any]
    var accessToken: String { json["access_token"] as? String ?? "" }
    var refreshToken: String { json["refresh_token"] as? String ?? "" }
    var expiresAt: Double { (json["expires_at"] as? NSNumber)?.doubleValue ?? 0 }
    var userId: String { (json["user"] as? [String: Any])?["id"] as? String ?? "" }
    /// Tells one sign-in from the next in the log without writing a
    /// secret down: the start of a hash of the refresh token.
    var mark: String { Act0bCore.mark(refreshToken) }
    var secondsLeft: Int { Int(expiresAt - Date().timeIntervalSince1970) }
  }

  enum Problem: Error, CustomStringConvertible {
    case notArmed, signedOut, noPlan
    case keychain(String, OSStatus)
    case http(Int, String)

    var description: String {
      switch self {
      case .notArmed: return "Rounds hasn't been opened since this build went on"
      case .signedOut: return "nobody is signed in"
      case .noPlan: return "no coming plan to answer"
      case .keychain(let what, let status): return "the Keychain said \(status) on \(what)"
      case .http(let code, let body): return "the server said \(code): \(body.prefix(160))"
      }
    }
  }

  static func mark(_ secret: String) -> String {
    SHA256.hash(data: Data(secret.utf8)).prefix(4).map { String(format: "%02x", $0) }.joined()
  }

  // MARK: The Keychain

  private static func query(_ service: String, _ account: String) -> [CFString: Any] {
    [kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: account]
  }

  /// The item's data and the Keychain group it sits in. Nil when there is
  /// no such item.
  static func read(_ service: String, _ account: String) throws -> (data: Data, group: String)? {
    var q = query(service, account)
    q[kSecReturnData] = true
    q[kSecReturnAttributes] = true
    q[kSecMatchLimit] = kSecMatchLimitOne
    var item: CFTypeRef?
    let status = SecItemCopyMatching(q as CFDictionary, &item)
    if status == errSecItemNotFound { return nil }
    guard status == errSecSuccess, let found = item as? [CFString: Any],
      let data = found[kSecValueData] as? Data
    else { throw Problem.keychain("read \(account)", status) }
    return (data, found[kSecAttrAccessGroup] as? String ?? "?")
  }

  /// Changes the item where it is. Never deletes and adds, so the item
  /// keeps its group and its `first_unlock`.
  static func update(_ service: String, _ account: String, _ data: Data) throws {
    let status = SecItemUpdate(
      query(service, account) as CFDictionary, [kSecValueData: data] as CFDictionary)
    guard status == errSecSuccess else { throw Problem.keychain("update \(account)", status) }
  }

  /// For the test's own items only: change it, or make it, readable after
  /// the first unlock.
  static func put(_ account: String, _ data: Data) throws {
    let status = SecItemUpdate(
      query(ownService, account) as CFDictionary, [kSecValueData: data] as CFDictionary)
    if status == errSecSuccess { return }
    guard status == errSecItemNotFound else { throw Problem.keychain("update \(account)", status) }
    var add = query(ownService, account)
    add[kSecValueData] = data
    add[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlock
    let added = SecItemAdd(add as CFDictionary, nil)
    guard added == errSecSuccess else { throw Problem.keychain("add \(account)", added) }
  }

  // MARK: Where the server is

  static func writeConfig(_ config: Config) throws {
    try put("config", try JSONEncoder().encode(config))
  }

  static func readConfig() throws -> Config {
    guard let found = try read(ownService, "config"),
      let config = try? JSONDecoder().decode(Config.self, from: found.data)
    else { throw Problem.notArmed }
    return config
  }

  // MARK: The session

  static func readSession(_ config: Config) throws -> (session: Session, group: String) {
    guard let found = try read(sessionService, config.sessionKey),
      let json = try JSONSerialization.jsonObject(with: found.data) as? [String: Any]
    else { throw Problem.signedOut }
    return (Session(json: json), found.group)
  }

  struct Fresh {
    let session: Session
    let refreshed: Bool
    /// The mark read back from the Keychain after the write, to prove the
    /// new sign-in is what the app will find.
    let keptMark: String
    let group: String
  }

  /// The kept session. Refreshed, and written back to the same item
  /// before anything else, when it has under a minute left or `force` is
  /// set.
  static func freshSession(_ config: Config, force: Bool) async throws -> Fresh {
    let kept = try readSession(config)
    if !force && kept.session.expiresAt > Date().timeIntervalSince1970 + 60 {
      return Fresh(
        session: kept.session, refreshed: false, keptMark: kept.session.mark, group: kept.group)
    }
    var request = URLRequest(
      url: URL(string: "\(config.url)/auth/v1/token?grant_type=refresh_token")!)
    request.httpMethod = "POST"
    request.httpBody = try JSONSerialization.data(
      withJSONObject: ["refresh_token": kept.session.refreshToken])
    let data = try await send(request, config, bearer: nil)
    guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
      json["refresh_token"] is String
    else { throw Problem.signedOut }
    try update(sessionService, config.sessionKey, data)
    let after = try readSession(config)
    return Fresh(
      session: Session(json: json), refreshed: true, keptMark: after.session.mark,
      group: after.group)
  }

  // MARK: The server

  struct Plan {
    let eventId: String
    let title: String
    let mine: String?
  }

  static func nextPlan(_ config: Config, _ session: Session) async throws -> Plan {
    var parts = URLComponents(string: "\(config.url)/rest/v1/events")!
    parts.queryItems = [
      URLQueryItem(name: "select", value: "id,title,rsvps(user_id,response)"),
      URLQueryItem(name: "status", value: "eq.scheduled"),
      URLQueryItem(name: "ends_at", value: "gt.\(ISO8601DateFormatter().string(from: Date()))"),
      URLQueryItem(name: "order", value: "ends_at.asc"),
      URLQueryItem(name: "limit", value: "1"),
    ]
    let data = try await send(URLRequest(url: parts.url!), config, bearer: session.accessToken)
    guard let rows = try JSONSerialization.jsonObject(with: data) as? [[String: Any]],
      let plan = rows.first, let id = plan["id"] as? String
    else { throw Problem.noPlan }
    let mine = (plan["rsvps"] as? [[String: Any]] ?? [])
      .first { $0["user_id"] as? String == session.userId }?["response"] as? String
    return Plan(eventId: id, title: plan["title"] as? String ?? "the plan", mine: mine)
  }

  static func myAnswer(
    _ config: Config, _ session: Session, eventId: String
  ) async throws -> String? {
    var parts = URLComponents(string: "\(config.url)/rest/v1/rsvps")!
    parts.queryItems = [
      URLQueryItem(name: "select", value: "response"),
      URLQueryItem(name: "event_id", value: "eq.\(eventId)"),
      URLQueryItem(name: "user_id", value: "eq.\(session.userId)"),
    ]
    let data = try await send(URLRequest(url: parts.url!), config, bearer: session.accessToken)
    let rows = try JSONSerialization.jsonObject(with: data) as? [[String: Any]]
    return rows?.first?["response"] as? String
  }

  /// The same write the app makes: one row in `rsvps`, the person's own.
  /// (`answer_from_push` is not on staging until Part A merges.)
  static func saveAnswer(
    _ config: Config, _ session: Session, eventId: String, answer: String
  ) async throws -> [String: Any] {
    var request = URLRequest(
      url: URL(string: "\(config.url)/rest/v1/rsvps?on_conflict=event_id,user_id")!)
    request.httpMethod = "POST"
    request.setValue(
      "resolution=merge-duplicates,return=representation", forHTTPHeaderField: "Prefer")
    request.httpBody = try JSONSerialization.data(
      withJSONObject: ["event_id": eventId, "user_id": session.userId, "response": answer])
    let data = try await send(request, config, bearer: session.accessToken)
    let rows = try JSONSerialization.jsonObject(with: data) as? [[String: Any]]
    return rows?.first ?? [:]
  }

  static func send(_ request: URLRequest, _ config: Config, bearer: String?) async throws -> Data {
    var request = request
    request.timeoutInterval = 20
    request.setValue(config.key, forHTTPHeaderField: "apikey")
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    if let bearer { request.setValue("Bearer \(bearer)", forHTTPHeaderField: "Authorization") }
    let (data, response) = try await URLSession.shared.data(for: request)
    let code = (response as? HTTPURLResponse)?.statusCode ?? 0
    guard (200..<300).contains(code) else {
      throw Problem.http(code, String(data: data, encoding: .utf8) ?? "")
    }
    return data
  }

  // MARK: The log, one Keychain item both programs add lines to

  private static let logQueue = DispatchQueue(label: "act0b.log")

  static func log(_ record: [String: Any]) {
    var record = record
    record["at"] = ISO8601DateFormatter().string(from: Date())
    record["by"] = Bundle.main.bundleIdentifier ?? "?"
    record["pid"] = ProcessInfo.processInfo.processIdentifier
    logQueue.sync {
      guard
        let line = try? JSONSerialization.data(withJSONObject: record, options: [.sortedKeys]),
        let text = String(data: line, encoding: .utf8)
      else { return }
      NSLog("act0b %@", text)
      let kept = (try? read(ownService, "log"))?.flatMap { String(data: $0.data, encoding: .utf8) }
      var lines = (kept ?? "").split(separator: "\n").map(String.init)
      lines.append(text)
      try? put("log", Data(lines.suffix(300).joined(separator: "\n").utf8))
    }
  }

  static func readLog() -> String {
    logQueue.sync {
      (try? read(ownService, "log"))?.flatMap { String(data: $0.data, encoding: .utf8) } ?? ""
    }
  }
}
