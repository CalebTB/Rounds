import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Says the phone doesn't let the app add to its photos, after Save
/// (V2PhotoSaveOff): what to turn on, then Open Settings over a ghost Not
/// now. Open Settings closes the sheet and runs [onSettings].
Future<void> showPhotoSaveOff(
  BuildContext context, {
  required VoidCallback onSettings,
}) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<void>(
    context: context,
    title: strings.photoOpenSaveOffTitle(AppConfig.appName),
    builder: (sheet) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space4,
      children: [
        Text(
          strings.photoOpenSaveOffMessage(AppConfig.appName),
          style: AppTextStyles.callout.copyWith(color: sheet.colors.textMuted),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.space2,
          children: [
            AppButton(
              label: strings.photoOpenSaveOffSettings,
              onPressed: () {
                Navigator.of(sheet).pop();
                onSettings();
              },
            ),
            AppButton(
              label: strings.photoOpenSaveOffNotNow,
              size: AppButtonSize.medium,
              tone: AppButtonTone.ghost,
              onPressed: () => Navigator.of(sheet).pop(),
            ),
          ],
        ),
      ],
    ),
  );
}
