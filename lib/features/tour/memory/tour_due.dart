import '../../../core/setup/setup_status.dart';
import '../tour_memory.dart';

/// Owes [personId] the tour's offer when the start or join that just
/// landed was their first group on this phone (tour-1, Builds 1): the
/// setup status [before] it had no group for them, nor any status for
/// them at all. Starting a group, joining by code or by an invite link,
/// and making a crew from a one-off all land through
/// `SetupGate.groupEntered`, which calls this. A second group, or someone
/// whose status the phone already had with a group, owes nothing; and
/// `markDue` never overwrites what is stored, so someone who already had
/// the offer isn't owed it again.
Future<void> owesTourOnFirstGroup(
  TourMemory memory, {
  required String personId,
  required SetupStatus? before,
}) async {
  final hadGroup =
      before != null &&
      before.personId == personId &&
      (before.groupId != null || before.groupIds.isNotEmpty);
  if (!hadGroup) await memory.markDue(personId);
}
