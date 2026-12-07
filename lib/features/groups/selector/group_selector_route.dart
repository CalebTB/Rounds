import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'group_selector_menu.dart';

/// The group selector's menu over the whole screen, tab bar included
/// (V2SelectorOpen): the `scrim`, and the menu card `space-1` under the top
/// bar, `space-4` in from each side. A tap on the scrim closes it.
///
/// Motion 18: the menu drops `space-3` from the pill and fades in over
/// `durationBase` on `easeSettle` while the scrim fades in over
/// `durationFast`; it closes with both fading out over `durationFast`.
/// Nothing in it changes size. With Reduce Motion on, it only fades, both
/// ways, over `durationFast`.
class GroupSelectorRoute extends PopupRoute<void> with KeepsMotionLength<void> {
  GroupSelectorRoute({
    required this.anchor,
    required this.reduceMotion,
    required this.scrim,
    required this.menuLabel,
  });

  /// The pill, in global coordinates.
  final Rect anchor;
  final bool reduceMotion;
  final Color scrim;
  final String menuLabel;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => false;

  @override
  String? get barrierLabel => menuLabel;

  @override
  Duration get transitionDuration =>
      reduceMotion ? MotionPlan.fade.duration : AppDurations.durationBase;

  @override
  Duration get reverseTransitionDuration => AppDurations.durationFast;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final padding = MediaQuery.paddingOf(context);
    // Under the top bar: the pill sits in the middle of its `top-bar` row.
    final barBottom = anchor.center.dy + AppSizes.topBar / 2;
    final top =
        (anchor.bottom > barBottom ? anchor.bottom : barBottom) +
        AppSpacing.space1;
    final strings = AppLocalizations.of(context);
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final closing = animation.status == AnimationStatus.reverse;
        final t = animation.value;
        final scrimShown = closing || reduceMotion
            ? t
            : (t *
                      transitionDuration.inMicroseconds /
                      AppDurations.durationFast.inMicroseconds)
                  .clamp(0.0, 1.0);
        final settled = closing || reduceMotion
            ? t
            : AppEasing.easeSettle.transform(t);
        final drop = closing || reduceMotion
            ? 0.0
            : -(1 - settled) * AppSpacing.space3;
        return Stack(
          children: [
            Positioned.fill(
              child: Semantics(
                button: true,
                label: strings.groupSelectorClose,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(context).maybePop(),
                  child: ColoredBox(
                    color: scrim.withValues(alpha: scrim.a * scrimShown),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.space4,
                  top,
                  AppSpacing.space4,
                  padding.bottom + AppSpacing.space4,
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Opacity(
                    opacity: settled,
                    child: Transform.translate(
                      offset: Offset(0, drop),
                      child: Semantics(
                        scopesRoute: true,
                        namesRoute: true,
                        explicitChildNodes: true,
                        label: menuLabel,
                        child: const GroupSelectorMenu(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
