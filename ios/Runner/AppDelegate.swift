import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    AppSwitcherCard.shared.start()
    Act0bApp.shared.start()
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
      // The channel keeps act-0's name, so nothing under lib/ changes.
      FlutterMethodChannel(name: "rounds/act0", binaryMessenger: registrar.messenger())
        .setMethodCallHandler { call, result in Act0bApp.shared.handle(call, result: result) }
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

// MARK: - act-0b, the across test (throwaway, never merged)

import UserNotifications

/// act-0b, the app's side. The app does not handle the buttons: the
/// notification content extension does, in its own process (see
/// `ios/NotificationContent/`). The app only tells the extension where
/// the server is, schedules the test notifications when it is opened, and
/// writes down what its own start finds in the Keychain, so the log shows
/// whether the sign-in the extension wrote back is the one the app picks
/// up.
final class Act0bApp {
  static let shared = Act0bApp()

  private let clearing = ProcessInfo.processInfo.environment["ACT0B_CLEAR"] == "1"

  func start() {
    if clearing {
      clear()
      return
    }
    // No actions: the extension draws the answers itself.
    UNUserNotificationCenter.current().setNotificationCategories([
      UNNotificationCategory(
        identifier: Act0bCore.category, actions: [], intentIdentifiers: [], options: [])
    ])
    var record: [String: Any] = ["what": "app-process-start"]
    if let config = try? Act0bCore.readConfig(), let kept = try? Act0bCore.readSession(config) {
      record["markFound"] = kept.session.mark
      record["leftSec"] = kept.session.secondsLeft
      record["group"] = kept.group
    }
    Act0bCore.log(record)
    for name in [
      UIScene.didActivateNotification, UIScene.didEnterBackgroundNotification,
      UIApplication.willTerminateNotification,
    ] {
      NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in
        var record: [String: Any] = ["what": "app-\(name.rawValue)"]
        if let config = try? Act0bCore.readConfig(), let kept = try? Act0bCore.readSession(config)
        {
          record["markFound"] = kept.session.mark
          record["leftSec"] = kept.session.secondsLeft
        } else {
          record["markFound"] = "none"
        }
        Act0bCore.log(record)
        self.dumpLog()
      }
    }
    dumpLog()
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    if clearing {
      result(nil)
      return
    }
    switch call.method {
    case "arm":
      guard let args = call.arguments as? [String: String],
        let url = args["url"], let key = args["key"], let sessionKey = args["sessionKey"]
      else {
        result(FlutterError(code: "act0b", message: "bad arguments", details: nil))
        return
      }
      let state = UIApplication.shared.applicationState
      do {
        try Act0bCore.writeConfig(Act0bCore.Config(url: url, key: key, sessionKey: sessionKey))
        Act0bCore.log(["what": "app-dart-arm", "appState": state.rawValue])
      } catch {
        Act0bCore.log(["what": "app-config-failed", "error": "\(error)"])
      }
      if state != .background { arm() }
      result(nil)
    case "log":
      result(Act0bCore.readLog())
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// After the test, before a clean build goes back on: a notification
  /// scheduled here would outlive the build. Takes away every test
  /// notification and the test's own two Keychain items. Leaves the
  /// person's sign-in alone.
  private func clear() {
    let center = UNUserNotificationCenter.current()
    center.setNotificationCategories([])
    center.getPendingNotificationRequests { pending in
      let ours = pending.map(\.identifier).filter { $0.hasPrefix("act0b-") }
      center.removePendingNotificationRequests(withIdentifiers: ours)
      center.getDeliveredNotifications { shown in
        let old = shown.map(\.request.identifier).filter { $0.hasPrefix("act0b-") }
        center.removeDeliveredNotifications(withIdentifiers: old)
        for account in ["config", "log"] {
          SecItemDelete(
            [
              kSecClass: kSecClassGenericPassword, kSecAttrService: Act0bCore.ownService,
              kSecAttrAccount: account,
            ] as CFDictionary)
        }
        let gone = (try? Act0bCore.read(Act0bCore.ownService, "config")) == nil
        let line = "cleared pending=\(ours.count) shown=\(old.count) keychainGone=\(gone)"
        try? line.write(
          to: self.folder().appendingPathComponent("cleared.txt"), atomically: true,
          encoding: .utf8)
        NSLog("act0b \(line)")
      }
    }
  }

  /// On opening the app: ask to notify if never asked, find the next plan
  /// and schedule the test notifications.
  private func arm() {
    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) {
      _, _ in
      Task {
        // Let the app's own start refresh the session first.
        try? await Task.sleep(nanoseconds: 4_000_000_000)
        do {
          let config = try Act0bCore.readConfig()
          let kept = try Act0bCore.readSession(config)
          // The app never refreshes natively here: only the extension does.
          let plan = try await Act0bCore.nextPlan(config, kept.session)
          self.schedule(plan, userId: kept.session.userId)
          Act0bCore.log([
            "what": "app-armed", "event": plan.eventId, "mine": plan.mine ?? "none",
            "markFound": kept.session.mark, "leftSec": kept.session.secondsLeft,
            "group": kept.group,
          ])
        } catch {
          Act0bCore.log(["what": "app-arm-failed", "error": "\(error)"])
        }
        self.dumpLog()
      }
    }
  }

  /// Six notifications from one opening of the app. 1 uses the sign-in
  /// as it is. 2 and 5 make the extension refresh it first, as a stale
  /// one would be, and write it back. 3 and 4 are slow on purpose, to
  /// close the notification before the answer saves; 4 then fails. 6
  /// comes after the sign-in has gone stale by itself.
  private func schedule(_ plan: Act0bCore.Plan, userId: String) {
    struct Item {
      let n: String
      let after: TimeInterval
      var force = false
      var slow = false
      var fail = false
    }
    let plans = [
      Item(n: "1", after: 60), Item(n: "2", after: 150, force: true),
      Item(n: "3", after: 240, slow: true), Item(n: "4", after: 330, slow: true, fail: true),
      Item(n: "5", after: 660, force: true), Item(n: "6", after: 3900),
    ]
    for item in plans {
      let content = UNMutableNotificationContent()
      content.title = plan.title
      content.body =
        item.slow
        ? "Test \(item.n). Touch and hold, press an answer, then close this straight away."
        : "Test \(item.n). Touch and hold, then press an answer. Don’t open Rounds."
      content.sound = .default
      content.categoryIdentifier = Act0bCore.category
      content.userInfo = [
        "event_id": plan.eventId, "event_title": plan.title, "user_id": userId,
        "force_refresh": item.force ? "1" : "0", "slow": item.slow ? "1" : "0",
        "fail": item.fail ? "1" : "0", "n": item.n,
      ]
      // A calendar date, not an interval, so it survives a restart.
      let when = Calendar.current.dateComponents(
        [.year, .month, .day, .hour, .minute, .second],
        from: Date().addingTimeInterval(item.after))
      UNUserNotificationCenter.current().add(
        UNNotificationRequest(
          identifier: "act0b-\(item.n)", content: content,
          trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
    }
  }

  /// A copy of the log in the app's own files, where it can be fetched
  /// from the phone.
  private func dumpLog() {
    try? Data(Act0bCore.readLog().utf8).write(
      to: folder().appendingPathComponent("log.jsonl"), options: [.atomic, .noFileProtection])
  }

  private func folder() -> URL {
    let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    let folder = base.appendingPathComponent("act0b", isDirectory: true)
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return folder
  }
}
