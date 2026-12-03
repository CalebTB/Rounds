import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/photos/photo_providers.dart';
import '../../core/photos/profile_photo_store.dart';
import 'account_repository.dart';
import 'settings_failure.dart';
import 'settings_providers.dart';

/// Deletes the signed-in person's account, the Delete account sheet's red
/// button (MvpSettingsDelete): first their photo in Storage, which the
/// server function can't reach, then everything else on the server
/// (`delete_account`). Signing out of the phone comes after, in
/// `SignOutFlow`.
///
/// Throws a [SettingsFailure]: `ownerMustTransfer` when the server finds
/// they own the group, `unreachable` when there was no answer. When the
/// photo can't be deleted nothing else is tried, so nothing is removed.
class DeleteAccountFlow {
  DeleteAccountFlow({
    required Future<String?> Function() photoPath,
    required ProfilePhotoStore Function() photos,
    required AccountRepository account,
  }) : _photoPath = photoPath,
       _photos = photos,
       _account = account;

  final Future<String?> Function() _photoPath;

  /// Read only when there is a photo to delete.
  final ProfilePhotoStore Function() _photos;
  final AccountRepository _account;

  Future<void> run() async {
    final path = await _photoStep(_photoPath);
    if (path != null) await _photoStep(() => _photos().delete(path));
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
    photoPath: () async {
      final id = ref.read(currentPersonProvider)?.id;
      if (id == null) return null;
      return (await ref.read(profilePhotoPathsProvider.future))[id];
    },
    photos: () => ref.read(profilePhotoStoreProvider),
    account: ref.watch(accountRepositoryProvider),
  ),
);
