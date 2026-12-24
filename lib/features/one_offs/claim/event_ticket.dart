import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// The one-off's ticket on `coral-tint` in an `avatar-lg` square of
/// `radius-lg` (V2GuestApp), over the guest link's question and "You're
/// in". Decoration: screen readers skip it.
class EventTicket extends StatelessWidget {
  const EventTicket({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: SizedBox.fromSize(
        size: const Size.square(AppSizes.avatarLg),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.coralTint,
            borderRadius: BorderRadius.circular(AppRadii.radiusLg),
          ),
          child: Center(
            child: AppIcon(
              AppIcons.ticket,
              color: c.coralInk,
              size: AppSizes.iconMd,
            ),
          ),
        ),
      ),
    );
  }
}
