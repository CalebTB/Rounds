import Foundation

/// Where the server is and the app's publishable key (act-1, Decided 18).
///
/// The extension is its own program and can't read the app's Dart
/// settings, so `server_settings.sh` writes both into `Server.plist`
/// inside it while building, from the same settings the app is built with.
struct ServerSettings {
  let url: String
  let key: String

  /// The Keychain account the app keeps the sign-in under, as
  /// `SecureSessionStorage.sessionKeyFor` names it:
  /// `sb-<first part of the host>-auth-token`.
  var sessionAccount: String {
    let host = URLComponents(string: url)?.host ?? ""
    let first = host.split(separator: ".").first.map(String.init) ?? ""
    return "sb-\(first)-auth-token"
  }

  /// Nil when the build carried no settings (a test build).
  static func read(from bundle: Bundle = .main) -> ServerSettings? {
    guard let file = bundle.url(forResource: "Server", withExtension: "plist"),
      let values = NSDictionary(contentsOf: file) as? [String: String],
      let url = values["SupabaseUrl"], !url.isEmpty,
      let key = values["SupabasePublishableKey"], !key.isEmpty
    else { return nil }
    return ServerSettings(url: url, key: key)
  }
}
