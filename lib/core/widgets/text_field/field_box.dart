import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../layout/text_and_end.dart';
import '../motion/kept_tween.dart';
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
///
/// [trailing], such as the chevron of a field that opens a sheet (MvpCreate's
/// Where), sits at the end, `space-3` from the words, as the board draws
/// it. Once a word of the label or the value would not fit beside it, at
/// the largest text on a small phone, it goes under them, at the end
/// (`TextAndEnd`), so the word isn't broken.
///
/// [leading], such as a pay link's letter tile (MvpPay's V, $ and Z), sits
/// at the start, `space-3` before the words, in the middle of the box.
class FieldBox extends StatelessWidget {
  const FieldBox({
    super.key,
    required this.label,
    required this.value,
    required this.floated,
    required this.focused,
    required this.hasError,
    required this.enabled,
    this.trailing,
    this.leading,
    this.tall = false,
  });

  final String label;

  /// The value line, under the floated label.
  final Widget value;
  final bool floated;
  final bool focused;
  final bool hasError;
  final bool enabled;
  final Widget? trailing;
  final Widget? leading;

  /// A note's box (MvpSantaIn): at least twice `field-min` tall, `space-3`
  /// above and below, its words at the top.
  final bool tall;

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
    // The ground and the ring change on `KeptTween`s, which keep their
    // length with the phone's own Reduce Motion on (decision 24).
    final words = _withTrailing(
      Stack(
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
    return KeptTween<Color?>(
      tween: ColorTween(end: enabled ? c.surface : c.fill),
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
      child: words,
      builder: (context, ground, words) => KeptTween<Color?>(
        tween: ColorTween(end: ring),
        duration: AppDurations.durationFast,
        curve: AppEasing.easeSettle,
        child: words,
        builder: (context, ringNow, words) => Container(
          constraints: BoxConstraints(
            minHeight: tall ? AppSizes.fieldMin * 2 : AppSizes.fieldMin,
          ),
          alignment: tall
              ? AlignmentDirectional.topStart
              : AlignmentDirectional.centerStart,
          // MvpProfile and MvpGroup pad every field `space-2` top and
          // bottom; MvpSantaIn's note `space-3`.
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.space4,
            vertical: tall ? AppSpacing.space3 : AppSpacing.space2,
          ),
          decoration: BoxDecoration(color: ground, borderRadius: radius),
          foregroundDecoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: ringNow!, width: Hairlines.ring),
          ),
          child: words,
        ),
      ),
    );
  }

  Widget _withTrailing(Widget words) {
    final start = leading;
    final led = start == null
        ? words
        : Row(
            spacing: AppSpacing.space3,
            children: [
              start,
              Expanded(child: words),
            ],
          );
    final end = trailing;
    if (end == null) return led;
    return TextAndEnd(text: led, end: end, endMaxShare: null, underAtEnd: true);
  }
}
