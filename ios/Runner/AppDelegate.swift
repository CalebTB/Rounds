import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    AppSwitcherCard.shared.start()
    Act0.shared.start()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "AppSwitcherCard") {
      let channel = FlutterMethodChannel(
        name: "rounds/app_switcher_card",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { call, result in
        guard call.method == "lift" else {
          result(FlutterMethodNotImplemented)
          return
        }
        AppSwitcherCard.shared.lift()
        result(nil)
      }
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "Act0") {
      FlutterMethodChannel(name: "rounds/act0", binaryMessenger: registrar.messenger())
        .setMethodCallHandler { call, result in Act0.shared.handle(call, result: result) }
    }
  }
}

/// Motion 26's plum logo card in the app switcher (Dec 5). Flutter stops
/// drawing once the app is in the background, so as the scene leaves the
/// screen this puts up the phone's own view: the plum with the joined
/// logo, which is what iOS snapshots for the switcher. Control Center, a
/// permission prompt or the share sheet don't send the scene to the
/// background, so they never bring it up. The app lifts it once its own
/// plum is on screen (`lib/core/launch/load_in_cover.dart`); if it never
/// does, it comes down a moment after the app is active again.
final class AppSwitcherCard {
  static let shared = AppSwitcherCard()

  private var card: UIView?
  private var observers: [NSObjectProtocol] = []

  func start() {
    let center = NotificationCenter.default
    // No queue: the card must be up before this returns, ahead of the
    // snapshot.
    observers.append(
      center.addObserver(
        forName: UIScene.didEnterBackgroundNotification, object: nil, queue: nil
      ) { [weak self] note in
        guard let scene = note.object as? UIWindowScene,
          let window = scene.windows.first(where: { $0.isKeyWindow }) ?? scene.windows.first
        else { return }
        self?.show(in: window)
      })
    observers.append(
      center.addObserver(
        forName: UIScene.didActivateNotification, object: nil, queue: nil
      ) { [weak self] _ in
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self?.lift() }
      })
  }

  func show(in window: UIWindow) {
    lift()
    let view = AppSwitcherCardView(frame: window.bounds)
    view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    window.addSubview(view)
    card = view
  }

  func lift() {
    card?.removeFromSuperview()
    card = nil
  }
}

/// The plum with the joined logo in the middle, as the launch cover draws
/// it. The colours mirror the light theme's `plum`, `on-plum` and `coral`
/// tokens (design/tokens.json), as the launch screen does; the geometry is
/// the Logos README's: in a 120 box, circles of radius 34 at (46, 60) and
/// (74, 60), the lens between them in the ground's colour.
private final class AppSwitcherCardView: UIView {
  private static let plum = UIColor(red: 0x2A / 255, green: 0x17 / 255, blue: 0x45 / 255, alpha: 1)
  private static let coral = UIColor(red: 0xFF / 255, green: 0x6B / 255, blue: 0x4A / 255, alpha: 1)
  private static let onPlum = UIColor.white

  /// The logo's box: two `avatar-lg`s, as on the launch cover.
  private static let markSize: CGFloat = 128

  private let left = CAShapeLayer()
  private let right = CAShapeLayer()
  private let lens = CAShapeLayer()
  private let lensMask = CAShapeLayer()

  override init(frame: CGRect) {
    super.init(frame: frame)
    backgroundColor = Self.plum
    isUserInteractionEnabled = false
    left.fillColor = Self.onPlum.cgColor
    right.fillColor = Self.coral.cgColor
    lens.fillColor = Self.plum.cgColor
    lens.mask = lensMask
    layer.addSublayer(left)
    layer.addSublayer(right)
    layer.addSublayer(lens)
  }

  required init?(coder: NSCoder) {
    fatalError("not used")
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    let scale = Self.markSize / 120
    let origin = CGPoint(x: bounds.midX - Self.markSize / 2, y: bounds.midY - Self.markSize / 2)
    func circle(_ x: CGFloat) -> CGPath {
      let radius = 34 * scale
      let centre = CGPoint(x: origin.x + x * scale, y: origin.y + 60 * scale)
      return UIBezierPath(
        arcCenter: centre, radius: radius, startAngle: 0, endAngle: 2 * .pi, clockwise: true
      ).cgPath
    }
    left.path = circle(46)
    right.path = circle(74)
    // The lens: the right circle, seen only where the left one is.
    lens.path = circle(74)
    lensMask.path = circle(46)
  }
}

