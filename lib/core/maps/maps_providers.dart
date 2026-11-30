import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'maps_opener.dart';
import 'phone_maps_opener.dart';

/// What every feature opens an address in maps through.
final mapsOpenerProvider = Provider<MapsOpener>(
  (ref) => const PhoneMapsOpener(),
);
