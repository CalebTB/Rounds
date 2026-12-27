import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import 'app_icon_choice.dart';

/// One app icon's picture, [size] points square with the iPhone's rounded
/// corners (V2AppIconPick, V2SettingsAppIcon). [edged] draws the 1px
/// `border` edge the picker's rows give it, so a light icon holds its
/// shape on `surface`.
///
/// It is the icon as a light Home Screen shows it, in light and dark
/// alike, as the boards draw it. It says nothing to a screen reader: the
/// row names the icon.
class AppIconArt extends StatelessWidget {
  const AppIconArt(
    this.choice, {
    super.key,
    required this.size,
    this.edged = false,
  });

  final AppIconChoice choice;
  final double size;
  final bool edged;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * AppIconAmounts.cornerShare);
    return ExcludeSemantics(
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: edged ? Border.all(color: context.colors.border) : null,
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: SvgPicture.asset(choice.asset, width: size, height: size),
        ),
      ),
    );
  }
}
