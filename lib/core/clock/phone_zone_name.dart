import 'package:flutter/services.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

/// The name of the time zone the phone is set to, such as
/// "America/Chicago": what `events.time_zone` records for an event the
/// phone makes or edits (Sprint 5, decision 4). Only the server uses it, to
/// end the event's day and to keep a repeat at the same clock time across
/// daylight saving; the phone shows times through `PhoneTimeZone`.
///
/// Read through `phoneZoneNameProvider`, so a test can name any zone.
abstract interface class PhoneZoneName {
  /// The zone's IANA name, read afresh each time, so a phone that travels
  /// names the zone it is in now. Null when the phone can't say: the server
  /// then keeps an edited event's zone, and uses UTC for a new one.
  Future<String?> read();
}

/// The name the phone's own settings give, through `flutter_timezone`.
class SystemZoneName implements PhoneZoneName {
  const SystemZoneName();

  @override
  Future<String?> read() async {
    try {
      final name = (await FlutterTimezone.getLocalTimezone()).identifier;
      return name.isEmpty ? null : name;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
