import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'phone_time_zone.dart';
import 'phone_zone_name.dart';

/// The time zone every feature reads times through. Tests put a fixed one
/// in its place, such as Central or Eastern.
final phoneTimeZoneProvider = Provider<PhoneTimeZone>(
  (ref) => const SystemTimeZone(),
);

/// The name of the phone's zone, sent with an event as it is made or
/// edited. Tests put a fixed one in its place.
final phoneZoneNameProvider = Provider<PhoneZoneName>(
  (ref) => const SystemZoneName(),
);
