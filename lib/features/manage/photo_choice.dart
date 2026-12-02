import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// What the group photo's action sheet offers.
enum PhotoChoice { take, choose, remove }

/// Opens the phone's own action sheet for the group photo (set 6 build
/// notes): Take photo, Choose photo, and Remove photo once [hasPhoto],
/// with Cancel apart. No board draws it; its look is the phone's.
///
/// Completes with the choice, or null for Cancel or a tap outside.
Future<PhotoChoice?> askPhotoChoice(
  BuildContext context, {
  required bool hasPhoto,
}) {
  final strings = AppLocalizations.of(context);
  return showPhoneActionSheet<PhotoChoice>(
    context,
    choices: [
      (label: strings.managePhotoTake, value: PhotoChoice.take),
      (label: strings.managePhotoChoose, value: PhotoChoice.choose),
      if (hasPhoto)
        (label: strings.managePhotoRemove, value: PhotoChoice.remove),
    ],
    cancelLabel: strings.topBarCancel,
  );
}
