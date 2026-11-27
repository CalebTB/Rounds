import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// The `coral` dot that says something here is new or needs you, ringed
/// in the colour of the ground behind it (TabBar and Button previews).
///
/// It is decoration: the control it sits on says the same thing in words.
class NewDot extends StatelessWidget {
  const NewDot({super.key, required this.ring});

  /// The ground behind the dot: `surface` on the tab bar, `bg` on the top
  /// bar.
  final Color ring;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppSpacing.space2,
      height: AppSpacing.space2,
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
