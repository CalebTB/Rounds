import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'setup_gate.dart';

/// The groups the signed-in person is in, as far as the phone knows,
/// oldest joined first (`SetupStatus.groupIds`): empty while signed out,
/// checking, or in none. An invite to one of them is already a member's.
final joinedGroupIdsProvider = Provider<List<String>>(
  (ref) => ref.watch(setupGateProvider).value?.groupIds ?? const [],
);
