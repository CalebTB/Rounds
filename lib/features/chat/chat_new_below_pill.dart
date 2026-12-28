import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// The pill above the message box (V2ChatNewBelow, Motion 41): an arrow
/// down and [label] in `label`, `on-plum` on `plum`, at least `tap-min`
/// tall, `space-4` either side, `radius-pill` and `shadow-float`. "3 new"
/// when you're scrolled up and messages land; "Back to newest" after a
/// jump to a quote's original. Tapping it calls [onTap].
///
/// It pops in (Pop, `durationFast`, Motion 13 tile 6) when [label] comes,
/// and fades away when it goes to null. With Reduce Motion on it only
/// fades.
class ChatNewBelowPill extends StatelessWidget {
  const ChatNewBelowPill({super.key, required this.label, required this.onTap});

  /// What it says, or null while it doesn't show.
  final String? label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easePop,
    );
    final words = label;
    return KeptSwitcher(
      duration: plan.duration,
      switchInCurve: plan.curve,
      switchOutCurve: AppEasing.easeSettle,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: plan.moves
            ? ScaleTransition(scale: animation, child: child)
            : child,
      ),
      // One pill at a time: the "3 new" pill turning into "4 new" stays.
      child: words == null
          ? null
          : _Pill(key: const ValueKey('pill'), label: words, onTap: onTap),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.plum,
          borderRadius: BorderRadius.circular(AppRadii.radiusPill),
          boxShadow: context.shadows.shadowFloat,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.space2,
              children: [
                AppIcon(
                  AppIcons.arrowDown,
                  color: c.onPlum,
                  size: AppSizes.iconSm,
                ),
                Flexible(
                  child: Text(
                    label,
                    style: AppTextStyles.label.copyWith(color: c.onPlum),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The round arrow over the message box of a chat a search result opened
/// (V2SearchFoundCrew, Motion 77 · A result opens): an arrow down on
/// `surface`, `tap-min` round with `shadow-float`. Tapping it calls
/// [onTap], which takes the chat to its newest messages.
///
/// It pops in (Pop, `durationFast`) when [shown], once the chat is in, and
/// fades away when it isn't. With Reduce Motion on it only fades.
class ChatToNewestButton extends StatelessWidget {
  const ChatToNewestButton({
    super.key,
    required this.shown,
    required this.onTap,
  });

  final bool shown;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easePop,
    );
    return KeptSwitcher(
      duration: plan.duration,
      switchInCurve: plan.curve,
      switchOutCurve: AppEasing.easeSettle,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: plan.moves
            ? ScaleTransition(scale: animation, child: child)
            : child,
      ),
      child: !shown
          ? null
          : Semantics(
              key: const ValueKey('to newest'),
              button: true,
              label: AppLocalizations.of(context).searchToNewest,
              child: Pressable(
                onTap: onTap,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.surface,
                    shape: BoxShape.circle,
                    boxShadow: context.shadows.shadowFloat,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: AppSizes.tapMin,
                      minHeight: AppSizes.tapMin,
                    ),
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: AppIcon(
                        AppIcons.arrowDown,
                        color: c.text,
                        size: SearchAmounts.toNewestIcon,
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
