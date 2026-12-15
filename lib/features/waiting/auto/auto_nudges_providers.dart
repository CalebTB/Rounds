import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/state/no_retry.dart';
import 'auto_nudges.dart';
import 'auto_nudges_controller.dart';
import 'auto_nudges_repository.dart';
import 'supabase_auto_nudges_repository.dart';

/// What the host's automatic nudges are read and set through.
final autoNudgesRepositoryProvider = Provider<AutoNudgesRepository>(
  (ref) => SupabaseAutoNudgesRepository(Supabase.instance.client),
);

/// One event's automatic nudges, by its id: the Automatic nudges row on
/// Who hasn't and its sheet read the same one, so the row behind the sheet
/// changes as a switch does.
final autoNudgesProvider = AsyncNotifierProvider.autoDispose
    .family<AutoNudgesController, AutoNudges, String>(
      AutoNudgesController.new,
      retry: noAutomaticRetry,
    );
