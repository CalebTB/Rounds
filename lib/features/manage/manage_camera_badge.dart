import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// The camera badge on the owner's group mark (MvpManage, MvpManagePhoto):
/// a `chip-md` `coral` circle with the camera in `on-coral`, ringed in
/// `bg` so it stands clear of the mark. The ring draws outside the circle
/// and takes no room. Decoration: the mark is the button, and says what
/// it does.
///
/// The camera (16) and the ring (3px) are the board's own amounts, named
/// in `ComponentAmounts` since no token has them.
class ManageCameraBadge extends StatelessWidget {
  const ManageCameraBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: SizedBox.fromSize(
        size: const Size.square(AppSizes.chipMd),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.coral,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: c.bg,
                spreadRadius: ComponentAmounts.cameraBadgeRing,
              ),
            ],
          ),
          child: Center(
            child: AppIcon(
              AppIcons.camera,
              size: ComponentAmounts.cameraBadgeIcon,
              color: c.onCoral,
            ),
          ),
        ),
      ),
    );
  }
}
