import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../../photos/person_photo_providers.dart';
import '../motion/pressable.dart';
import 'avatar_circle.dart';
import 'avatar_color.dart';

/// Avatar sizes and the initial's style at each (Avatar README).
enum AvatarSize {
  /// Dense lines.
  xs(AppSizes.avatarXs, AppTextStyles.captionStrong),

  /// Rows and stacks.
  sm(AppSizes.avatarSm, AppTextStyles.label),

  /// Member rows and chat.
  md(AppSizes.avatarMd, AppTextStyles.bodyStrong),

  /// The top of a profile.
  lg(AppSizes.avatarLg, AppTextStyles.title1),

  /// Your avatar among the Home top bar's icon buttons (TopBar preview).
  topBar(AppSizes.iconButton, AppTextStyles.label);

  const AvatarSize(this.box, this.initialStyle);

  final double box;
  final TextStyle initialStyle;
}

/// A person, as a circle with their first initial on their colour, or
/// their photo, centre-cropped (Avatar README).
///
/// The circle is drawn at its size token; at very large text sizes the
/// initial shrinks to fit inside it rather than spill out. With [onTap]
/// the avatar gets a `tap-min` target and the person's name as its label.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required this.name,
    required this.color,
    this.size = AvatarSize.sm,
    this.photo,
    this.personId,
    this.onTap,
    this.ring,
  });

  final String name;
  final AvatarColor color;
  final AvatarSize size;

  /// Replaces the ground and the initial when there is one.
  final ImageProvider? photo;

  /// Whose face this is. Without a [photo], their profile photo shows
  /// once it has loaded, and the initial until then and when there is
  /// none.
  final String? personId;
  final VoidCallback? onTap;

  /// A 2px ring in the colour of the ground behind, for a stack.
  final Color? ring;

  /// The letter an avatar shows for [name]: its first, in capitals.
  static String initialOf(String name) {
    final letters = name.trim().characters;
    return letters.isEmpty ? '' : letters.first.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final given = photo;
    final id = personId;
    // Drawn on its own, outside the app (a component preview), there is
    // nowhere to look a photo up: the initial shows.
    final canLookUp =
        context.findAncestorWidgetOfExactType<UncontrolledProviderScope>() !=
        null;
    final circle = given != null || id == null || !canLookUp
        ? _circle(given)
        : Consumer(
            builder: (context, ref, _) =>
                _circle(ref.watch(personPhotoProvider(id))),
          );
    if (onTap == null) return ExcludeSemantics(child: circle);
    return Pressable(
      onTap: onTap,
      semanticLabel: name,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSizes.tapMin,
          minHeight: AppSizes.tapMin,
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: ExcludeSemantics(child: circle),
        ),
      ),
    );
  }

  Widget _circle(ImageProvider? image) => AvatarCircle(
    initial: initialOf(name),
    color: color,
    box: size.box,
    initialStyle: size.initialStyle,
    photo: image,
    ring: ring,
  );
}
