import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../motion/pressable.dart';
import '../top_bar/top_bar_text_button.dart';

/// The bar above an iPhone wheel, as the phone's own bar above a picker
/// draws it (Sprint 1, decision 31): ‹ and › at the start for the form's
/// previous and next field, Done at the end. An arrow with no field to go
/// to is disabled.
class WheelBar extends StatelessWidget {
  const WheelBar({
    super.key,
    required this.onPrevious,
    required this.onNext,
    required this.onDone,
  });

  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.space2,
        end: AppSpacing.space4,
        top: AppSpacing.space1,
        bottom: AppSpacing.space1,
      ),
      child: Row(
        children: [
          _Arrow(
            towardsStart: true,
            label: strings.wheelPreviousField,
            onTap: onPrevious,
          ),
          _Arrow(
            towardsStart: false,
            label: strings.wheelNextField,
            onTap: onNext,
          ),
          const Spacer(),
          TopBarTextButton.confirm(
            label: strings.monthPickerDone,
            onTap: onDone,
          ),
        ],
      ),
    );
  }
}

/// ‹ or ›: the row chevron, turned to point at the start for ‹, in a tap
/// target. `text`, or `text-subtle` when there is nowhere to go.
class _Arrow extends StatelessWidget {
  const _Arrow({
    required this.towardsStart,
    required this.label,
    required this.onTap,
  });

  final bool towardsStart;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ltr = Directionality.of(context) == TextDirection.ltr;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSizes.tapMin,
          minHeight: AppSizes.tapMin,
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Transform.flip(
            flipX: towardsStart == ltr,
            child: AppIcon(
              AppIcons.chevronForward,
              color: onTap == null ? c.textSubtle : c.text,
            ),
          ),
        ),
      ),
    );
  }
}
