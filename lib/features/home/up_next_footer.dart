import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../crew/crew_group.dart';
import 'up_next_going_line.dart';

/// The bottom of Home's Up next card (MvpHome): who is going, with "8
/// going", and [chip] at the end: your answer's, or Reply. When the chip
/// would crowd who is going, at large text on a small phone, it goes under
/// them, `space-2` below (`TextAndEnd`). While nobody is going there is no
/// footer: the chip sits beside the title and time (Sprint 2, decision 34;
/// `UpNextCardBody`).
class UpNextFooter extends StatelessWidget {
  const UpNextFooter({
    super.key,
    required this.going,
    required this.count,
    required this.chip,
  }) : assert(going.length > 0, 'With nobody going there is no footer');

  /// The group's members going, in the order they answered. Not empty.
  final List<CrewMember> going;

  /// Everyone going, guests included.
  final int count;
  final Widget chip;

  @override
  Widget build(BuildContext context) {
    return TextAndEnd(
      underGap: AppSpacing.space2,
      text: UpNextGoingLine(going: going, count: count),
      end: chip,
    );
  }
}
