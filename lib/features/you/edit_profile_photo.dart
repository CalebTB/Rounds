import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/photos/photo_picker.dart';
import '../../core/photos/photo_providers.dart';
import '../../core/photos/profile_photo_store.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../manage/manage_camera_badge.dart';
import '../manage/photo_choice.dart';
import 'edit_profile_form.dart';
import 'you_avatar.dart';

/// Edit profile's photo control (MvpYouEdit): your `avatar-lg` circle,
/// the photo just picked or your saved one, else your initial, with the
/// camera badge `space-1` past its bottom and end corner.
///
/// A tap opens the phone's own action sheet (Take photo, Choose photo, and
/// Remove photo when there is one), then its camera or photo library.
/// Backing out of either changes nothing. What is picked shows at once and
/// is saved with Save.
class EditProfilePhoto extends ConsumerWidget {
  const EditProfilePhoto({super.key, required this.form, required this.color});

  final EditProfileForm form;
  final AvatarColor color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([form, form.profile.name]),
      builder: (context, _) {
        final picked = form.newPhoto;
        return Pressable(
          onTap: () => unawaited(_change(context, ref)),
          semanticLabel: strings.editProfilePhotoLabel,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              YouAvatar(
                personId: form.personId,
                name: form.profile.name.text,
                color: color,
                photo: picked == null ? null : MemoryImage(picked),
                noPhoto: form.photoRemoved,
              ),
              const PositionedDirectional(
                end: -AppSpacing.space1,
                bottom: -AppSpacing.space1,
                child: ManageCameraBadge(),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _change(BuildContext context, WidgetRef ref) async {
    final choice = await askPhotoChoice(context, hasPhoto: form.hasPhoto);
    switch (choice) {
      case null:
        return;
      case PhotoChoice.remove:
        form.removePhoto();
      case PhotoChoice.take || PhotoChoice.choose:
        final photo = await ref
            .read(photoPickerProvider)
            .pick(
              choice == PhotoChoice.take
                  ? PhotoSource.camera
                  : PhotoSource.library,
              maxSide: profilePhotoMaxSide,
            );
        if (photo != null) form.pickPhoto(photo);
    }
  }
}
