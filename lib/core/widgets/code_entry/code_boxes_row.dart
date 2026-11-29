import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'code_box.dart';

/// The six code boxes side by side, sharing the width evenly (MvpCode,
/// `repeat(6, minmax(0, 1fr))`), `space-2` apart.
///
/// Where `space-2` gaps would leave a box narrower than a digit, as at the
/// largest text size on a small phone, the gaps close to `space-1`; past
/// that the boxes draw their digits smaller to fit (`CodeBox`). The boxes
/// never take a fixed width.
class CodeBoxesRow extends StatelessWidget {
  const CodeBoxesRow({
    super.key,
    required this.code,
    required this.looks,
    required this.caretAt,
    required this.lookAfter,
  });

  /// The digits typed so far.
  final String code;

  /// Each box's colours, in order.
  final List<CodeBoxLook> looks;

  /// The box the caret blinks in, or null for none.
  final int? caretAt;

  /// How long each box waits before it takes its look.
  final Duration Function(int box) lookAfter;

  static const _count = ComponentAmounts.codeDigits;

  @override
  Widget build(BuildContext context) {
    final widest = _widestDigit(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final room = constraints.maxWidth;
        final roomy =
            !room.isFinite ||
            (room - AppSpacing.space2 * (_count - 1)) / _count >=
                widest.width + Hairlines.ring * 2;
        return Row(
          spacing: roomy ? AppSpacing.space2 : AppSpacing.space1,
          children: [
            for (var i = 0; i < _count; i++)
              Expanded(
                child: CodeBox(
                  digit: i < code.length ? code[i] : '',
                  held: widest.digit,
                  look: looks[i],
                  caret: caretAt == i,
                  lookAfter: lookAfter(i),
                ),
              ),
          ],
        );
      },
    );
  }

  /// The widest of the ten digits in `title-2` at the phone's text size,
  /// and its width.
  static ({String digit, double width}) _widestDigit(BuildContext context) {
    final style = DefaultTextStyle.of(
      context,
    ).style.merge(AppTextStyles.title2);
    var best = (digit: '0', width: 0.0);
    for (var d = 0; d <= 9; d++) {
      final painter = TextPainter(
        text: TextSpan(text: '$d', style: style),
        textScaler: MediaQuery.textScalerOf(context),
        textDirection: Directionality.of(context),
        maxLines: 1,
      )..layout();
      if (painter.width > best.width) {
        best = (digit: '$d', width: painter.width);
      }
      painter.dispose();
    }
    return best;
  }
}
