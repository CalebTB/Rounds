import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Your profile's Continue, pinned under the form and above the home
/// indicator or the keyboard, with the screen's `space-6` side margins
/// (MvpProfile). While the profile saves it shows the loader and "Saving"
/// and ignores taps.
///
/// On a phone with no home indicator, or with the keyboard up, it keeps
/// `space-4` below it.
class ProfileContinueBar extends StatelessWidget {
  const ProfileContinueBar({
    super.key,
    required this.saving,
    required this.onPressed,
  });

  final bool saving;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: AppSpacing.space4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.space6,
          AppSpacing.space4,
          AppSpacing.space6,
          0,
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.contentMax),
            child: AppButton(
              label: strings.profileContinue,
              loadingLabel: strings.profileSaving,
              loading: saving,
              onPressed: onPressed,
            ),
          ),
        ),
      ),
    );
  }
}
