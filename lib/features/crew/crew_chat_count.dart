import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// The crew chat card's count of new messages (V2CrewChatCard: "3"):
/// `caption-strong` in `on-coral` on a `coral` pill at least `chip-sm`
/// each way, `space-2` either side. A screen reader hears "3 new".
///
/// It pops in when messages arrive, and shrinks away when they are read
/// (Motion 13 tile 6, Pop, `durationFast`): its coral ground scales on
/// `ease-pop` while the number fades, since words never change size. A
/// new count crossfades over the last. With Reduce Motion on it only
/// fades. Nothing shows at 0.
class CrewChatCount extends StatelessWidget {
  const CrewChatCount({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easePop,
    );
    return KeptSwitcher(
      duration: plan.duration,
      switchInCurve: plan.curve,
      switchOutCurve: AppEasing.easeSettle,
      transitionBuilder: (child, animation) =>
          _Pop(animation: animation, moves: plan.moves, child: child),
      // One pill while there are new messages; its number crossfades.
      child: count > 0
          ? _Pill(key: const ValueKey('count'), count: count)
          : const SizedBox.shrink(key: ValueKey('none')),
    );
  }
}

/// [child]'s coral ground scaling with [animation] as its number fades.
class _Pop extends StatelessWidget {
  const _Pop({
    required this.animation,
    required this.moves,
    required this.child,
  });

  final Animation<double> animation;
  final bool moves;
  final Widget child;

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: animation,
    child: moves && child is _Pill
        ? _PillScope(scale: animation, child: child)
        : child,
  );
}

/// Hands the ground's scale down to the pill it wraps.
class _PillScope extends InheritedWidget {
  const _PillScope({required this.scale, required super.child});

  final Animation<double> scale;

  static Animation<double>? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PillScope>()?.scale;

  @override
  bool updateShouldNotify(_PillScope oldWidget) => scale != oldWidget.scale;
}

class _Pill extends StatelessWidget {
  const _Pill({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final scale = _PillScope.of(context);
    final ground = DecoratedBox(
      decoration: BoxDecoration(
        color: c.coral,
        borderRadius: BorderRadius.circular(AppRadii.radiusPill),
      ),
    );
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    return Semantics(
      label: AppLocalizations.of(context).chatCardNewLabel(count),
      child: ExcludeSemantics(
        child: Stack(
          children: [
            Positioned.fill(
              child: scale == null
                  ? ground
                  : ScaleTransition(scale: scale, child: ground),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: AppSizes.chipSm,
                minHeight: AppSizes.chipSm,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space2,
                ),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: KeptSwitcher(
                    duration: plan.duration,
                    switchInCurve: plan.curve,
                    switchOutCurve: plan.curve,
                    child: Text(
                      '$count',
                      key: ValueKey(count),
                      style: AppTextStyles.captionStrong.copyWith(
                        color: c.onCoral,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
