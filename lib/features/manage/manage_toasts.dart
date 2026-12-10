import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'manage_controller.dart';
import 'manage_outcome.dart';

/// Says what one of Group settings' changes came to, in a toast (Toast
/// README). No board words these.
///
/// A change that didn't get through says [failed], and its Retry [retry]s
/// it. When the server said the screen was out of date (the caller isn't
/// the owner now, [who] has left, the owner must transfer first) it says
/// so, as it does a delete refused while the group is owed on, and its
/// Retry reads the group again; the controller already has
/// once. A refused name that reaches here, through a Retry, says so in
/// Start a group's words. A change that went through, one that wasn't sent
/// while another was on its way, and one the caller is out of the group
/// for say nothing: the screen shows the first, and the router moves on
/// from the last.
class ManageToasts {
  const ManageToasts({
    required this.toasts,
    required this.strings,
    required this.actions,
    required this.groupId,
  });

  final ToastController? toasts;
  final AppLocalizations strings;
  final ManageController actions;
  final String groupId;

  void say(
    ManageOutcome outcome, {
    required String failed,
    required void Function() retry,
    String? who,
  }) {
    void reread() => actions.reread(groupId);
    final message = switch (outcome) {
      ManageOutcome.done ||
      ManageOutcome.busy ||
      ManageOutcome.notAMember => null,
      ManageOutcome.failed => AppToastMessage.problem(failed, onRetry: retry),
      ManageOutcome.notTheOwner => AppToastMessage.problem(
        strings.manageNotOwner,
        onRetry: reread,
      ),
      ManageOutcome.memberGone => AppToastMessage.problem(
        strings.manageMemberGone(who ?? ''),
        onRetry: reread,
      ),
      ManageOutcome.ownerMustTransfer => AppToastMessage.problem(
        strings.manageLeaveOwnerDetail,
        onRetry: reread,
      ),
      ManageOutcome.unpaidShares => AppToastMessage.problem(
        strings.manageDeleteOwedDetail,
        onRetry: reread,
      ),
      ManageOutcome.nameRefused => AppToastMessage.problem(
        strings.joinGroupNameRefused,
        onRetry: reread,
      ),
    };
    if (message != null) toasts?.show(message);
  }

  /// A confirm toast, for a change that went through.
  void confirm(String message) =>
      toasts?.show(AppToastMessage.confirm(message));
}
