import Flutter
import UIKit

/// The phone's own emoji keyboard, opened for the hold menu's seventh
/// spot (limits-1 Part B; `lib/features/chat/channel_emoji_keyboard.dart`).
///
/// Flutter's own text field can't ask for the emoji keyboard, so a hidden
/// `UITextField` does: it says its keyboard is the emoji one
/// (`textInputMode`) and names itself with an empty
/// `textInputContextIdentifier`, the pair that opens on emoji (the emoji
/// test, Dec 27, 2026). Only what Apple lists is used.
///
/// The field takes nothing in. Each thing the keyboard gives is passed to
/// the app as it is (`text`), and the field stays empty: the app decides
/// whether it is one emoji. With the emoji keyboard turned off in
/// Settings the phone opens on letters, and the app says nothing more
/// about it (Caleb, Dec 27, 2026).
final class EmojiKeyboard: NSObject, UITextFieldDelegate {
  static let shared = EmojiKeyboard()

  private var channel: FlutterMethodChannel?
  private var field: EmojiKeyboardField?

  func start(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "rounds/emoji_keyboard", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "open":
        self?.open()
        result(nil)
      case "close":
        self?.close()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.channel = channel
  }

  private func open() {
    close()
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let windows = scenes.flatMap { $0.windows }
    let window = windows.first(where: { $0.isKeyWindow }) ?? windows.first
    guard let host = window?.rootViewController?.view else { return }
    let field = EmojiKeyboardField(frame: CGRect(x: 0, y: 0, width: 1, height: 1))
    field.delegate = self
    field.alpha = 0
    field.isAccessibilityElement = false
    field.autocorrectionType = .no
    field.spellCheckingType = .no
    field.autocapitalizationType = .none
    field.inputAssistantItem.leadingBarButtonGroups = []
    field.inputAssistantItem.trailingBarButtonGroups = []
    host.addSubview(field)
    self.field = field
    field.becomeFirstResponder()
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
      channel?.invokeMethod("text", arguments: ["text": string])
    }
    return false
  }

  func textFieldShouldReturn(_ textField: UITextField) -> Bool {
    false
  }
}

/// The hidden field that asks for the emoji keyboard (`EmojiKeyboard`).
private final class EmojiKeyboardField: UITextField {
  override var textInputMode: UITextInputMode? {
    UITextInputMode.activeInputModes.first(where: { $0.primaryLanguage == "emoji" })
      ?? super.textInputMode
  }

  override var textInputContextIdentifier: String? { "" }

  /// No Paste or Select menu over a field nobody can see.
  override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
    false
  }
}
