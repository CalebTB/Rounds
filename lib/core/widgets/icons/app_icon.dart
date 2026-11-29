import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'app_icons.dart';

/// One icon from `assets/icons/`, tinted with a theme colour.
///
/// The colour defaults to the text colour around it, as the boards'
/// `currentColor` does. The box is `iconMd` unless a component asks for
/// `iconSm`. Without a [semanticLabel] the icon is decoration and screen
/// readers skip it.
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.icon, {
    super.key,
    this.color,
    this.size = AppSizes.iconMd,
    this.ground,
    this.semanticLabel,
  });

  final AppIcons icon;
  final Color? color;

  /// `AppSizes.iconMd` or `AppSizes.iconSm`, or a `ComponentAmounts` size
  /// where a board draws one smaller.
  final double size;

  /// The colour behind the icon, for icons with a part that lets the
  /// ground show through. Defaults to `surface`.
  final Color? ground;

  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final tint =
        color ??
        DefaultTextStyle.of(context).style.color ??
        context.colors.text;
    final Widget picture;
    if (icon.hasGround) {
      // A colour filter would paint the see-through part over too, so the
      // tint goes in as the SVG's currentColor and the ground is mapped.
      picture = SvgPicture.asset(
        icon.assetPath,
        width: size,
        height: size,
        theme: SvgTheme(currentColor: tint),
        colorMapper: _GroundColor(ground ?? context.colors.surface),
        excludeFromSemantics: true,
      );
    } else {
      picture = SvgPicture.asset(
        icon.assetPath,
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
        excludeFromSemantics: true,
      );
    }
    final label = semanticLabel;
    if (label == null) return picture;
    return Semantics(label: label, image: true, child: picture);
  }
}

/// Paints the part of an icon marked `id="ground"` in the ground colour.
@immutable
class _GroundColor extends ColorMapper {
  const _GroundColor(this.ground);

  final Color ground;

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) => id == 'ground' ? ground : color;

  @override
  bool operator ==(Object other) =>
      other is _GroundColor && other.ground == ground;

  @override
  int get hashCode => ground.hashCode;
}
