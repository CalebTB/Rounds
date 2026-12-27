import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// What sits under the picker's list when none of the person's groups has
/// Rounds+ (V2AppIconLocked): a card with the Rounds+ chip, a line on
/// what the pass does here, and See Rounds+.
///
/// [onSeePlus] is null when there is no group to see it for, as in a
/// one-off: the button is left out.
class AppIconLockedCard extends StatelessWidget {
  const AppIconLockedCard({super.key, required this.onSeePlus});

  final VoidCallback? onSeePlus;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final see = onSeePlus;
    return AppCard(
      kind: AppCardKind.section,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space3,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.space2,
            children: [
              const Align(
                alignment: AlignmentDirectional.centerStart,
                child: _PlusChip(),
              ),
              Text(
                strings.appIconLockedBody,
                style: AppTextStyles.footnote.copyWith(color: c.textMuted),
              ),
            ],
          ),
          if (see != null)
            AppButton(
              label: strings.appIconSeePlus,
              size: AppButtonSize.medium,
              onPressed: see,
            ),
        ],
      ),
    );
  }
}

/// "Rounds+" beside a padlock, on `sunny-tint`: what marks a part of the
/// app the pass opens (V2AppIconLocked). It reports and isn't a button.
///
/// The free group's Photos page draws the same chip (photos-1 Part E).
/// The pass's shared locked state (`plus-1` Part C) replaces both.
class _PlusChip extends StatelessWidget {
  const _PlusChip();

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
              AppIcon(
                AppIcons.lock,
                color: c.sunnyInk,
                size: AppIconAmounts.checkIcon,
                ground: c.sunnyTint,
              ),
              Text(
                AppLocalizations.of(context).appIconPlusChip,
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
