import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// The three photos over the edge of the sheet (V2PlusBuy), the example
/// pictures that come with the app. They fan out from one pile as the
/// screen comes up (Motion 66): the outer two start behind the middle one
/// and turn as they go. With Reduce Motion on they are fanned from the
/// start.
///
/// They say nothing the words don't, so a screen reader skips them. On a
/// narrow phone the three get smaller together.
class BuyPhotoFan extends StatefulWidget {
  const BuyPhotoFan({super.key});

  @override
  State<BuyPhotoFan> createState() => _BuyPhotoFanState();
}

class _BuyPhotoFanState extends State<BuyPhotoFan>
    with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: PlusBuyTiming.fanAfter + AppDurations.durationBase,
  );
  late final Animation<double> _out = _run.drive(
    CurveTween(
      curve: Interval(
        PlusBuyTiming.fanAfter.inMicroseconds / _run.duration!.inMicroseconds,
        1,
        curve: AppEasing.easeSettle,
      ),
    ),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (ReduceMotion.isOn(context)) {
      _run.value = 1;
    } else {
      _run.forward();
    }
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  /// From the middle of the pile to the middle of an outer photo.
  static const double _reach =
      (PlusBuyAmounts.fanMiddle + PlusBuyAmounts.fanOuter) / 2 -
      PlusBuyAmounts.fanLap;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Center(
      heightFactor: 1,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox.fromSize(
          size: const Size(
            _reach * 2 + PlusBuyAmounts.fanOuter,
            PlusBuyAmounts.fanMiddle,
          ),
          child: AnimatedBuilder(
            animation: _out,
            builder: (context, _) {
              final t = _out.value;
              return Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  _Photo(
                    'assets/photos/plus_cabin.jpg',
                    side: PlusBuyAmounts.fanOuter,
                    across: -_reach * t,
                    turns: PlusBuyAmounts.turnLeft * t,
                  ),
                  _Photo(
                    'assets/photos/plus_lake.jpg',
                    side: PlusBuyAmounts.fanOuter,
                    across: _reach * t,
                    turns: PlusBuyAmounts.turnRight * t,
                  ),
                  const _Photo(
                    'assets/photos/plus_friends.jpg',
                    side: PlusBuyAmounts.fanMiddle,
                    across: 0,
                    turns: PlusBuyAmounts.turnMiddle,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}

class _Photo extends StatelessWidget {
  const _Photo(
    this.asset, {
    required this.side,
    required this.across,
    required this.turns,
  });

  final String asset;
  final double side;
  final double across;
  final double turns;

  @override
  Widget build(BuildContext context) => Transform.translate(
    offset: Offset(across, 0),
    child: RotationTransition(
      turns: AlwaysStoppedAnimation(turns),
      child: SizedBox.fromSize(
        size: Size.square(side),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: PlusBuyAmounts.photoPaper,
            borderRadius: BorderRadius.circular(AppRadii.radiusSm),
            boxShadow: context.shadows.shadowFloat,
          ),
          child: Padding(
            padding: const EdgeInsets.all(PlusBuyAmounts.photoEdge),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.radiusXs),
              child: Image.asset(asset, fit: BoxFit.cover),
            ),
          ),
        ),
      ),
    ),
  );
}
