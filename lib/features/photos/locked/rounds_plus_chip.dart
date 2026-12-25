import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// "Rounds+" beside a padlock, on `sunny-tint`: what marks a part of the
/// app the pass opens (V2PhotosLocked). A compact chip with a padlock where
/// `AppChip` has its check; it reports and isn't a button.
class RoundsPlusChip extends StatelessWidget {
  const RoundsPlusChip({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.sunnyTint,
        borderRadius: BorderRadius.circular(AppRadii.radiusPill),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.chipSm),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.space1,
            children: [
              AppIcon(AppIcons.lock, color: c.sunnyInk, size: AppSizes.iconSm),
              Text(
                AppLocalizations.of(context).photosLockedChip,
                maxLines: 1,
                softWrap: false,
                style: AppTextStyles.captionStrong.copyWith(color: c.sunnyInk),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
