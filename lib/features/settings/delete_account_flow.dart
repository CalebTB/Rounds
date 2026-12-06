import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../crew/crew_providers.dart';
import '../crew/group_photo_store.dart';
import '../../core/auth/apple_revoke.dart';
import '../../core/auth/auth_providers.dart';
import '../../core/photos/photo_providers.dart';
import '../../core/photos/profile_photo_store.dart';
import 'account_repository.dart';
import 'settings_failure.dart';
import 'settings_providers.dart';

/// Deletes the signed-in person's account, the Delete account sheet's red
/// button (MvpSettingsDelete): first, for an account that signs in with
/// Apple, Apple's token is revoked (Sprint 15, App Review 5.1.1(v)); then
/// their photo in Storage, which the server function can't reach; then
/// everything else on the server (`delete_account`). Signing out of the
/// phone comes after, in `SignOutFlow`.
///
/// Revoking asks for Apple's sheet first. Closing it stops the deletion
/// with nothing removed (`appleCancelled`); Apple's token not being
/// revoked, for any other reason, never stops it.
///
/// For a sole owner, whose group goes with the account (Sprint 13,
/// decision 27), the group's photo is deleted from Storage too, before the
/// server function: once the account is gone nobody may delete it. A
/// group photo that can't be deleted is only wasted space, so it never
/// stops the deletion.
///
/// Throws a [SettingsFailure]: `ownerMustTransfer` when the server finds
/// they own the group, `unreachable` when there was no answer,
/// `appleCancelled` when Apple's sheet was closed. When the photo can't be
/// deleted nothing else is tried, so nothing is removed.
class DeleteAccountFlow {
  DeleteAccountFlow({
    required AppleRevoke apple,
    required Future<String?> Function() photoPath,
    required ProfilePhotoStore Function() photos,
    required GroupPhotoStore Function() groupPhotos,
    required AccountRepository account,
  }) : _apple = apple,
       _photoPath = photoPath,
       _photos = photos,
       _groupPhotos = groupPhotos,
       _account = account;

  final AppleRevoke _apple;
  final Future<String?> Function() _photoPath;

  /// Read only when there is a photo to delete.
  final ProfilePhotoStore Function() _photos;

  /// Read only when a sole owner's group has a photo to delete.
  final GroupPhotoStore Function() _groupPhotos;
  final AccountRepository _account;

  /// [groupPhotoPath] is the photo of the group a sole owner deletes with
  /// their account, or null.
  Future<void> run({String? groupPhotoPath}) async {
    final revoke = await _apple.revokeIfApple();
    if (revoke == AppleRevokeOutcome.cancelled) {
      throw const SettingsFailure(SettingsFailureKind.appleCancelled);
    }
    // Revoked, not Apple or failed all go on: a server or Apple failure must
    // never trap someone in an account they want gone (Sprint 15).
    final path = await _photoStep(_photoPath);
    if (path != null) await _photoStep(() => _photos().delete(path));
    if (groupPhotoPath != null) await _groupPhotos().delete(groupPhotoPath);
    await _account.deleteAccount();
  }

  /// A step on the photo, its failure read as Settings'.
  static Future<T> _photoStep<T>(Future<T> Function() step) async {
    try {
      return await step();
    } on ProfilePhotoFailure catch (failure) {
      throw SettingsFailure(switch (failure.problem) {
        ProfilePhotoProblem.unreachable => SettingsFailureKind.unreachable,
        ProfilePhotoProblem.refused => SettingsFailureKind.refused,
      });
    } on SettingsFailure {
      rethrow;
    } catch (_) {
      // The photo paths couldn't be read: no connection, most likely.
      throw const SettingsFailure(SettingsFailureKind.unreachable);
    }
  }
}

/// Settings' one [DeleteAccountFlow], for whoever is signed in.
final deleteAccountFlowProvider = Provider<DeleteAccountFlow>(
  (ref) => DeleteAccountFlow(
    apple: ref.watch(appleRevokeProvider),
    photoPath: () async {
      final id = ref.read(currentPersonProvider)?.id;
      if (id == null) return null;
      return (await ref.read(profilePhotoPathsProvider.future))[id];
    },
    photos: () => ref.read(profilePhotoStoreProvider),
    groupPhotos: () => ref.read(groupPhotoStoreProvider),
    account: ref.watch(accountRepositoryProvider),
  ),
);
