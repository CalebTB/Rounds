import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// The `coral` dot that says something here is new or needs you, ringed
/// in the colour of the ground behind it (TabBar and Button previews).
///
/// It is decoration: the control it sits on says the same thing in words.
class NewDot extends StatelessWidget {
  const NewDot({super.key, required this.ring, this.size = AppSpacing.space2});

  /// The ground behind the dot: `surface` on the tab bar, `bg` on the top
  /// bar.
  final Color ring;

  /// Its width and height: `space-2` on the tab bar, larger where a board
  /// draws it so (`ComponentAmounts.inboxNewDot`, `ComponentAmounts.bellDot`).
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.coral,
          shape: BoxShape.circle,
          border: Border.all(
            color: ring,
            width: Hairlines.ring,
            strokeAlign: BorderSide.strokeAlignOutside,
          ),
        ),
      ),
    );
  }
}
