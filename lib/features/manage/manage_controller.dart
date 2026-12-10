import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/photos/photo_picker.dart';
import '../../core/photos/photo_providers.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/theme/theme.dart';
import '../crew/crew_failure.dart';
import '../crew/crew_providers.dart';
import '../crew/crew_repository.dart';
import '../crew/group_photo_store.dart';
import 'manage_outcome.dart';

/// One of Group settings' changes on its way.
enum ManageJob { rename, photo, remove, transfer, leave, delete }

/// The change on its way, and for a Remove, whose: the screen shows its
/// work on that row (Caleb, Dec 1).
typedef ManageWork = ({ManageJob job, String? memberId});

/// Group settings' changes (set 6 build notes): the owner's rename, group
/// photo, Remove, Transfer ownership and Delete group (Caleb, Dec 10), and
/// a member's Leave, through the crew repository and the group photo store. Its state is the change on
/// its way, or null; one goes at a time, and another asked for meanwhile
/// comes back [ManageOutcome.busy]. Group settings watches it to show the
/// change's work on its row, Retry's included.
///
/// Each gives up after `LoadingTiming.giveUpAfter`. When a change goes
/// through, or the server's refusal says the screen is out of date (the
/// caller isn't the owner now, the person has gone), the group is read
/// again before it returns, so the screen shows where things stand. Out
/// of the group, by leaving or because they were removed meanwhile, the
/// setup gate hears it, and the router sends the person to Join or start
/// a group.
///
/// It lives as long as the app, so a toast's Retry still works after the
/// screen has gone.
class ManageController extends Notifier<ManageWork?> {
  @override
  ManageWork? build() => null;

  /// Renames the group to [name]; the server trims it.
  Future<ManageOutcome> rename(String groupId, String name) => _run(
    ManageJob.rename,
    groupId,
    (crew) => crew.renameGroup(groupId, name),
  );

  /// A photo from the phone's own camera or photo library, or null when
  /// the person backed out.
  Future<Uint8List?> pickPhoto(PhotoSource source) =>
      ref.read(photoPickerProvider).pick(source, maxSide: groupPhotoMaxSide);

  /// Uploads [jpeg], points the group at it, then deletes [oldPath], the
  /// photo it showed before, once nothing points at it. When the group
  /// can't be pointed at the new photo, the new photo is deleted instead.
  Future<ManageOutcome> savePhoto(
    String groupId,
    Uint8List jpeg, {
    required String? oldPath,
  }) {
    final photos = ref.read(groupPhotoStoreProvider);
    return _run(ManageJob.photo, groupId, (crew) async {
      final path = await photos.upload(groupId, jpeg);
      try {
        await crew.setGroupPhoto(groupId, path);
      } catch (_) {
        await photos.delete(path);
        rethrow;
      }
      if (oldPath != null) await photos.delete(oldPath);
    });
  }

  /// Puts the letter tile back, then deletes [oldPath].
  Future<ManageOutcome> removePhoto(String groupId, {required String oldPath}) {
    final photos = ref.read(groupPhotoStoreProvider);
    return _run(ManageJob.photo, groupId, (crew) async {
      await crew.setGroupPhoto(groupId, null);
      await photos.delete(oldPath);
    });
  }

  /// Takes [memberId] out of the group.
  Future<ManageOutcome> remove(String groupId, String memberId) => _run(
    ManageJob.remove,
    groupId,
    (crew) => crew.removeMember(groupId, memberId),
    memberId: memberId,
  );

  /// Makes [newOwnerId] the owner; the caller stays in as a member.
  Future<ManageOutcome> transfer(String groupId, String newOwnerId) => _run(
    ManageJob.transfer,
    groupId,
    (crew) => crew.transferOwnership(groupId, newOwnerId),
  );

  /// Takes the caller out of the group. Once out, the setup gate hears it.
  /// Already out reads as having left.
  Future<ManageOutcome> leave(String groupId) async {
    final outcome = await _run(
      ManageJob.leave,
      groupId,
      (crew) => crew.leaveGroup(groupId),
      rereadsWhenDone: false,
    );
    if (outcome == ManageOutcome.done) {
      ref.read(setupGateProvider.notifier).groupLeft(groupId);
    }
    return outcome;
  }

  /// Deletes the group for everyone, then its photo at [photoPath], which
  /// nothing points at any more. Once it is gone, the setup gate hears it,
  /// as for a leave. Refused while it is owed on, whether it is owed on is
  /// read again with the group.
  Future<ManageOutcome> deleteGroup(String groupId, {String? photoPath}) async {
    final photos = ref.read(groupPhotoStoreProvider);
    final outcome = await _run(
      ManageJob.delete,
      groupId,
      (crew) => crew.deleteGroup(groupId),
      rereadsWhenDone: false,
    );
    if (outcome == ManageOutcome.done) {
      ref.read(setupGateProvider.notifier).groupLeft(groupId);
      if (photoPath != null) await photos.delete(photoPath);
    }
    return outcome;
  }

  /// Reads the group again, as a toast's Retry does once the server said
  /// the screen was out of date. Never fails: the screen keeps what it has.
  Future<void> reread(String groupId) async {
    // Held while it reads, so it isn't dropped meanwhile when the screen
    // has gone.
    final held = ref.listen(crewGroupProvider(groupId), (_, _) {});
    try {
      ref
        ..invalidate(crewGroupProvider(groupId))
        ..invalidate(groupOwedProvider(groupId));
      await ref.read(crewGroupProvider(groupId).future);
    } catch (_) {
      // What was on screen stays; the next pull down tries again.
    } finally {
      held.close();
    }
  }

  Future<ManageOutcome> _run(
    ManageJob job,
    String groupId,
    Future<void> Function(CrewRepository crew) change, {
    bool rereadsWhenDone = true,
    String? memberId,
  }) async {
    if (state != null) return ManageOutcome.busy;
    // Read before the wait, as the person may leave the screen meanwhile.
    final crew = ref.read(crewRepositoryProvider);
    final gate = ref.read(setupGateProvider.notifier);
    state = (job: job, memberId: memberId);
    ManageOutcome outcome;
    try {
      await change(crew).timeout(LoadingTiming.giveUpAfter);
      outcome = ManageOutcome.done;
    } on CrewFailure catch (failure) {
      outcome = ManageOutcome.of(failure.problem);
    } on Exception {
      // Out of reach, or given up on: TimeoutException is one too.
      outcome = ManageOutcome.failed;
    } finally {
      state = null;
    }
    if (outcome == ManageOutcome.notAMember) gate.groupLeft(groupId);
    if (outcome.rereads && (outcome != ManageOutcome.done || rereadsWhenDone)) {
      await reread(groupId);
    }
    return outcome;
  }
}

/// Group settings' changes.
final manageControllerProvider =
    NotifierProvider<ManageController, ManageWork?>(ManageController.new);
