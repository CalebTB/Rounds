import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/layout/text_and_end.dart';
import '../../core/widgets/list_row/row_hairline.dart';
import 'step_row_layout.dart';

/// One of Home's two steps, in the Get started group (MvpHomeNew): the
/// step's circle, its title in `body-strong` with a `footnote` line in
/// `text-muted` under it, and its small button. At least `row-min` tall,
/// with `space-3` above and below and `space-4` at the sides, growing with
/// the text size.
///
/// The button is its own target, `tap-min` tall, reaching into the space
/// above and below the words rather than making the row taller; the row
/// isn't a target. When the button doesn't fit beside the title it goes
/// under the words. When a word of the title or the note would not fit
/// beside the circle, as with a long name at the largest text on a small
/// phone, the circle goes over the words (`TextAndEnd`). The hairline
/// above the row starts where the words start, beside the circle or under
/// it (ListRow README).
class StepRow extends StatelessWidget {
  const StepRow({
    super.key,
    required this.marker,
    required this.title,
    required this.note,
    required this.action,
  });

  /// A `StepMarker`.
  final Widget marker;
  final String title;
  final String note;

  /// A small `AppButton`.
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
      // The space above and below is the layout's, so the button's target
      // can reach into it. `space-4` at the start; the words hold the one
      // at the end, so the hairline runs on to the row's edge.
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: AppSpacing.space4),
        // The circle leads the words, centred on them, and goes over them
        // once their widest word would not fit beside it. The words hold
        // the row's space above and below; the circle takes the same, so
        // over them it sits `space-3` under the row's top.
        child: TextAndEnd(
          endLeads: true,
          endMaxShare: null,
          beside: AppSpacing.space3,
          underGap: 0,
          edge: RowHairline.lineFor(context),
          end: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.space3),
            child: marker,
          ),
          text: Padding(
            padding: const EdgeInsetsDirectional.only(end: AppSpacing.space4),
            child: StepRowLayout(
              title: Text(
                title,
                style: AppTextStyles.bodyStrong.copyWith(color: c.text),
              ),
              note: Text(
                note,
                style: AppTextStyles.footnote.copyWith(color: c.textMuted),
              ),
              action: action,
            ),
          ),
        ),
      ),
    );
  }
}
