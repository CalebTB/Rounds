import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'id_maker.dart';

/// What every feature makes new ids with. Tests put one that hands out
/// known ids in its place.
final idMakerProvider = Provider<IdMaker>((ref) => const SecureIdMaker());
