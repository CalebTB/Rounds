import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'group_limits.dart';
import 'group_limits_controller.dart';
import 'group_limits_providers.dart';

/// Whether one group has Rounds+, as one person's phone knows it
/// (`groupHasPlusOfProvider`, behind `groupHasPlusProvider`).
///
/// It answers first from what the phone remembers (`GroupPlusMemory`),
/// and only waits for the server on a phone that remembers nothing. Every
/// answer the server gives after that replaces it. If the server can't be
/// reached and nothing is remembered it fails, and screens show the free
/// look.
class GroupHasPlus extends AsyncNotifier<bool> {
  GroupHasPlus(this.asked);

  /// Whose answer this is, and about which group.
  final GroupOfPerson asked;

  @override
  Future<bool> build() async {
    final limits = groupLimitsOfProvider(asked);
    // The server's answers as they land, the first and each read again.
    ref.listen(limits, (_, next) {
      final heard = _heard(next);
      if (heard != null && state.value != heard) state = AsyncData(heard);
    });
    final remembered = await _remembered();
    // The server may have answered while the phone looked.
    final heard = _heard(ref.read(limits));
    if (heard != null) return heard;
    if (remembered != null) return remembered;
    return (await ref.read(limits.future)).hasPlus;
  }

  /// What the server last said, or null before its first answer.
  static bool? _heard(AsyncValue<GroupLimits> limits) => limits.value?.hasPlus;

  Future<bool?> _remembered() async {
    try {
      return await ref
          .read(groupPlusMemoryProvider)
          .read(personId: asked.personId, groupId: asked.groupId);
    } on Exception {
      return null;
    }
  }
}
