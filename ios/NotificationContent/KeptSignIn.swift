import Foundation
import Security

/// The person's sign-in, as the app keeps it (act-1, Decided 9 and 15).
///
/// It is the Keychain item `flutter_secure_storage` writes for
/// `SecureSessionStorage`: a generic password in the app's own Keychain
/// group, which the extension's one entitlement opens to it. The extension
/// only ever reads it and changes it in place. It never deletes it or adds
/// one, so the item keeps its group and stays readable after the first
/// unlock.
struct KeptSignIn {
  /// The session as `supabase_flutter` wrote it.
  let json: [String: Any]

  var accessToken: String { json["access_token"] as? String ?? "" }
  var refreshToken: String { json["refresh_token"] as? String ?? "" }
  var userId: String { (json["user"] as? [String: Any])?["id"] as? String ?? "" }

  /// When the access token runs out, in seconds since 1970.
  var expiresAt: TimeInterval { (json["expires_at"] as? NSNumber)?.doubleValue ?? 0 }

  /// Whether the access token is good for long enough to send one call.
  var isFresh: Bool { expiresAt - Date().timeIntervalSince1970 > KeptSignIn.freshFor }

  /// A sign-in with less than this left is renewed before it is used.
  static let freshFor: TimeInterval = 60

  init?(data: Data) {
    guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
      json["access_token"] is String, json["refresh_token"] is String
    else { return nil }
    self.json = json
  }
}

/// The Keychain item the sign-in is kept in.
struct SignInStore {
  let account: String

  /// The service `flutter_secure_storage` keeps every item under.
  private static let service = "flutter_secure_storage_service"

  enum Failure: Error {
    /// The Keychain refused, with its status.
    case keychain(OSStatus)
  }

  private var query: [CFString: Any] {
    [
      kSecClass: kSecClassGenericPassword,
      kSecAttrService: SignInStore.service,
      kSecAttrAccount: account,
    ]
  }

  /// The kept sign-in. Nil when nobody is signed in.
  func read() throws -> KeptSignIn? {
    var find = query
    find[kSecReturnData] = true
    find[kSecMatchLimit] = kSecMatchLimitOne
    var item: CFTypeRef?
    let status = SecItemCopyMatching(find as CFDictionary, &item)
    if status == errSecItemNotFound { return nil }
    guard status == errSecSuccess, let data = item as? Data else {
      throw Failure.keychain(status)
    }
    return KeptSignIn(data: data)
  }

  /// Puts a renewed sign-in where the old one was, and reads it back to
  /// be sure the app will find it.
  func write(_ data: Data) throws {
    let status = SecItemUpdate(query as CFDictionary, [kSecValueData: data] as CFDictionary)
    guard status == errSecSuccess else { throw Failure.keychain(status) }
    guard let kept = try read(), let wanted = KeptSignIn(data: data),
      kept.refreshToken == wanted.refreshToken
    else { throw Failure.keychain(errSecItemNotFound) }
  }
}
