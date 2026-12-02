import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// The Money tab when there are costs but nobody owes anybody
/// (MvpMoneySquare): in the totals' place, a `surface` card with
/// `radius-lg` and `space-4` padding, the mint tick on a `mint-tint`
/// circle `date-tile-lg` wide, then "All square" in `title-2` over
/// "Nobody owes anybody." in `callout` and `text-muted`.
///
/// When the last balance clears while the tab shows ([play]), it arrives
/// as Motion 6 draws it: the card unfolds in the totals' place (the
/// screen's `Unfold`), the tick pops in on `easePop` two
/// `durationStagger`s after `durationFast`, and the words rise in one
/// stagger after it (`RiseIn`). Opened already square, it is simply there.
/// With Reduce Motion on nothing pops or rises: the card crossfades in.
class AllSquareCard extends StatelessWidget {
  const AllSquareCard({super.key, required this.play});

  final bool play;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return AppCard(
      kind: AppCardKind.hero,
      child: Row(
        spacing: AppSpacing.space4,
        children: [
          _TickPops(
            play: play,
            child: Semantics(
              image: true,
              label: strings.moneyTabSquareTitle,
              excludeSemantics: true,
              child: SizedBox(
                width: AppSizes.dateTileLg,
                height: AppSizes.dateTileLg,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.mintTint,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: AppIcon(
                      AppIcons.check,
                      size: AppSizes.iconMd,
                      color: c.mintInk,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: RiseIn(
              play: play,
              after: AppDurations.durationFast,
              order: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WidestWordFits(
                    child: Text(
                      strings.moneyTabSquareTitle,
                      style: AppTextStyles.title2.copyWith(color: c.text),
                    ),
                  ),
                  WidestWordFits(
                    child: Text(
                      strings.moneyTabSquareMessage,
                      style: AppTextStyles.callout.copyWith(color: c.textMuted),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The tick's circle popping in from nothing on `easePop` in
/// `durationFast`, after `durationFast` and two `durationStagger`s
/// (Motion 6's `m-pop m-s2`). It is no text, so it may scale.
class _TickPops extends StatefulWidget {
  const _TickPops({required this.play, required this.child});

  final bool play;
  final Widget child;

  @override
  State<_TickPops> createState() => _TickPopsState();
}

class _TickPopsState extends State<_TickPops>
    with SingleTickerProviderStateMixin {
  static final _wait =
      AppDurations.durationFast + AppDurations.durationStagger * 2;

  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: _wait + AppDurations.durationFast,
    animationBehavior: ReduceMotion.behavior,
  );

  late final Animation<double> _scale = _pop.drive(
    CurveTween(
      curve: Interval(
        _wait.inMicroseconds / _pop.duration!.inMicroseconds,
        1,
        curve: AppEasing.easePop,
      ),
    ),
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.play && !ReduceMotion.isOn(context)) {
      _pop.forward();
    } else {
      _pop.value = 1;
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _scale,
    child: widget.child,
    builder: (context, child) => Opacity(
      opacity: _scale.value.clamp(0.0, 1.0),
      child: Transform.scale(scale: _scale.value, child: child),
    ),
  );
}
