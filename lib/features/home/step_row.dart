import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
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
/// under the words.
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
    return RowHairline(
      hasLeading: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
        // The space above and below is the layout's, so the button's
        // target can reach into it.
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
          child: Row(
            spacing: AppSpacing.space3,
            children: [
              marker,
              Expanded(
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
            ],
          ),
        ),
      ),
    );
  }
}
