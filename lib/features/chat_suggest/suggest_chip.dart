import 'package:material_ui/material_ui.dart';

import '../../core/theme/chat_suggest_amounts.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// One suggestion under your message (V2ChatSuggest): its icon and words
/// in `label` on `surface`, edged in `lavender`, a pill at least
/// `button-sm` tall. It takes taps from a `tap-min` square without
/// laying out any bigger (`TapSlop`), and presses down as everything
/// tappable does (Motion 11).
class SuggestChip extends StatelessWidget {
  const SuggestChip({
    super.key,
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
    return TapSlop(
      child: Pressable(
        onTap: onTap,
        semanticLabel: label,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: const BorderRadius.all(
              Radius.circular(AppRadii.radiusPill),
            ),
            border: Border.all(color: c.lavender),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.buttonSm),
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                start: AppSpacing.space2,
                end: AppSpacing.space3,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.space1,
                children: [
                  AppIcon(
                    icon,
                    size: ChatSuggestAmounts.chipIcon,
                    color: c.text,
                  ),
                  Flexible(
                    child: ExcludeSemantics(
                      child: Text(
                        label,
                        style: AppTextStyles.label.copyWith(color: c.text),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The × beside the chips (V2ChatSuggest): a `button-sm` circle on `fill`
/// with the × in `text-muted`. Clears every suggestion under the message.
class SuggestNotNow extends StatelessWidget {
  const SuggestNotNow({super.key, required this.label, required this.onTap});

  /// "Not now", for screen readers.
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return TapSlop(
      child: Pressable(
        onTap: onTap,
        semanticLabel: label,
        child: DecoratedBox(
          decoration: BoxDecoration(color: c.fill, shape: BoxShape.circle),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppSizes.buttonSm,
              minHeight: AppSizes.buttonSm,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: AppIcon(
                AppIcons.close,
                size: ChatSuggestAmounts.notNowIcon,
                color: c.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
