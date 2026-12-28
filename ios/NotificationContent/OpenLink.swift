import Foundation

/// The link "See the event" opens Rounds with: the plan a "who's free"
/// became. A tap on the notification itself would open the crew chat, so
/// this one names the plan.
///
/// It is the app's own link scheme with `notification` as its host, and
/// in its query the keys `PushTarget` reads from a push
/// (`lib/core/pushes/push_target.dart`): `kind`, `event_id`, `group_id`.
enum OpenLink {
  static let host = "notification"

  static func event(id: String, groupId: String?) -> URL? {
    guard let scheme = appScheme else { return nil }
    var link = URLComponents()
    link.scheme = scheme
    link.host = host
    link.queryItems = [
      URLQueryItem(name: "kind", value: "event_new"),
      URLQueryItem(name: "event_id", value: id),
    ]
    if let groupId, !groupId.isEmpty {
      link.queryItems?.append(URLQueryItem(name: "group_id", value: groupId))
    }
    return link.url
  }

  /// The app's link scheme, read from the app this extension sits in
  /// (`Rounds.app/PlugIns/NotificationContent.appex`), so it has one home.
  private static var appScheme: String? {
    let app = Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent()
    let types = Bundle(url: app)?.object(forInfoDictionaryKey: "CFBundleURLTypes")
    let schemes = (types as? [[String: Any]])?.first?["CFBundleURLSchemes"] as? [String]
    return schemes?.first
  }
}
