import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// The icon that leads Group settings' Leave group row (MvpManage,
/// MvpManageMember): [icon] at `icon-sm` in [ink] on a `bg` tile with
/// `radius-xs`, as wide as a row avatar. `AppRowIcon`'s shape, in the
/// row's own colour: `text-subtle` while the row is turned off, `danger`
/// for a member's Leave. Decoration: the row's words say what it does.
class ManageRowIcon extends StatelessWidget {
  const ManageRowIcon(this.icon, {super.key, required this.ink});

  final AppIcons icon;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.fromSize(
        size: const Size.square(AppSizes.avatarSm),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.colors.bg,
            borderRadius: BorderRadius.circular(AppRadii.radiusXs),
          ),
          child: Center(
            child: AppIcon(icon, size: AppSizes.iconSm, color: ink),
          ),
        ),
      ),
    );
  }
}
