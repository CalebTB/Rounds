import 'dart:async';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import '../theme/theme.dart';
import 'group_limits_providers.dart';

/// The Buy screen that is up: its group, and whether the phone knew the
/// group to have Rounds+ when it opened.
@immutable
class PlusBuyUp {
  const PlusBuyUp({required this.groupId, required this.hadPlus});

  final String groupId;
  final bool hadPlus;

  @override
  bool operator ==(Object other) =>
      other is PlusBuyUp &&
      other.groupId == groupId &&
      other.hadPlus == hadPlus;

  @override
  int get hashCode => Object.hash(groupId, hadPlus);
}

/// Keeps which Buy screen is up ([plusBuyOpenProvider]). The Buy screen
/// says so itself: [opened] once it is there, and [closing] as it starts to
/// leave.
///
/// Neither may be called while the tree builds: [opened] goes after the
/// screen's first frame.
class PlusBuyOpen extends Notifier<PlusBuyUp?> {
  Timer? _leaving;

  @override
  PlusBuyUp? build() {
    // Whoever signs in next starts with none.
    ref.watch(currentPersonProvider.select((person) => person?.id));
    ref.onDispose(() => _leaving?.cancel());
    return null;
  }

  /// [groupId]'s Buy screen is up.
  void opened(String groupId) {
    _leaving?.cancel();
    if (state?.groupId == groupId) return;
    state = PlusBuyUp(
      groupId: groupId,
      hadPlus: ref.read(groupHasPlusProvider(groupId)).value ?? false,
    );
  }

  /// [groupId]'s Buy screen starts going down. It counts as up for the
  /// `durationBase` that takes, so what waits for it moves once the page
  /// under it is in full view.
  void closing(String groupId) {
    if (state?.groupId != groupId) return;
    _leaving?.cancel();
    _leaving = Timer(AppDurations.durationBase, () => state = null);
  }
}

/// The group whose Buy screen is up, if any, until it is all the way down.
final plusBuyOpenProvider = NotifierProvider<PlusBuyOpen, PlusBuyUp?>(
  PlusBuyOpen.new,
);
