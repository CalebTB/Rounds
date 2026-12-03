import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// The faces under Who's coming: yours first while you are going, then
/// everyone else going, up to four and "+N" for the rest, the [guests]
/// they bring among them (Avatar README, Stack), ringed in the card's
/// `surface`. So the faces and the "+N" add up to the going count, as
/// MvpEvent's "J P S M +4" does "8 going".
///
/// Your face joins as Motion 5 · RSVP pick draws it ("You join Who's
/// coming"): it pops in from nothing on `easePop` while its place opens at
/// the front on `easeSettle`, both in `durationFast`, and fades in; the
/// others stay as they are. Answering something else takes it back out
/// the same way. With Reduce Motion on nothing moves or scales: the faces
/// crossfade from before to after in `durationFast`.
///
/// It is decoration for screen readers, which hear the counts beside it.
/// [semanticLabel] is only what `AppAvatarStack` asks for, the counts: it
/// is never heard here, since the faces are left out of the semantics tree
/// so the counts aren't read twice. With nobody going it takes no room;
/// otherwise it keeps `space-3` after it, before the counts.
class ComingFaces extends StatefulWidget {
  const ComingFaces({
    super.key,
    required this.you,
    required this.youreGoing,
    required this.others,
    required this.semanticLabel,
    this.guests = 0,
  });

  /// You, as your face shows; null when you aren't among the members.
  final AvatarPerson? you;
  final bool youreGoing;

  /// Everyone else going, in the order they are shown.
  final List<AvatarPerson> others;
  final String semanticLabel;

  /// The guests everyone going brings, yours included: in the "+N".
  final int guests;

  @override
  State<ComingFaces> createState() => _ComingFacesState();
}

class _ComingFacesState extends State<ComingFaces>
    with TickerProviderStateMixin {
  // Both keep their length with the phone's own Reduce Motion on (decision
  // 24, `ReduceMotion.behavior`).
  late final AnimationController _join = AnimationController(
    vsync: this,
    duration: AppDurations.durationFast,
    animationBehavior: ReduceMotion.behavior,
    value: widget.youreGoing ? 1 : 0,
  );

  /// The Reduce Motion crossfade from [_was] to now.
  late final AnimationController _fade =
      AnimationController(
        vsync: this,
        duration: MotionPlan.fade.duration,
        animationBehavior: ReduceMotion.behavior,
      )..addStatusListener((status) {
        if (status.isCompleted && mounted) setState(() => _was = null);
      });

  /// The faces before the change, kept for the crossfade.
  ({bool youreGoing, List<AvatarPerson> others})? _was;

  @override
  void didUpdateWidget(ComingFaces oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.youreGoing == widget.youreGoing) return;
    if (ReduceMotion.isOn(context)) {
      _was = (youreGoing: oldWidget.youreGoing, others: oldWidget.others);
      _join.value = widget.youreGoing ? 1 : 0;
      _fade.forward(from: 0);
      return;
    }
    _was = null;
    if (widget.youreGoing) {
      _join.forward();
    } else {
      _join.reverse();
    }
  }

  @override
  void dispose() {
    _join.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final was = _was;
    final now = AnimatedBuilder(
      animation: _join,
      builder: (context, _) => _faces(context, _join.value, widget.others),
    );
    return ExcludeSemantics(
      child: was == null
          ? now
          : AnimatedBuilder(
              animation: _fade,
              builder: (context, _) {
                final t = MotionPlan.fade.curve.transform(_fade.value);
                return Stack(
                  alignment: AlignmentDirectional.centerStart,
                  children: [
                    Opacity(
                      opacity: 1 - t,
                      child: _faces(
                        context,
                        was.youreGoing ? 1 : 0,
                        was.others,
                      ),
                    ),
                    Opacity(opacity: t, child: now),
                  ],
                );
              },
            ),
    );
  }

  /// The faces with yours [joined] of the way in: 0 out, 1 in.
  Widget _faces(
    BuildContext context,
    double joined,
    List<AvatarPerson> others,
  ) {
    final ring = context.colors.surface;
    final you = widget.you;
    if (you == null) joined = 0;
    final guests = widget.guests;
    if (joined <= 0 && others.isEmpty && guests == 0) {
      return const SizedBox.shrink();
    }
    final stack = others.isEmpty && guests == 0
        ? null
        : AppAvatarStack(
            people: others,
            faceless: guests,
            semanticLabel: widget.semanticLabel,
            ring: ring,
          );
    const gap = EdgeInsetsDirectional.only(end: AppSpacing.space3);
    if (joined <= 0) return Padding(padding: gap, child: stack);
    const box = AvatarSize.sm;
    // Your place, the stack's overlap in from the next face, as wide as
    // the motion has opened it.
    final share = stack == null
        ? 1.0
        : (box.box - AppAvatarStack.overlapFor(box)) / box.box;
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: share * AppEasing.easeSettle.transform(joined),
          child: Opacity(
            opacity: AppEasing.easeSettle.transform(joined).clamp(0.0, 1.0),
            child: Transform.scale(
              scale: AppEasing.easePop.transform(joined),
              child: AppAvatar(
                name: you!.name,
                color: you.color,
                photo: you.photo,
                personId: you.id,
                ring: ring,
              ),
            ),
          ),
        ),
        ?stack,
      ],
    );
    return Padding(padding: gap, child: row);
  }
}