// MARK: - act-0, the phone test (throwaway, never merged)

import Security
import UserNotifications

/// act-0: proves a button on a notification can save an answer while Rounds
/// stays closed. One test notification with one button; the button writes
/// the signed-in person's answer to one plan (a row in `rsvps`) on the
/// server the build points at, all in Swift, with no Flutter engine needed.
///
/// What it reads: the Supabase session `flutter_secure_storage` keeps in the
/// Keychain (`first_unlock`), refreshed and written back when it has run
/// out. The server's address and publishable key come from Dart once, on
/// `arm`, and sit in a file with no file protection, so they can be read
/// while the phone is locked.
final class Act0: NSObject, UNUserNotificationCenterDelegate {
  static let shared = Act0()

  private static let answerAction = "ACT0_ANSWER"
  private static let categories = ["going": "ACT0_GOING", "maybe": "ACT0_MAYBE"]
  private static let labels = ["going": "Going", "maybe": "Maybe"]
  private static let keychainService = "flutter_secure_storage_service"

  private let processStart = Date()
  private var everActive = false
  private var dartArmed = false

  // MARK: Start

  /// Called first thing in `didFinishLaunching`, so the delegate is in
  /// place when the phone starts the app in the background for a button.
  func start() {
    let center = UNUserNotificationCenter.current()
    center.delegate = self
    center.setNotificationCategories(
      Set(
        Self.categories.map { answer, category in
          UNNotificationCategory(
            identifier: category,
            actions: [
              // No `.foreground`: the app is not brought to the front.
              // No `.authenticationRequired`: it works on the lock screen.
              UNNotificationAction(
                identifier: Self.answerAction, title: Self.labels[answer] ?? answer, options: [])
            ],
            intentIdentifiers: [],
            options: []
          )
        }))
    NotificationCenter.default.addObserver(
      forName: UIScene.didActivateNotification, object: nil, queue: .main
    ) { [weak self] _ in self?.everActive = true }
    log(["what": "process-start"])
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "arm":
      guard let args = call.arguments as? [String: String],
        let url = args["url"], let key = args["key"], let sessionKey = args["sessionKey"]
      else {
        result(FlutterError(code: "act0", message: "bad arguments", details: nil))
        return
      }
      dartArmed = true
      let state = UIApplication.shared.applicationState
      writeConfig(Config(url: url, key: key, sessionKey: sessionKey))
      log(["what": "dart-arm", "appState": Self.name(state)])
      // Started in the background for a button: Dart ran, but this is not
      // someone opening the app, so nothing new is scheduled.
      if state != .background { arm() }
      result(nil)
    case "log":
      result((try? String(contentsOf: logURL, encoding: .utf8)) ?? "")
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// On opening the app: ask to notify if never asked, find the next plan
  /// and schedule the test notifications.
  private func arm() {
    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) {
      _, _ in
      Task {
        // Let the app's own start refresh the session first.
        try? await Task.sleep(nanoseconds: 3_000_000_000)
        do {
          let config = try self.readConfig()
          let session = try await self.freshSession(config)
          let target = try await self.nextPlan(config, session)
          self.schedule(target, firstAfter: 45, secondAfter: 300)
          self.log(["what": "armed", "event": target.eventId, "offers": target.answer])
        } catch {
          self.log(["what": "arm-failed", "error": "\(error)"])
        }
      }
    }
  }

