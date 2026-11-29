import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'phone_time_zone.dart';

/// The time zone every feature reads times through. Tests put a fixed one
/// in its place, such as Central or Eastern.
final phoneTimeZoneProvider = Provider<PhoneTimeZone>(
  (ref) => const SystemTimeZone(),
);
