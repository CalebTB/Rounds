import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'chip_in_repository.dart';
import 'supabase_chip_in_repository.dart';

/// Where a birthday plan's gift chip-in comes from: the server (bday-3,
/// Part A). Tests override it with `FakeChipInRepository`.
final chipInRepositoryProvider = Provider<ChipInRepository>(
  (ref) => SupabaseChipInRepository(Supabase.instance.client),
);
