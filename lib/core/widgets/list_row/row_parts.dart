import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';

/// The leading icon of a destination row: an `icon-sm` icon on a `bg`
/// tile with `radius-xs`, as wide as a row avatar (ListRow README).
class AppRowIcon extends StatelessWidget {
  const AppRowIcon(this.icon, {super.key});

  final AppIcons icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox.fromSize(
      size: const Size.square(AppSizes.avatarSm),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.bg,
          borderRadius: BorderRadius.circular(AppRadii.radiusXs),
        ),
        child: Center(
          child: AppIcon(icon, size: AppSizes.iconSm, color: c.text),
        ),
      ),
    );
  }
}

/// A row's trailing value in `text-muted` ("On").
class AppRowValue extends StatelessWidget {
  const AppRowValue(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTextStyles.body.copyWith(color: context.colors.textMuted),
    );
  }
}

/// The chevron at the end of a row that goes somewhere, in `text-subtle`.
class AppRowChevron extends StatelessWidget {
  const AppRowChevron({super.key});

  @override
  Widget build(BuildContext context) {
    return AppIcon(
      AppIcons.chevronForward,
      size: AppSizes.iconSm,
      color: context.colors.textSubtle,
    );
  }
}
