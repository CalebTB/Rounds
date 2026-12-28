import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/photos/photo_picker.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../crew/crew_roster.dart';
import '../plus/leaving/group_charging_notice.dart';
import 'ask_first_sheet.dart';
import 'manage_controller.dart';
import 'manage_outcome.dart';
import 'manage_toasts.dart';
import 'photo_choice.dart';
import 'rename_sheet.dart';
import 'transfer_sheet.dart';

/// What each of Group settings' taps does, for [group] as [personId] sees
/// it: the sheet that asks first, the change through [ManageController],
/// then a toast for what it came to (`ManageToasts`).
///
/// Everything it needs after a wait is read before it, as the screen may
/// have gone by then.
class ManageFlows {
  ManageFlows(this.context, WidgetRef ref, {required this.group})
    : actions = ref.read(manageControllerProvider.notifier),
      _say = ManageToasts(
        toasts: ToastHost.maybeOf(context),
        strings: AppLocalizations.of(context),
        actions: ref.read(manageControllerProvider.notifier),
        groupId: group.id,
      );

  final BuildContext context;
  final CrewGroup group;
  final ManageController actions;
  final ManageToasts _say;

  AppLocalizations get _strings => _say.strings;

  /// Group name: the rename sheet, which sends the name itself.
  Future<void> rename() async {
    String? sent;
    final outcome = await showRenameSheet(
      context,
      current: group.name,
      save: (name) => actions.rename(group.id, sent = name),
    );
    final name = sent;
    if (outcome == null || name == null) return;
    _renamed(outcome, name);
  }

  void _renamed(ManageOutcome outcome, String name) => _say.say(
    outcome,
    failed: _strings.manageRenameFailed,
    retry: () async => _renamed(await actions.rename(group.id, name), name),
  );

  /// Group photo, or the mark: the phone's own action sheet, then its
  /// camera or photo library. Backing out of either does nothing.
  Future<void> changePhoto() async {
    final oldPath = group.photoPath;
    final choice = await askPhotoChoice(context, hasPhoto: oldPath != null);
    switch (choice) {
      case null:
        return;
      case PhotoChoice.remove:
        if (oldPath != null) await _removePhoto(oldPath);
      case PhotoChoice.take || PhotoChoice.choose:
        final photo = await actions.pickPhoto(
          choice == PhotoChoice.take ? PhotoSource.camera : PhotoSource.library,
        );
        if (photo != null) await _savePhoto(photo, oldPath);
    }
  }

  Future<void> _savePhoto(Uint8List photo, String? oldPath) async {
    final outcome = await actions.savePhoto(group.id, photo, oldPath: oldPath);
    _say.say(
      outcome,
      failed: _strings.managePhotoFailed,
      retry: () => _savePhoto(photo, oldPath),
    );
  }

  Future<void> _removePhoto(String oldPath) async {
    final outcome = await actions.removePhoto(group.id, oldPath: oldPath);
    _say.say(
      outcome,
      failed: _strings.managePhotoFailed,
      retry: () => _removePhoto(oldPath),
    );
  }

  /// A member's Remove: asks first (MvpManageRemove), then removes them.
  Future<void> remove(CrewMember member) async {
    final name = member.firstName;
    final yes = await askFirst(
      context,
      title: _strings.manageRemoveTitle(name),
      message: _strings.manageRemoveMessage(name, group.name),
      confirmLabel: _strings.manageRemoveLabel(name),
    );
    if (yes) await _remove(member);
  }

  Future<void> _remove(CrewMember member) async {
    final outcome = await actions.remove(group.id, member.id);
    _say.say(
      outcome,
      failed: _strings.manageRemoveFailed(member.firstName),
      retry: () => _remove(member),
      who: member.firstName,
    );
  }

  /// Transfer ownership: the person tiles (MvpManageTransfer), then the
  /// transfer, and "Jordan owns The Usuals now". The screen becomes the
  /// member's view once the group is read again.
  Future<void> transfer(String personId) async {
    final others = crewRoster(group, personId)
      ..removeWhere((member) => member.id == personId);
    final picked = await pickNewOwner(
      context,
      groupName: group.name,
      members: others,
    );
    if (picked != null) await _transfer(picked);
  }

  Future<void> _transfer(CrewMember to) async {
    final outcome = await actions.transfer(group.id, to.id);
    if (outcome == ManageOutcome.done) {
      _say.confirm(_strings.manageTransferred(to.firstName, group.name));
      return;
    }
    _say.say(
      outcome,
      failed: _strings.manageTransferFailed,
      retry: () => _transfer(to),
      who: to.firstName,
    );
  }

  /// The owner's Delete group: asks first, as Leave group does (no board
  /// draws it; Caleb, Dec 10), then deletes it for everyone, its photo
  /// with it. Someone who pays for its Rounds+ is told Apple keeps charging
  /// them (V2PlusDelete). The router then moves on as after a leave: to the
  /// person's next group, or Join or start a group.
  Future<void> delete() async {
    final yes = await askFirst(
      context,
      title: _strings.manageDeleteTitle(group.name),
      message: _strings.manageDeleteMessage,
      confirmLabel: _strings.manageDelete,
      notice: GroupChargingNotice.delete(
        groupId: group.id,
        groupName: group.name,
      ),
    );
    if (yes) await _delete();
  }

  Future<void> _delete() async {
    final outcome = await actions.deleteGroup(
      group.id,
      photoPath: group.photoPath,
    );
    _say.say(
      outcome,
      failed: _strings.manageDeleteFailed(group.name),
      retry: _delete,
    );
  }

  /// A member's Leave group: asks first (MvpManageLeave), then leaves.
  /// Someone who pays for its Rounds+ is told Apple keeps charging them
  /// (V2PlusLeave).
  /// The router then sends them to Join or start a group.
  Future<void> leave() async {
    final yes = await askFirst(
      context,
      title: _strings.manageLeaveTitle(group.name),
      message: _strings.manageLeaveMessage,
      confirmLabel: _strings.manageLeave,
      notice: GroupChargingNotice.leave(
        groupId: group.id,
        groupName: group.name,
      ),
    );
    if (yes) await _leave();
  }

  Future<void> _leave() async {
    final outcome = await actions.leave(group.id);
    _say.say(
      outcome,
      failed: _strings.manageLeaveFailed(group.name),
      retry: _leave,
    );
  }
}
