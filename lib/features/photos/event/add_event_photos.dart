import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/photos/photo_providers.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/photo_uploads.dart';

/// Opens Add photos for an event (V2PhotosAdd): the sheet, titled "Add
/// photos" over "To Bonfire night. Everyone in the event sees them.",
/// with Choose from your phone, up to 20 at a time, and Take a photo. It
/// rises and drops as every sheet does (Motion 54, "The add sheet").
///
/// Either closes the sheet and opens the phone's own picker or camera
/// (V2PhotosPicker, V2PhotosCamera). What comes back goes to the upload
/// queue (`photoUploadsProvider`), and [onAdded] is told, so the page
/// can show the new photos at its top. Backing out adds nothing.
Future<void> showAddEventPhotos(
  BuildContext context,
  WidgetRef ref, {
  required String eventId,
  required String eventTitle,
  VoidCallback? onAdded,
}) {
  final strings = AppLocalizations.of(context);
  final picker = ref.read(photoPickerProvider);
  // The app's own queue, which carries on whatever becomes of the page.
  final queue = ref.read(photoUploadsProvider.notifier);

  Future<void> choose() async {
    final photos = await picker.pickSeveral(limit: PhotoAmounts.pickedAtOnce);
    if (photos.isEmpty) return;
    queue.add(eventId, photos);
    onAdded?.call();
  }

  Future<void> take() async {
    final photo = await picker.take();
    if (photo == null) return;
    queue.add(eventId, [photo]);
    onAdded?.call();
  }

  return showAppSheet<void>(
    context: context,
    title: strings.photosEventAddPhotos,
    subtitle: strings.photosEventSheetLine(eventTitle),
    builder: (sheet) => AppSheetActions(
      actions: [
        AppSheetAction(
          label: strings.photosEventChoose,
          detail: strings.photosEventChooseNote(PhotoAmounts.pickedAtOnce),
          icon: AppIcons.photo,
          onTap: () {
            Navigator.of(sheet).pop();
            unawaited(choose());
          },
        ),
        AppSheetAction(
          label: strings.photosEventTake,
          icon: AppIcons.camera,
          onTap: () {
            Navigator.of(sheet).pop();
            unawaited(take());
          },
        ),
      ],
    ),
  );
}
