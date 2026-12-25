import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// The shape of a friend's birthday card on Home (V2BdayHome,
/// V2BdayHomeLast, V2BdayHomeToday): a `surface` hero card (`radius-lg`,
/// `space-4` inside, `space-3` between its rows). [icon] in [ink] on a
/// [tint] `date-tile-lg` square with `radius-md` corners, `space-3`
/// before [eyebrow] in `overline` and capitals, in [eyebrowInk], over
/// [title] in `title-2`; then [detail], if any; then the main action, a
/// medium `primary` button the card's width, and under it [quiet], if
/// any, a medium `quiet` button: "Open the birthday plan".
///
/// The words are read in order and each button is its own target.
class HomeBirthdayCardFrame extends StatelessWidget {
  const HomeBirthdayCardFrame({
    super.key,
    required this.icon,
    required this.tint,
    required this.ink,
    required this.eyebrow,
    required this.eyebrowInk,
    required this.title,
    required this.action,
    required this.onAction,
    this.actionIcon,
    this.detail,
    this.quiet,
    this.onQuiet,
  });

  final AppIcons icon;
  final Color tint;
  final Color ink;
  final String eyebrow;
  final Color eyebrowInk;
  final String title;
  final Widget? detail;
  final String action;
  final AppIcons? actionIcon;
  final VoidCallback onAction;
  final String? quiet;
  final VoidCallback? onQuiet;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final quietLabel = quiet;
    return AppCard(
      kind: AppCardKind.hero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space3,
        children: [
          Row(
            spacing: AppSpacing.space3,
            children: [
              ExcludeSemantics(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: BorderRadius.circular(AppRadii.radiusMd),
                  ),
                  child: SizedBox(
                    width: AppSizes.dateTileLg,
                    height: AppSizes.dateTileLg,
                    child: Center(
                      child: AppIcon(
                        icon,
                        size: BirthdayPlanAmounts.homeCardIcon,
                        color: ink,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      eyebrow.toUpperCase(),
                      style: AppTextStyles.overline.copyWith(
                        color: eyebrowInk,
                      ),
                    ),
                    Semantics(
                      header: true,
                      child: WidestWordFits(
                        child: Text(
                          title,
                          style: AppTextStyles.title2.copyWith(color: c.text),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          ?detail,
          AppButton(
            label: action,
            icon: actionIcon,
            size: AppButtonSize.medium,
            onPressed: onAction,
          ),
          if (quietLabel != null)
            AppButton(
              label: quietLabel,
              size: AppButtonSize.medium,
              tone: AppButtonTone.quiet,
              onPressed: onQuiet,
            ),
        ],
      ),
    );
  }
}
