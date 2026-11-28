import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';

/// The group's letter tile, standing in for its photo until there is one:
/// an `avatar-lg` rounded square in `radius-lg` on `lavender`, with the
/// name's first letter in `title-1` (MvpCrew, MvpHomeNew). Decoration: the
/// card says the name.
///
/// At very large text sizes the letter shrinks to fit rather than spill.
class GroupLetterTile extends StatelessWidget {
  const GroupLetterTile({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final letters = name.trim().characters;
    final initial = letters.isEmpty ? '' : letters.first.toUpperCase();
    return ExcludeSemantics(
      child: SizedBox.fromSize(
        size: const Size.square(AppSizes.avatarLg),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.lavender,
            borderRadius: BorderRadius.circular(AppRadii.radiusLg),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                initial,
                style: AppTextStyles.title1.copyWith(color: c.text),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
