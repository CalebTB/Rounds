import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    AppSwitcherCard.shared.start()
    AnswerCategories.register()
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
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "AppIconSwitch") {
      let channel = FlutterMethodChannel(
        name: "rounds/app_icon",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { call, result in
        switch call.method {
        case "canChange":
          result(AppIconSwitch.canChange)
        case "current":
          result(UIApplication.shared.alternateIconName)
        case "change":
          let name = (call.arguments as? [String: Any])?["name"] as? String
          AppIconSwitch.change(to: name, result: result)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }
}

/// The two kinds of notification that can be answered where they are
/// (act-1): a plan, and a crew chat's "who's free". `send-push` sends
/// them under these names, and the notification content extension
/// (`ios/NotificationContent/`) draws them once opened, with the answers
/// in a row. They are registered with no actions: with any, the iPhone
/// adds its own list of buttons under Rounds' row.
enum AnswerCategories {
  static let names = ["answer_plan", "answer_headcount"]

  /// Adds the two to whatever categories are already registered.
  static func register() {
    let center = UNUserNotificationCenter.current()
    center.getNotificationCategories { registered in
      let ours = names.map {
        UNNotificationCategory(identifier: $0, actions: [], intentIdentifiers: [], options: [])
      }
      center.setNotificationCategories(
        registered.filter { !names.contains($0.identifier) }.union(ours))
    }
  }
}

/// The Home Screen icon, swapped for one of the extra icons built into
/// the app (plus-2 Part B; `lib/core/app_icon/phone_app_icon.dart`). An
/// icon is named by its Icon Composer file in this folder; nil is the
/// app's first icon. The phone shows its own message after each change.
enum AppIconSwitch {
  /// Whether this phone can swap the icon and this build carries icons to
  /// swap to (Xcode lists them in the Info.plist it builds, under
  /// CFBundleIcons).
  static var canChange: Bool {
    guard UIApplication.shared.supportsAlternateIcons,
      let icons = Bundle.main.object(forInfoDictionaryKey: "CFBundleIcons") as? [String: Any],
      let others = icons["CFBundleAlternateIcons"] as? [String: Any]
    else { return false }
    return !others.isEmpty
  }

  static func change(to name: String?, result: @escaping FlutterResult) {
    UIApplication.shared.setAlternateIconName(name) { error in
      DispatchQueue.main.async {
        if let error = error {
          result(FlutterError(code: "refused", message: error.localizedDescription, details: nil))
        } else {
          result(nil)
        }
      }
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
