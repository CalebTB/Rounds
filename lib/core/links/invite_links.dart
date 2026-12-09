import '../config/app_config.dart';

/// Invite links (Sprint 13): `<domain>/join/<code>` once the domain is set,
/// and `rounds://join/<code>` until then (decision 5). Both open the same
/// place, and the QR on Invite to group is drawn from [build]'s link.
abstract final class InviteLinks {
  /// The one path segment before the code, on the domain and in the scheme.
  static const joinSegment = 'join';

  /// The letters and digits an invite code is made of: no 0, O, 1, I or L.
  /// Eight of them from Sprint 16; six before, still good until they
  /// expire.
  static final _code = RegExp(
    r'^(?:[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{6}|'
    r'[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{8})$',
  );

  /// The link for [code], to share or draw as a QR.
  static Uri build(String code) => AppConfig.webBase.isEmpty
      ? Uri(scheme: AppConfig.linkScheme, host: joinSegment, path: '/$code')
      : Uri.parse('${AppConfig.webBase}/$joinSegment/$code');

  /// The code in [link], upper case, or null when [link] isn't an invite
  /// link: the app's scheme with `join` as its host, or the domain with
  /// `/join/<code>` as its path. A code in any case is read, and one that
  /// can't be an invite code is not.
  static String? codeIn(Uri link) {
    final String? raw;
    if (link.scheme == AppConfig.linkScheme) {
      raw = link.host == joinSegment && link.pathSegments.length == 1
          ? link.pathSegments.single
          : null;
    } else if (_onDomain(link)) {
      final parts = link.pathSegments.where((part) => part.isNotEmpty).toList();
      raw = parts.length == 2 && parts.first == joinSegment ? parts.last : null;
    } else {
      raw = null;
    }
    if (raw == null) return null;
    final code = raw.toUpperCase();
    return _code.hasMatch(code) ? code : null;
  }

  static bool _onDomain(Uri link) {
    if (AppConfig.webBase.isEmpty) return false;
    final base = Uri.parse(AppConfig.webBase);
    return (link.scheme == 'https' || link.scheme == 'http') &&
        link.host == base.host;
  }
}
