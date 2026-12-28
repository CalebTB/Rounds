import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../crew/crew_group.dart';

/// Everyone in the group, you first, their faces overlapping on the plum:
/// at most seven, then "+3" (V2PlusThanks). They pop in one after another,
/// and the phone taps once, lightly, as the first does (Motion 67). With
/// Reduce Motion on they are there from the start, with the tap.
///
/// Where they don't fit side by side they get smaller together.
class ThanksFaces extends StatefulWidget {
  const ThanksFaces({super.key, required this.group, required this.myId});

  /// Null until it is read: the row keeps its height.
  final CrewGroup? group;
  final String? myId;

  @override
  State<ThanksFaces> createState() => _ThanksFacesState();
}

class _ThanksFacesState extends State<ThanksFaces>
    with SingleTickerProviderStateMixin {
  /// The "+3" is one more.
  static const _most = PlusBuyAmounts.facesMost + 1;

  late final AnimationController _pop = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration:
        AppDurations.durationStagger * (_most - 1) + AppDurations.durationFast,
  );
  Timer? _wait;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (ReduceMotion.isOn(context)) {
      _pop.value = 1;
      unawaited(HapticFeedback.lightImpact());
      return;
    }
    _wait = Timer(PlusBuyTiming.facesAfter, () {
      unawaited(HapticFeedback.lightImpact());
      _pop.forward();
    });
  }

  @override
  void dispose() {
    _wait?.cancel();
    _pop.dispose();
    super.dispose();
  }

  double _at(int place) {
    final run = _pop.duration! * _pop.value;
    final since = run - AppDurations.durationStagger * place;
    final share =
        since.inMicroseconds / AppDurations.durationFast.inMicroseconds;
    return share.clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    final id = widget.myId;
    final me = id == null ? null : group?.member(id);
    final members = [?me, ...?group?.others(me?.id ?? '')];
    final more = math.max(0, members.length - PlusBuyAmounts.facesMost);
    final faces = <Widget>[
      for (final member in members.take(PlusBuyAmounts.facesMost))
        AppAvatar(
          name: member.firstName,
          color: AvatarColor.forPerson(member.id),
          personId: member.id,
          size: AvatarSize.md,
        ),
      if (more > 0) _More(count: more),
    ];
    return Semantics(
      container: true,
      label: group == null
          ? null
          : AppLocalizations.of(context).plusBuyThanksFaces(group.name),
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.avatarMd),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: AnimatedBuilder(
            animation: _pop,
            builder: (context, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (place, face) in faces.indexed)
                  _placed(place, face, last: place == faces.length - 1),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _placed(int place, Widget face, {required bool last}) {
    final at = _at(place);
    final popped = Opacity(
      opacity: at,
      child: Transform.scale(
        scale:
            PlusBuyAmounts.popFrom +
            (1 - PlusBuyAmounts.popFrom) * AppEasing.easePop.transform(at),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: context.colors.plum,
            border: Border.all(
              color: context.colors.plum,
              width: PlusBuyAmounts.faceEdge,
              strokeAlign: BorderSide.strokeAlignOutside,
            ),
          ),
          child: face,
        ),
      ),
    );
    if (last) return popped;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      widthFactor:
          (AppSizes.avatarMd - PlusBuyAmounts.faceLap) / AppSizes.avatarMd,
      child: popped,
    );
  }
}

class _More extends StatelessWidget {
  const _More({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox.fromSize(
      size: const Size.square(AppSizes.avatarMd),
      child: DecoratedBox(
        decoration: BoxDecoration(shape: BoxShape.circle, color: c.fill),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              AppLocalizations.of(context).avatarStackMore(count),
              style: AppTextStyles.captionStrong.copyWith(color: c.text),
            ),
          ),
        ),
      ),
    );
  }
}
