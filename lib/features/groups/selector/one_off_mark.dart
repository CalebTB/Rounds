import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// A one-off's mark (Sprint 17): a ticket in `coral-ink` on `coral-tint`,
/// as a group's letter tile is drawn beside it. The pill's `chip-md`
/// circle ([OneOffMark.pill], V2OneOffInside) or a row's `avatar-sm`
/// square in `radius-xs` ([OneOffMark.row], V2CreateWhoSheet,
/// V2SelectorOpen). Decoration: the row or pill says the name.
class OneOffMark extends StatelessWidget {
  const OneOffMark.pill({super.key})
    : _box = AppSizes.chipMd,
      _radius = AppRadii.radiusPill,
      _icon = OneOffAmounts.pillTicketIcon;

  const OneOffMark.row({super.key})
    : _box = AppSizes.avatarSm,
      _radius = AppRadii.radiusXs,
      _icon = AppSizes.iconSm;

  final double _box;
  final double _radius;
  final double _icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: SizedBox.fromSize(
        size: Size.square(_box),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.coralTint,
            borderRadius: BorderRadius.circular(_radius),
          ),
          child: Center(
            child: AppIcon(AppIcons.ticket, color: c.coralInk, size: _icon),
          ),
        ),
      ),
    );
  }
}
