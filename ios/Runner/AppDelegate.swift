import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    AppSwitcherCard.shared.start()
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
    // limits-1 Part T, the emoji test: throwaway, never merged.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "EmojiTest") {
      EmojiTest.shared.start(messenger: registrar.messenger())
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

/// The emoji test (limits-1 Part T): the phone's own emoji keyboard,
/// opened for the hold menu's seventh spot. Throwaway: nothing here ships
/// and its branch is never merged. The screen is
/// `tool/emoji_test/emoji_test_screen.dart`.
///
/// Flutter's own text field can't ask for the emoji keyboard, so a hidden
/// `UITextField` does. It takes nothing in: each thing the keyboard gives
/// is passed to the screen as it is, and the field stays empty. Three ways
/// of asking, picked on the screen:
///
/// - `recipe`: the field says its keyboard is the emoji one
///   (`textInputMode`) and names itself with an empty
///   `textInputContextIdentifier`, the pair that has opened the emoji
///   keyboard since iOS 13.
/// - `mode`: `textInputMode` alone.
/// - `type`: keyboard type 124, which Apple doesn't list. For the test
///   only, to know what it does when the first two can't work.
///
/// It also says when the keyboard is about to show and how tall it will
/// be, so the screen can tell whether Flutter hears in time to lift the
/// message with it.
final class EmojiTest: NSObject, UITextFieldDelegate {
  static let shared = EmojiTest()

  private var channel: FlutterMethodChannel?
  private var field: EmojiTestField?
  private var askedAt = CACurrentMediaTime()
  private var observers: [NSObjectProtocol] = []

  func start(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "rounds/emoji_test", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "info":
        result(self?.info())
      case "open":
        let way = (call.arguments as? [String: Any])?["way"] as? String ?? "recipe"
        self?.open(way: way)
        result(nil)
      case "close":
        self?.close()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.channel = channel
    watchKeyboard()
  }

  private func info() -> [String: Any] {
    var system = utsname()
    uname(&system)
    let model = withUnsafePointer(to: &system.machine) {
      $0.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) }
    }
    return [
      "phone": model,
      "system": "iOS \(UIDevice.current.systemVersion)",
      "keyboards": keyboards(),
    ]
  }

  /// The keyboards turned on in Settings, in their order.
  private func keyboards() -> [String] {
    UITextInputMode.activeInputModes.map { describe($0) }
  }

  /// A keyboard's language, and its own name where it gives one: a
  /// keyboard from another company says who made it only there. Read by
  /// name, for the test alone.
  private func describe(_ mode: UITextInputMode?) -> String {
    guard let mode = mode else { return "none" }
    var name = mode.primaryLanguage ?? "no language"
    if mode.responds(to: NSSelectorFromString("identifier")),
      let id = mode.value(forKey: "identifier") as? String
    {
      name += " (\(id))"
    }
    return name
  }

  private func open(way: String) {
    close()
    askedAt = CACurrentMediaTime()
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let windows = scenes.flatMap { $0.windows }
    let window = windows.first(where: { $0.isKeyWindow }) ?? windows.first
    guard let host = window?.rootViewController?.view
    else {
      send("opened", ["became": false, "wanted": way, "showing": "none", "keyboards": keyboards()])
      return
    }
    let field = EmojiTestField(frame: CGRect(x: 0, y: 0, width: 1, height: 1))
    field.way = way
    field.delegate = self
    field.alpha = 0
    field.isAccessibilityElement = false
    field.autocorrectionType = .no
    field.spellCheckingType = .no
    field.autocapitalizationType = .none
    field.inputAssistantItem.leadingBarButtonGroups = []
    field.inputAssistantItem.trailingBarButtonGroups = []
    if way == "type", let unlisted = UIKeyboardType(rawValue: 124) {
      field.keyboardType = unlisted
    }
    host.addSubview(field)
    self.field = field
    let became = field.becomeFirstResponder()
    send(
      "opened",
      [
        "became": became,
        "wanted": way == "type" ? "keyboard type 124" : describe(field.textInputMode),
        "showing": describe(field.showing),
        "keyboards": keyboards(),
        "ms": since(),
      ])
  }

  private func close() {
    guard let field = field else { return }
    self.field = nil
    field.delegate = nil
    field.resignFirstResponder()
    field.removeFromSuperview()
  }

  /// One thing the keyboard gave: passed on whole, and never kept.
  func textField(
    _ textField: UITextField, shouldChangeCharactersIn range: NSRange,
    replacementString string: String
  ) -> Bool {
    if !string.isEmpty {
      send("text", ["text": string, "showing": describe(field?.showing), "ms": since()])
    }
    return false
  }

  func textFieldShouldReturn(_ textField: UITextField) -> Bool {
    send("return", ["ms": since()])
    return false
  }

  private func watchKeyboard() {
    let center = NotificationCenter.default
    let moves: [(Notification.Name, String)] = [
      (UIResponder.keyboardWillShowNotification, "willShow"),
      (UIResponder.keyboardDidShowNotification, "didShow"),
      (UIResponder.keyboardWillChangeFrameNotification, "willChangeFrame"),
      (UIResponder.keyboardWillHideNotification, "willHide"),
      (UIResponder.keyboardDidHideNotification, "didHide"),
    ]
    for (name, what) in moves {
      observers.append(
        center.addObserver(forName: name, object: nil, queue: .main) { [weak self] note in
          guard let self = self else { return }
          let end =
            (note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue
            ?? .zero
          let seconds =
            (note.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? NSNumber)?
            .doubleValue ?? 0
          let screen = UIScreen.main.bounds.height
          self.send(
            "keyboard",
            [
              "what": what,
              "height": Double(max(0, screen - end.minY)),
              "duration": Int(seconds * 1000),
              "ms": self.since(),
            ])
        })
    }
    observers.append(
      center.addObserver(
        forName: UITextInputMode.currentInputModeDidChangeNotification, object: nil, queue: .main
      ) { [weak self] _ in
        guard let self = self, let field = self.field else { return }
        self.send("mode", ["showing": self.describe(field.showing), "ms": self.since()])
      })
  }

  private func since() -> Int {
    Int((CACurrentMediaTime() - askedAt) * 1000)
  }

  private func send(_ name: String, _ said: [String: Any]) {
    channel?.invokeMethod(name, arguments: said)
  }
}

/// The hidden field that asks for the emoji keyboard (`EmojiTest`).
private final class EmojiTestField: UITextField {
  var way = "recipe"

  /// The keyboard that is really showing, whatever this field asked for.
  var showing: UITextInputMode? { super.textInputMode }

  override var textInputMode: UITextInputMode? {
    if way == "type" { return super.textInputMode }
    return UITextInputMode.activeInputModes.first(where: { $0.primaryLanguage == "emoji" })
      ?? super.textInputMode
  }

  override var textInputContextIdentifier: String? {
    way == "recipe" ? "" : super.textInputContextIdentifier
  }

  /// No Paste or Select menu over a field nobody can see.
  override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
    false
  }
}
