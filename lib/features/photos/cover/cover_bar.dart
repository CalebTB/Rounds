import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// The top bar over an event's cover (V2EventCoverUpcoming): back on the
/// left and More on the right, each a round `icon-button` on `surface`
/// with `shadow-control`, so it reads on any picture, and nothing between.
/// Each sits where the plain bar's More does, so More stays put as the bars
/// change.
class CoverBar extends StatelessWidget {
  const CoverBar({
    super.key,
    required this.parentTitle,
    required this.onBack,
    this.onMore,
  });

  /// The screen back goes to, for a screen reader.
  final String parentTitle;
  final VoidCallback onBack;

  /// What More opens, while the event has it.
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final onMore = this.onMore;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.topBar),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _RoundButton(
                icon: AppIcons.back,
                label: strings.topBarBack(parentTitle),
                onTap: onBack,
              ),
              if (onMore != null)
                _RoundButton(
                  icon: AppIcons.more,
                  label: strings.eventMoreOptions,
                  onTap: onMore,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final AppIcons icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: SizedBox.fromSize(
        size: const Size.square(AppSizes.tapMin),
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface,
              shape: BoxShape.circle,
              boxShadow: context.shadows.shadowControl,
            ),
            child: SizedBox.fromSize(
              size: const Size.square(AppSizes.iconButton),
              child: Center(
                child: AppIcon(icon, size: AppSizes.iconSm, color: c.text),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
