import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/theme.dart';
import 'crew_providers.dart';
import 'group_invite.dart';

/// Make a new code on Invite to group, by the group's id: the code made on
/// this visit, and whether one is being made.
@immutable
class NewInviteCode {
  const NewInviteCode({this.made, this.making = false});

  /// The fresh invite, once one is made: it stands in for the one the
  /// screen opened with, whose code no longer works.
  final GroupInvite? made;
  final bool making;
}

/// Makes a new code for the group (`CrewRepository.replaceInvite`): the
/// old code is refused from then on. Kept while Invite to group shows;
/// opened again, the screen asks for the live invite, which is this one.
final inviteNewCodeProvider = NotifierProvider.autoDispose
    .family<InviteNewCodeController, NewInviteCode, String>(
      InviteNewCodeController.new,
    );

class InviteNewCodeController extends Notifier<NewInviteCode> {
  InviteNewCodeController(this.groupId);

  final String groupId;

  @override
  NewInviteCode build() => const NewInviteCode();

  /// Makes the new code. Completes true once it is made; false when it
  /// couldn't be, or ran past `LoadingTiming.giveUpAfter`, and then the
  /// old code is still the one shown, and still works unless the server
  /// made the new one after all.
  Future<bool> make() async {
    if (!ref.mounted || state.making) return false;
    final before = state.made;
    state = NewInviteCode(made: before, making: true);
    try {
      final fresh = await ref
          .read(crewRepositoryProvider)
          .replaceInvite(groupId)
          .timeout(LoadingTiming.giveUpAfter);
      if (!ref.mounted) return false;
      state = NewInviteCode(made: fresh);
      return true;
    } catch (_) {
      if (ref.mounted) state = NewInviteCode(made: before);
      return false;
    }
  }
}
