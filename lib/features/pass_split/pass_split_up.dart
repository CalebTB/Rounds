import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pass_cost.dart';
import 'pass_split_providers.dart';

/// The split screen that is up: its group, and what the page under it
/// showed of the group's cost as it opened.
@immutable
class PassSplitUp {
  const PassSplitUp({required this.groupId, required this.cost});

  final String groupId;
  final PassCost? cost;
}

/// Which group's split screen is up, until it is all the way down
/// (`passSplitUpProvider`). While it is, the page under it keeps what it
/// showed, so its card or row changes in full view and not behind the
/// screen (Motion 70; Caleb, Dec 27, 2026).
class PassSplitUpController extends Notifier<PassSplitUp?> {
  @override
  PassSplitUp? build() => null;

  void opened(String groupId) {
    final cost = passCostProvider(groupId);
    state = PassSplitUp(
      groupId: groupId,
      cost: ref.read(cost.exists) ? ref.read(cost).value : null,
    );
  }

  /// It is all the way down, or gone with the app.
  void closed() {
    if (ref.mounted) state = null;
  }
}
