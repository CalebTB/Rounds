import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../motion/kept_switcher.dart';
import '../motion/kept_tween.dart';
import '../motion/pressable.dart';
import '../motion/reduce_motion.dart';
import '../new_dot.dart';
import 'app_tab_item.dart';

/// One tab: its icon over its `micro` label, `text` and filled when
/// current, `text-subtle` and outlined otherwise. The item's `around` wraps
/// the icon and label alone, not the whole cell, so the tour's clear spot
/// hugs them as the tab stop boards draw it (tour-1 close).
///
/// Becoming current, the filled icon bounces in on `easePop` and the label
/// colour fades in `durationFast` (Motion 9). With Reduce Motion on the two
/// icons crossfade instead.
class TabBarTab extends StatefulWidget {
  const TabBarTab({
    super.key,
    required this.item,
    required this.current,
    required this.onTap,
  });

  final AppTabItem item;
  final bool current;
  final VoidCallback onTap;

  @override
  State<TabBarTab> createState() => _TabBarTabState();
}

class _TabBarTabState extends State<TabBarTab>
    with SingleTickerProviderStateMixin {
  // Motion 9 draws the bounce at 350 ms; the nearest token is durationBase.
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationBase,
    value: 1,
  );

  @override
  void didUpdateWidget(TabBarTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.current && !oldWidget.current && !ReduceMotion.isOn(context)) {
      _bounce.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final item = widget.item;
    final current = widget.current;
    final ink = current ? c.text : c.textSubtle;
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );

    final icon = AppIcon(
      current ? item.currentIcon : item.icon,
      key: ValueKey(current),
      color: ink,
    );
    final Widget shownIcon = plan.moves
        ? ScaleTransition(
            scale: _bounce.drive(
              Tween<double>(
                begin: MotionAmounts.tabIconFrom,
                end: 1,
              ).chain(CurveTween(curve: AppEasing.easePop)),
            ),
            child: icon,
          )
        : KeptSwitcher(
            duration: plan.duration,
            switchInCurve: plan.curve,
            switchOutCurve: plan.curve,
            child: icon,
          );

    return Pressable(
      onTap: widget.onTap,
      semanticLabel: item.semanticLabel ?? item.label,
      child: Semantics(
        selected: current,
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.tabBar),
            child: Center(
              heightFactor: 1,
              child: item.around(
                Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.space1,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        shownIcon,
                        if (item.showDot)
                          PositionedDirectional(
                            top: 0,
                            end: -AppSpacing.space1,
                            child: NewDot(ring: c.surface),
                          ),
                      ],
                    ),
                    KeptTween<TextStyle>(
                      tween: TextStyleTween(
                        end: DefaultTextStyle.of(
                          context,
                        ).style.merge(AppTextStyles.micro.copyWith(color: ink)),
                      ),
                      duration: AppDurations.durationFast,
                      curve: AppEasing.easeSettle,
                      builder: (context, style, label) => DefaultTextStyle(
                        style: style,
                        textAlign: TextAlign.center,
                        child: label!,
                      ),
                      // One word on one line. At the largest text it is
                      // wider than its tab, so it shrinks to fit rather than
                      // break the word.
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(item.label, maxLines: 1, softWrap: false),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
