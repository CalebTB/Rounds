import 'package:flutter/foundation.dart';

import '../../core/config/app_config.dart';

/// The addresses made from a feed's token (MvpCalFeed): the private link
/// itself, the board's shortened form of it, and the two ways to add it to
/// a calendar.
@immutable
class CalendarFeedLink {
  CalendarFeedLink(String token, {String? base})
    : full = '${base ?? AppConfig.calendarFeedBase}/$token.ics',
      _token = token;

  /// The whole link, `<base>/<token>.ics`: what Copy copies.
  final String full;
  final String _token;

  static const _shownStart = 4;
  static const _shownEnd = 2;
  static const _ellipsis = '…';

  /// The link as the board shows it: "…/ics/k7m2…x9.ics", the token's
  /// first four and last two characters. A token too short to shorten
  /// shows whole.
  String get short {
    final t = _token;
    final middle = t.length <= _shownStart + _shownEnd
        ? t
        : '${t.substring(0, _shownStart)}$_ellipsis'
              '${t.substring(t.length - _shownEnd)}';
    final path = Uri.parse(full).pathSegments;
    final folder = path.length > 1 ? path[path.length - 2] : '';
    return '$_ellipsis/$folder/$middle.ics';
  }

  /// The link as `webcal://`, which the phone answers with its own
  /// subscribe prompt (Add to Apple Calendar).
  Uri get webcal {
    final link = Uri.parse(full);
    return Uri(
      scheme: 'webcal',
      host: link.host,
      port: link.hasPort ? link.port : null,
      path: link.path,
    );
  }

  /// Google Calendar's add-from-link page for the feed (Add to Google
  /// Calendar).
  Uri get google => Uri.parse(
    'https://calendar.google.com/calendar/r'
    '?cid=${Uri.encodeComponent(webcal.toString())}',
  );
}
