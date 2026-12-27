import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../motion/pressable.dart';

/// A button at an `AppMenuRow`'s end with its own tap (V2Where, the × on
/// a recent place): its [icon] in `text-subtle`, in a box at least
/// `tap-min` wide and `row-min` tall. It presses as every tappable thing
/// does (Motion 11).
///
/// [semanticLabel] says what it does, with what to ("Remove Lake house
/// from recent places"). A null [onTap] is the button that can't be
/// tapped now: it stays, so the row keeps its shape, at half opacity
/// (`ComponentAmounts.subtleDisabledOpacity`).
class AppMenuRowButton extends StatelessWidget {
  const AppMenuRowButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  final AppIcons icon;
  final String semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: semanticLabel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSizes.tapMin,
          minHeight: AppSizes.rowMin,
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Opacity(
            opacity: onTap == null ? ComponentAmounts.subtleDisabledOpacity : 1,
            child: AppIcon(
              icon,
              size: MenuAmounts.endButtonIcon,
              color: context.colors.textSubtle,
            ),
          ),
        ),
      ),
    );
  }
}
