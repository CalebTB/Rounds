import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import 'answers_slide.dart';

/// One line of the grid: [lead] in the name column, which takes what the
/// day columns leave, then each of [cells] centred in a column [column]
/// wide, `space-2` before it.
///
/// In a grid that slides ([days], with the name column [leadWidth] wide)
/// the cells are as wide as they like, `space-4` after the last, and show
/// from where the slide has come.
///
/// [head] is the days' line: `space-2` under it and no minimum height. The
/// rest are at least `tap-min` tall with `space-1` above and below, and,
/// with [line], the `border` hairline along their top.
class AnswersGridRow extends StatelessWidget {
  const AnswersGridRow({
    super.key,
    required this.lead,
    required this.cells,
    required this.column,
    required this.line,
    required this.head,
    this.days,
    this.leadWidth,
  });

  final Widget lead;
  final List<Widget> cells;
  final double column;
  final bool line;
  final bool head;
  final ViewportOffset? days;
  final double? leadWidth;

  @override
  Widget build(BuildContext context) {
    final across = [
      for (final cell in cells)
        Padding(
          padding: const EdgeInsetsDirectional.only(start: AppSpacing.space2),
          child: SizedBox(
            width: column,
            child: head ? cell : Center(child: cell),
          ),
        ),
    ];
    final slide = days;
    final content = Row(
      children: slide == null
          ? [Expanded(child: lead), ...across]
          : [
              SizedBox(width: leadWidth, child: lead),
              Expanded(
                child: AnswersSlid(
                  days: slide,
                  child: RepaintBoundary(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        end: AppSpacing.space4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: across,
                      ),
                    ),
                  ),
                ),
              ),
            ],
    );
    if (head) {
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.space2),
        child: content,
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        border: line
            ? Border(top: BorderSide(color: context.colors.border))
            : null,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.space1),
          // Heard as one line: the name, then each day's answer.
          child: MergeSemantics(child: content),
        ),
      ),
    );
  }
}
