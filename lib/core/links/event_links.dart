import '../config/app_config.dart';

/// A guest link opened in the app (Sprint 17): its code, upper case, and
/// the guest token the web page kept for it, when the link carries one.
typedef EventLinkTap = ({String code, String? token});

/// An event's guest link (Sprint 17): `<domain>/e/<code>` once the domain
/// is set, and `rounds://e/<code>` until then, as invite links are built
/// (`InviteLinks`). The code is eight characters from the invite code's
/// alphabet, shown to people as two groups of four (`InviteCodeText`).
///
/// The guest page's "Open in Rounds" adds the browser's guest token,
/// `rounds://e/<code>?g=<token>`, so the app can claim the guest's answer
/// (`claim_guest`).
abstract final class EventLinks {
  /// The one path segment before the code, on the domain and in the scheme.
  static const eventSegment = 'e';

  /// The query key the guest token comes under.
  static const tokenQuery = 'g';

  static final _code = RegExp(r'^[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{8}$');

  /// The link for [code], to share.
  static Uri build(String code) => AppConfig.webBase.isEmpty
      ? Uri(scheme: AppConfig.linkScheme, host: eventSegment, path: '/$code')
      : Uri.parse('${AppConfig.webBase}/$eventSegment/$code');

  /// The guest web page for [code], to open in the in-app browser: the
  /// domain's, or null while there is no domain.
  static Uri? webPage(String code) => AppConfig.webBase.isEmpty
      ? null
      : Uri.parse('${AppConfig.webBase}/$eventSegment/$code');

  /// The code and token in [link], or null when [link] isn't a guest link:
  /// the app's scheme with `e` as its host, or the domain with `/e/<code>`
  /// as its path. A code in any case is read; one that can't be a code is
  /// not. An empty token counts as none.
  static EventLinkTap? read(Uri link) {
    final String? raw;
    if (link.scheme == AppConfig.linkScheme) {
      raw = link.host == eventSegment && link.pathSegments.length == 1
          ? link.pathSegments.single
          : null;
    } else if (_onDomain(link)) {
      final parts = link.pathSegments.where((part) => part.isNotEmpty).toList();
      raw = parts.length == 2 && parts.first == eventSegment
          ? parts.last
          : null;
    } else {
      raw = null;
    }
    if (raw == null) return null;
    final code = raw.toUpperCase();
    if (!_code.hasMatch(code)) return null;
    final token = link.queryParameters[tokenQuery];
    return (code: code, token: token == null || token.isEmpty ? null : token);
  }

  static bool _onDomain(Uri link) {
    if (AppConfig.webBase.isEmpty) return false;
    final base = Uri.parse(AppConfig.webBase);
    return (link.scheme == 'https' || link.scheme == 'http') &&
        link.host == base.host;
  }
}
