import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../motion/pressable.dart';
import '../new_dot.dart';

/// The round icon button: an `icon-button` circle on `fill` with an
/// `icon-sm` icon, inside a `tap-min` target (Button README, Icon). With
/// [raised] the circle is `raised`, for a button on a `bg` ground, as a
/// stepper's are (MvpCreateRepeatsCustom).
///
/// It always has an accessibility label. With [showDot] it carries the
/// `coral` new-things dot, and the label should say how many are new.
///
/// [iconMotion] and [dotMotion], when given, wrap the icon and the dot for
/// a motion of their own, such as the bell's ring and the dot's pop
/// (Motion 9). The circle stays still.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.showDot = false,
    this.raised = false,
    this.iconMotion,
    this.dotMotion,
  });

  final AppIcons icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final bool showDot;
  final bool raised;
  final Widget Function(Widget icon)? iconMotion;
  final Widget Function(Widget dot)? dotMotion;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final glyph = AppIcon(
      icon,
      size: AppSizes.iconSm,
      color: onPressed == null ? c.textSubtle : c.text,
    );
    final dot = NewDot(ring: c.bg, size: ComponentAmounts.bellDot);
    return Pressable(
      onTap: onPressed,
      semanticLabel: semanticLabel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSizes.tapMin,
          minHeight: AppSizes.tapMin,
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: SizedBox.fromSize(
            size: const Size.square(AppSizes.iconButton),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: raised ? c.raised : c.fill,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Center(child: iconMotion?.call(glyph) ?? glyph),
                if (showDot)
                  PositionedDirectional(
                    top: AppSpacing.space1,
                    end: AppSpacing.space1,
                    child: dotMotion?.call(dot) ?? dot,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
