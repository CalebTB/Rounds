import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// The group's faces over an empty crew chat (V2CrewChatEmpty): up to
/// five, `avatar-md`, each over the one before it by `space-3` and ringed
/// in `surface`, drifting gently side to side, each the other way from
/// the one beside it (Motion 13 tile 4: "the circles drift gently so the
/// screen never feels dead", 2.6 s each way, on and on).
///
/// They start in their places and drift `CrewChatAmounts.faceDrift` either
/// side on `ease-glide`. With Reduce Motion on they keep still. A picture
/// alone: a screen reader hears the words under it.
class CrewChatFaces extends StatefulWidget {
  const CrewChatFaces({super.key, required this.people});

  /// The faces, in order; only the first five show.
  final List<AvatarPerson> people;

  @override
  State<CrewChatFaces> createState() => _CrewChatFacesState();
}

class _CrewChatFacesState extends State<CrewChatFaces>
    with SingleTickerProviderStateMixin {
  late final _drift = AnimationController(
    vsync: this,
    duration: CrewChatAmounts.driftAcross,
    animationBehavior: ReduceMotion.behavior,
    // From the middle, so the faces start in their places.
    value: 0.5,
  );
  late final _eased = CurvedAnimation(
    parent: _drift,
    curve: AppEasing.easeGlide,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ReduceMotion.isOn(context)) {
      _drift
        ..stop()
        ..value = 0.5;
    } else if (!_drift.isAnimating) {
      _drift.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _eased.dispose();
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final people = widget.people.take(CrewChatAmounts.facesShown).toList();
    const box = AppSizes.avatarMd;
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _eased,
        builder: (context, _) {
          final along = (_eased.value * 2 - 1) * CrewChatAmounts.faceDrift;
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < people.length; i++)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: i == people.length - 1
                      ? 1
                      : (box - CrewChatAmounts.facesOverlap) / box,
                  child: Transform.translate(
                    offset: Offset(i.isEven ? along : -along, 0),
                    child: AppAvatar(
                      name: people[i].name,
                      color: people[i].color,
                      personId: people[i].id,
                      size: AvatarSize.md,
                      ring: c.surface,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
