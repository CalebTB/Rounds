import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../motion/pressable.dart';
import 'app_avatar.dart';
import 'avatar_color.dart';

/// One person in a stack. With their [id] and no photo, their profile
/// photo shows once it has loaded (`AppAvatar.personId`).
typedef AvatarPerson = ({
  String name,
  AvatarColor color,
  ImageProvider? photo,
  String? id,
});

/// Up to four avatars overlapping, each ringed in the ground behind them;
/// anyone more is one `fill` circle with "+4" (Avatar README, Stack).
/// [faceless] more, such as the guests someone brings, who have no face of
/// their own, are counted in it too.
///
/// The stack is one target with one label, such as "8 going".
class AppAvatarStack extends StatelessWidget {
  const AppAvatarStack({
    super.key,
    required this.people,
    required this.semanticLabel,
    this.size = AvatarSize.sm,
    this.onTap,
    this.ring,
    this.faceless = 0,
  });

  final List<AvatarPerson> people;

  /// How many more there are with no face to show, for the "+N".
  final int faceless;
  final String semanticLabel;
  final AvatarSize size;
  final VoidCallback? onTap;

  /// The ground behind the stack. Defaults to `surface`.
  final Color? ring;

  /// The most avatars it draws; anyone more is the "+N" circle.
  static const int shown = 4;

  /// How far each avatar of a [size] stack overlaps the one before it: the
  /// README overlaps by space-2, the preview's dense (xs) stack by
  /// space-1.
  static double overlapFor(AvatarSize size) =>
      size == AvatarSize.xs ? AppSpacing.space1 : AppSpacing.space2;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final edge = ring ?? c.surface;
    final more = (people.length > shown ? people.length - shown : 0) + faceless;
    final overlap = overlapFor(size);
    final circles = <Widget>[
      for (final person in people.take(shown))
        AppAvatar(
          name: person.name,
          color: person.color,
          photo: person.photo,
          personId: person.id,
          size: size,
          ring: edge,
        ),
      if (more > 0) _More(count: more, size: size, ring: edge),
    ];
    final stack = ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < circles.length; i++)
            if (i == circles.length - 1)
              circles[i]
            else
              Align(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: (size.box - overlap) / size.box,
                child: circles[i],
              ),
        ],
      ),
    );
    if (onTap == null) return Semantics(label: semanticLabel, child: stack);
    return Pressable(
      onTap: onTap,
      semanticLabel: semanticLabel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
        child: Center(widthFactor: 1, heightFactor: 1, child: stack),
      ),
    );
  }
}

class _More extends StatelessWidget {
  const _More({required this.count, required this.size, required this.ring});

  final int count;
  final AvatarSize size;
  final Color ring;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox.fromSize(
      size: Size.square(size.box),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: c.fill,
          border: Border.all(
            color: ring,
            width: Hairlines.ring,
            strokeAlign: BorderSide.strokeAlignOutside,
          ),
        ),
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
