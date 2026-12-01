import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'polls_repository.dart';
import 'supabase_polls_repository.dart';

/// What Start a poll, the vote rows and the host's Pick save through
/// (Sprint 7). A poll is read as an event (`eventDetailProvider`).
final pollsRepositoryProvider = Provider<PollsRepository>(
  (ref) => SupabasePollsRepository(Supabase.instance.client),
);
