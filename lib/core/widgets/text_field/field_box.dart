import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'field_label.dart';

/// The box every field draws (TextField README): `surface`, `radius-md`,
/// at least `field-min` tall, `space-4` at the sides, the 2px ring, and the
/// label inside it. The ring is `fill` at rest, `plum` when [focused] and
/// `danger` with an error, changing in `durationFast`. Disabled, the ground
/// is `fill`.
///
/// [floated] puts the label at the top in `label` with [value] under it;
/// otherwise the label rests in the middle in `body`. The two faces
/// crossfade; the label never changes size. A typed field and a picked
/// field both use it, so they look the same side by side.
class FieldBox extends StatelessWidget {
  const FieldBox({
    super.key,
    required this.label,
    required this.value,
    required this.floated,
    required this.focused,
    required this.hasError,
    required this.enabled,
  });

  final String label;

  /// The value line, under the floated label.
  final Widget value;
  final bool floated;
  final bool focused;
  final bool hasError;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ring = !enabled
        ? c.fill
        : hasError
        ? c.danger
        : focused
        ? c.plum
        : c.fill;
    final radius = BorderRadius.circular(AppRadii.radiusMd);
    final labelInk = c.textSubtle;
    return AnimatedContainer(
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
      constraints: const BoxConstraints(minHeight: AppSizes.fieldMin),
      alignment: AlignmentDirectional.centerStart,
      // MvpProfile and MvpGroup pad every field `space-2` top and bottom.
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space4,
        vertical: AppSpacing.space2,
      ),
      decoration: BoxDecoration(
        color: enabled ? c.surface : c.fill,
        borderRadius: radius,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: ring, width: Hairlines.ring),
      ),
      child: Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              FieldLabelFace(
                text: label,
                style: AppTextStyles.label.copyWith(color: labelInk),
                shown: floated,
                hiddenOffset: const Offset(0, MotionAmounts.fieldLabelTravel),
              ),
              value,
            ],
          ),
          FieldLabelFace(
            text: label,
            style: AppTextStyles.body.copyWith(color: labelInk),
            shown: !floated,
            hiddenOffset: const Offset(0, -MotionAmounts.fieldLabelTravel),
          ),
        ],
      ),
    );
  }
}
