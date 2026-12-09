import '../config/app_config.dart';

/// An event's guest link (Sprint 17): `<domain>/e/<code>` once the domain
/// is set, and `rounds://e/<code>` until then, as invite links are built
/// (`InviteLinks`). The code is eight characters from the invite code's
/// alphabet, shown to people as two groups of four (`InviteCodeText`).
///
/// Opening these links in the app is the next part of Sprint 17.
abstract final class EventLinks {
  /// The one path segment before the code, on the domain and in the scheme.
  static const eventSegment = 'e';

  /// The link for [code], to share.
  static Uri build(String code) => AppConfig.webBase.isEmpty
      ? Uri(scheme: AppConfig.linkScheme, host: eventSegment, path: '/$code')
      : Uri.parse('${AppConfig.webBase}/$eventSegment/$code');
}
