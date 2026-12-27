import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// An event's title with its status chip on the same line (Caleb, Dec 25,
/// 2026): "Picking a day" on a date poll, Past on a past event. The chip
/// comes `space-3` after the title, in the middle of its first line; a
/// long title wraps beside it.
///
/// Where the title's widest word doesn't fit beside the chip, as at the
/// largest text on a small phone, the chip goes under the title instead,
/// so the title keeps its size (`TextAndEnd`).
class TitleWithChip extends StatelessWidget {
  const TitleWithChip({super.key, required this.title, required this.chip});

  /// The title, in `title-1`.
  final Widget title;
  final Widget chip;

  @override
  Widget build(BuildContext context) {
    const style = AppTextStyles.title1;
    final firstLine =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
    return TextAndEnd(
      text: title,
      end: ConstrainedBox(
        constraints: BoxConstraints(minHeight: firstLine),
        child: Align(widthFactor: 1, heightFactor: 1, child: chip),
      ),
      endMaxShare: null,
      topAligned: true,
      follows: true,
    );
  }
}
