import '../config/app_config.dart';

/// The sign-in email's button (Sprint 13, decision 28): it links straight to
/// `AppConfig.emailRedirect` with the email's token hash and
/// `type=email`, so the domain's `/auth` once the domain is set and
/// `rounds://auth` until then. That link opens the app from any mail app,
/// Gmail's too, and the app signs in with the hash itself. Nothing on the
/// way spends it.
abstract final class SignInLinks {
  /// The path segment on the domain, and the host in the app's scheme.
  static const authSegment = 'auth';

  /// The query parameter that carries the token hash.
  static const tokenHashParameter = 'token_hash';

  /// The token hash in [link], or null when [link] isn't a sign-in link:
  /// the app's scheme with `auth` as its host, or the domain with `/auth` as
  /// its path, and a token hash that isn't empty.
  static String? tokenHashIn(Uri link) {
    if (!_isAuthLink(link)) return null;
    final hash = link.queryParameters[tokenHashParameter]?.trim();
    return hash == null || hash.isEmpty ? null : hash;
  }

  static bool _isAuthLink(Uri link) {
    if (link.scheme == AppConfig.linkScheme) return link.host == authSegment;
    if (AppConfig.webBase.isEmpty) return false;
    final base = Uri.parse(AppConfig.webBase);
    final parts = link.pathSegments.where((part) => part.isNotEmpty).toList();
    return (link.scheme == 'https' || link.scheme == 'http') &&
        link.host == base.host &&
        parts.length == 1 &&
        parts.single == authSegment;
  }
}