  // MARK: The button

  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    let info = response.notification.request.content.userInfo
    guard response.actionIdentifier == Self.answerAction,
      let eventId = info["event_id"] as? String,
      let answer = info["answer"] as? String
    else {
      completionHandler()
      return
    }
    let title = info["event_title"] as? String ?? "the plan"
    let app = UIApplication.shared
    var record: [String: Any] = [
      "what": "button",
      "event": eventId,
      "answer": answer,
      "remote": info["aps"] != nil,
      "appState": Self.name(app.applicationState),
      "everActive": everActive,
      "dartArmed": dartArmed,
      "processAgeSec": (Date().timeIntervalSince(processStart) * 10).rounded() / 10,
      "scenes": app.connectedScenes.map { Self.name($0.activationState) },
      "unlocked": app.isProtectedDataAvailable,
      "delegate": String(describing: type(of: center.delegate as AnyObject)),
    ]
    var background = UIBackgroundTaskIdentifier.invalid
    background = app.beginBackgroundTask(withName: "act0") {
      app.endBackgroundTask(background)
    }
    let started = Date()
    Task {
      do {
        let config = try self.readConfig()
        let before = try self.readSession(config)
        let session = try await self.freshSession(config)
        record["refreshed"] = session.accessToken != before.accessToken
        let row = try await self.saveAnswer(config, session, eventId: eventId, answer: answer)
        record["ok"] = true
        record["updatedAt"] = row["updated_at"] as? String ?? ""
        record["ms"] = Int(Date().timeIntervalSince(started) * 1000)
        self.notify(
          id: "act0-result-\(UUID().uuidString)",
          title: "Saved: \(Self.labels[answer] ?? answer) to \(title)",
          body: "Sent by the button. Rounds was \(record["appState"] ?? "?"), "
            + "phone \(app.isProtectedDataAvailable ? "unlocked" : "locked").",
          after: 1)
        let next = Target(
          eventId: eventId, title: title, answer: answer == "going" ? "maybe" : "going")
        self.schedule(next, firstAfter: 90, secondAfter: 360)
      } catch {
        record["ok"] = false
        record["error"] = "\(error)"
        record["ms"] = Int(Date().timeIntervalSince(started) * 1000)
        self.notify(
          id: "act0-result-\(UUID().uuidString)",
          title: "That didn't go through",
          body: "\(error)", after: 1)
      }
      self.log(record)
      await MainActor.run {
        completionHandler()
        app.endBackgroundTask(background)
      }
    }
  }

  // MARK: The test notifications

  private struct Target {
    let eventId: String
    let title: String
    let answer: String
  }

  private func schedule(_ target: Target, firstAfter: TimeInterval, secondAfter: TimeInterval) {
    for (id, after) in [("act0-next", firstAfter), ("act0-later", secondAfter)] {
      let content = UNMutableNotificationContent()
      content.title = "Test: \(target.title)"
      content.body = "Hold this down and press \(Self.labels[target.answer] ?? target.answer). "
        + "Don't open Rounds."
      content.sound = .default
      content.categoryIdentifier = Self.categories[target.answer] ?? ""
      content.userInfo = [
        "event_id": target.eventId, "event_title": target.title, "answer": target.answer,
      ]
      // A calendar date, not an interval, so it survives a restart.
      let when = Calendar.current.dateComponents(
        [.year, .month, .day, .hour, .minute, .second], from: Date().addingTimeInterval(after))
      UNUserNotificationCenter.current().add(
        UNNotificationRequest(
          identifier: id, content: content,
          trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
    }
  }

  private func notify(id: String, title: String, body: String, after: TimeInterval) {
    let content = UNMutableNotificationContent()
    content.title = title
    content.body = body
    UNUserNotificationCenter.current().add(
      UNNotificationRequest(
        identifier: id, content: content,
        trigger: UNTimeIntervalNotificationTrigger(timeInterval: after, repeats: false)))
  }

  // MARK: The server

  private struct Config: Codable {
    let url: String
    let key: String
    let sessionKey: String
  }

  private struct Session {
    let json: [String: Any]
    var accessToken: String { json["access_token"] as? String ?? "" }
    var refreshToken: String { json["refresh_token"] as? String ?? "" }
    var expiresAt: Double { (json["expires_at"] as? NSNumber)?.doubleValue ?? 0 }
    var userId: String { (json["user"] as? [String: Any])?["id"] as? String ?? "" }
  }

  private enum Problem: Error, CustomStringConvertible {
    case notArmed, signedOut, keychain(OSStatus), noPlan
    case http(Int, String)

    var description: String {
      switch self {
      case .notArmed: return "Rounds hasn't been opened since this build went on"
      case .signedOut: return "nobody is signed in"
      case .keychain(let status): return "the Keychain said \(status)"
      case .noPlan: return "no coming plan to answer"
      case .http(let code, let body): return "the server said \(code): \(body.prefix(160))"
      }
    }
  }

  /// The kept session, refreshed and written back if it has under a
  /// minute left.
  private func freshSession(_ config: Config) async throws -> Session {
    let kept = try readSession(config)
    if kept.expiresAt > Date().timeIntervalSince1970 + 60 { return kept }
    var request = URLRequest(
      url: URL(string: "\(config.url)/auth/v1/token?grant_type=refresh_token")!)
    request.httpMethod = "POST"
    request.httpBody = try JSONSerialization.data(
      withJSONObject: ["refresh_token": kept.refreshToken])
    let data = try await send(request, config, bearer: nil)
    guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
      throw Problem.signedOut
    }
    try writeSession(config, data)
    return Session(json: json)
  }

  private func nextPlan(_ config: Config, _ session: Session) async throws -> Target {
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
    return Target(
      eventId: id, title: plan["title"] as? String ?? "the plan",
      answer: mine == "going" ? "maybe" : "going")
  }

  /// The same write the app makes: one row in `rsvps`, the person's own.
  private func saveAnswer(
    _ config: Config, _ session: Session, eventId: String, answer: String
  ) async throws -> [String: Any] {
    var request = URLRequest(
      url: URL(string: "\(config.url)/rest/v1/rsvps?on_conflict=event_id,user_id")!)
    request.httpMethod = "POST"
    request.setValue("resolution=merge-duplicates,return=representation", forHTTPHeaderField: "Prefer")
    request.httpBody = try JSONSerialization.data(
      withJSONObject: ["event_id": eventId, "user_id": session.userId, "response": answer])
    let data = try await send(request, config, bearer: session.accessToken)
    let rows = try JSONSerialization.jsonObject(with: data) as? [[String: Any]]
    return rows?.first ?? [:]
  }

  private func send(_ request: URLRequest, _ config: Config, bearer: String?) async throws -> Data {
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

  // MARK: The Keychain, as flutter_secure_storage keeps it

  private func sessionQuery(_ config: Config) -> [CFString: Any] {
    [
      kSecClass: kSecClassGenericPassword,
      kSecAttrService: Self.keychainService,
      kSecAttrAccount: config.sessionKey,
    ]
  }

  private func readSession(_ config: Config) throws -> Session {
    var query = sessionQuery(config)
    query[kSecReturnData] = true
    query[kSecMatchLimit] = kSecMatchLimitOne
    var item: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &item)
    if status == errSecItemNotFound { throw Problem.signedOut }
    guard status == errSecSuccess, let data = item as? Data else { throw Problem.keychain(status) }
    guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
      throw Problem.signedOut
    }
    return Session(json: json)
  }

  private func writeSession(_ config: Config, _ data: Data) throws {
    let status = SecItemUpdate(
      sessionQuery(config) as CFDictionary, [kSecValueData: data] as CFDictionary)
    guard status == errSecSuccess else { throw Problem.keychain(status) }
  }

  // MARK: Its own two files, readable while the phone is locked

  private var folder: URL {
    let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    let folder = base.appendingPathComponent("act0", isDirectory: true)
    try? FileManager.default.createDirectory(
      at: folder, withIntermediateDirectories: true,
      attributes: [.protectionKey: FileProtectionType.none])
    return folder
  }

  private var logURL: URL { folder.appendingPathComponent("log.jsonl") }

  private func writeConfig(_ config: Config) {
    guard let data = try? JSONEncoder().encode(config) else { return }
    try? data.write(
      to: folder.appendingPathComponent("config.json"), options: [.atomic, .noFileProtection])
  }

  private func readConfig() throws -> Config {
    guard let data = try? Data(contentsOf: folder.appendingPathComponent("config.json")),
      let config = try? JSONDecoder().decode(Config.self, from: data)
    else { throw Problem.notArmed }
    return config
  }

  private let logQueue = DispatchQueue(label: "act0.log")

  private func log(_ record: [String: Any]) {
    var record = record
    record["at"] = ISO8601DateFormatter().string(from: Date())
    let url = logURL
    logQueue.async {
      guard let line = try? JSONSerialization.data(withJSONObject: record, options: [.sortedKeys])
      else { return }
      NSLog("act0 %@", String(data: line, encoding: .utf8) ?? "")
      if !FileManager.default.fileExists(atPath: url.path) {
        FileManager.default.createFile(
          atPath: url.path, contents: nil,
          attributes: [.protectionKey: FileProtectionType.none])
      }
      guard let handle = try? FileHandle(forWritingTo: url) else { return }
      handle.seekToEndOfFile()
      handle.write(line + Data("\n".utf8))
      try? handle.close()
    }
  }

  private static func name(_ state: UIApplication.State) -> String {
    switch state {
    case .active: return "active"
    case .inactive: return "inactive"
    case .background: return "background"
    @unknown default: return "unknown"
    }
  }

  private static func name(_ state: UIScene.ActivationState) -> String {
    switch state {
    case .unattached: return "unattached"
    case .foregroundActive: return "foregroundActive"
    case .foregroundInactive: return "foregroundInactive"
    case .background: return "background"
    @unknown default: return "unknown"
    }
  }
}
