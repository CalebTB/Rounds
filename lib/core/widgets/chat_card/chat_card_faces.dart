import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../avatar/app_avatar.dart';
import '../avatar/app_avatar_stack.dart';
import '../motion/kept_tween.dart';
import '../motion/reduce_motion.dart';

/// The faces in a live card's row (V2HeadcountCard): up to `facesShown`
/// `avatar-xs` faces, each over the one before by `faceOverlap`, ringed in
/// [ring]. A face that comes after the row first showed drops in (Motion
/// 42, "A face pops into its row": from nothing on `easePop` in
/// `durationFast`); with Reduce Motion on it fades in instead.
class ChatCardFaces extends StatefulWidget {
  const ChatCardFaces({super.key, required this.people, required this.ring});

  final List<AvatarPerson> people;
  final Color ring;

  @override
  State<ChatCardFaces> createState() => _ChatCardFacesState();
}

class _ChatCardFacesState extends State<ChatCardFaces> {
  /// The faces there when the row first showed, and every one since.
  late final Set<Object> _seen = {for (final p in widget.people) _key(p)};

  /// The faces dropping in now.
  final _arriving = <Object>{};

  static Object _key(AvatarPerson person) => person.id ?? person.name;

  @override
  void didUpdateWidget(ChatCardFaces oldWidget) {
    super.didUpdateWidget(oldWidget);
    for (final person in widget.people) {
      if (_seen.add(_key(person))) _arriving.add(_key(person));
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = widget.people.take(ChatCardAmounts.facesShown).toList();
    final still = ReduceMotion.isOn(context);
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easePop,
    );
    Widget face(AvatarPerson person) {
      final avatar = AppAvatar(
        name: person.name,
        color: person.color,
        photo: person.photo,
        personId: person.id,
        size: AvatarSize.xs,
        ring: widget.ring,
      );
      if (!_arriving.contains(_key(person))) return avatar;
      return KeptTween<double>(
        key: ValueKey(_key(person)),
        tween: Tween(begin: ChatCardAmounts.facePopFrom, end: 1),
        duration: plan.duration,
        curve: plan.curve,
        builder: (context, t, child) => Opacity(
          opacity: t.clamp(0, 1),
          child: still ? child : Transform.scale(scale: t, child: child),
        ),
        child: avatar,
      );
    }

    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < shown.length; i++)
            if (i == shown.length - 1)
              face(shown[i])
            else
              Align(
                alignment: AlignmentDirectional.centerStart,
                widthFactor:
                    (AvatarSize.xs.box - ChatCardAmounts.faceOverlap) /
                    AvatarSize.xs.box,
                child: face(shown[i]),
              ),
        ],
      ),
    );
  }
}
