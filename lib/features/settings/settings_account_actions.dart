import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/auth/sign_in_method.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/tab_of_page.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../crew/crew_providers.dart';
import '../plus/leaving/account_charging_notice.dart';
import 'delete_account_flow.dart';
import 'settings_failure.dart';
import 'sign_out_flow.dart';

/// How the Delete account sheet's red button ended: [appleClosed] when
/// Apple's sheet over it was closed, which keeps the sheet open.
enum _Deleted { done, owner, failed, appleClosed }

/// Settings' Sign out and Delete account rows: each asks first in its
/// sheet (MvpSettingsSignOut, MvpSettingsDelete), then does it.
class SettingsAccountActions {
  SettingsAccountActions(this._context, this._ref);

  final BuildContext _context;
  final WidgetRef _ref;

  AppLocalizations get _strings => AppLocalizations.of(_context);

  /// "Sign out?", then the clean-up and the sign-out. Where the phone
  /// doesn't offer Sign in with Apple (Android, decision 2) the line leaves
  /// out "or with Apple" (Sprint 11).
  Future<void> signOut() async {
    final strings = _strings;
    final toasts = ToastHost.of(_context);
    final flow = _ref.read(signOutFlowProvider);
    final apple = _ref.read(signInMethodsProvider).contains(SignInMethod.apple);
    final yes = await showAppConfirmSheet<bool>(
      _context,
      title: strings.settingsSignOutTitle,
      message: apple
          ? strings.settingsSignOutBody
          : strings.settingsSignOutBodyEmail,
      confirmLabel: strings.settingsSignOutConfirm,
      cancelLabel: strings.settingsCancel,
      onConfirm: () async => true,
    );
    if (yes == true) await _runSignOut(flow, toasts, strings);
  }

  /// The owner's sheet when they own the group and someone else is in it;
  /// otherwise "Delete your account?", whose red button deletes it, then
  /// signs out. A sole owner's sheet says the group goes too, and its photo
  /// is deleted with the account (Sprint 13, decision 27). The server
  /// finding them the owner after all opens the owner's sheet; no answer,
  /// a problem toast whose Retry asks again, with nothing removed. Closing
  /// Apple's sheet, which an Apple account sees first (Sprint 15), is no
  /// error: the sheet stays, with no toast. Someone who pays for a group's
  /// Rounds+ is told Apple keeps charging them (V2PlusDeleteAccount).
  Future<void> deleteAccount() async {
    final strings = _strings;
    final toasts = ToastHost.of(_context);
    final group = await _group();
    if (!_context.mounted) return;
    if (group == null) return _deleteFailed(toasts, strings);
    final me = _ref.read(currentPersonProvider)?.id;
    final owner = group.ownerId == me;
    final soleOwner = owner && group.members.every((m) => m.id == me);
    if (owner && !soleOwner) return _ownerFirst(group);
    final deleting = _ref.read(deleteAccountFlowProvider);
    final signOut = _ref.read(signOutFlowProvider);
    final outcome = await showAppConfirmSheet<_Deleted>(
      _context,
      title: strings.settingsDeleteTitle,
      message: soleOwner
          ? strings.settingsDeleteBodySoleOwner(group.name)
          : strings.settingsDeleteBody(group.name),
      confirmLabel: strings.settingsDeleteConfirm,
      cancelLabel: strings.settingsCancel,
      confirmTone: AppButtonTone.danger,
      workingLabel: strings.settingsDeleting,
      stayOpen: (deleted) => deleted == _Deleted.appleClosed,
      notice: const AccountChargingNotice(),
      onConfirm: () async {
        try {
          await deleting.run(
            groupPhotoPath: soleOwner ? group.photoPath : null,
          );
          return _Deleted.done;
        } on SettingsFailure catch (failure) {
          return switch (failure.kind) {
            SettingsFailureKind.ownerMustTransfer => _Deleted.owner,
            SettingsFailureKind.appleCancelled => _Deleted.appleClosed,
            _ => _Deleted.failed,
          };
        }
      },
    );
    switch (outcome) {
      // The sheet was closed, after Apple's was too, perhaps.
      case null || _Deleted.appleClosed:
        return;
      case _Deleted.done:
        // The server took this phone's token with the account.
        await _runSignOut(signOut, toasts, strings, forgetDevice: false);
      case _Deleted.owner:
        if (_context.mounted) await _ownerFirst(group);
      case _Deleted.failed:
        _deleteFailed(toasts, strings);
    }
  }

  /// The person's group, read afresh if it isn't in hand, or null when it
  /// can't be read.
  Future<CrewGroup?> _group() async {
    final groupId = _ref.read(currentGroupIdProvider);
    if (groupId == null) return null;
    try {
      return await _ref.read(crewGroupProvider(groupId).future);
    } catch (_) {
      return null;
    }
  }

  /// "Give The Usuals to someone else first", with a way to Group
  /// settings over Settings, so its back returns here (no board; Sprint 11).
  Future<void> _ownerFirst(CrewGroup group) async {
    final strings = _strings;
    final router = GoRouter.of(_context);
    final tab = tabOfPage(_context);
    final open = await showAppConfirmSheet<bool>(
      _context,
      title: strings.settingsOwnerTitle(group.name),
      message: strings.settingsOwnerBody(group.name),
      confirmLabel: strings.settingsOwnerConfirm,
      cancelLabel: strings.settingsCancel,
      onConfirm: () async => true,
    );
    if (open == true) {
      router.go(AppRoutes.groupSettingsOverSettingsOn(tab.path));
    }
  }

  void _deleteFailed(ToastController toasts, AppLocalizations strings) {
    toasts.show(
      AppToastMessage.problem(
        strings.settingsDeleteFailed,
        onRetry: () {
          if (_context.mounted) deleteAccount();
        },
      ),
    );
  }

  /// Signs out; when that fails a problem toast says so, and its Retry
  /// tries again the same way, as often as it takes.
  static Future<void> _runSignOut(
    SignOutFlow flow,
    ToastController toasts,
    AppLocalizations strings, {
    bool forgetDevice = true,
  }) async {
    try {
      await flow.run(forgetDevice: forgetDevice);
    } catch (_) {
      toasts.show(
        AppToastMessage.problem(
          strings.settingsSignOutFailed,
          onRetry: () =>
              _runSignOut(flow, toasts, strings, forgetDevice: forgetDevice),
        ),
      );
    }
  }
}
