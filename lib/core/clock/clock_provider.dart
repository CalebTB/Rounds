import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'clock.dart';

/// The clock every feature reads. Tests put a fixed one in its place.
final clockProvider = Provider<Clock>((ref) => const SystemClock());
