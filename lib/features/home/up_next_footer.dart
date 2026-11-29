import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../crew/crew_group.dart';
import '../events/answer_chip.dart';
import '../events/rsvp_response.dart';
import 'up_next_going_line.dart';

/// The bottom of Home's Up next card (MvpHome): who is going, with "8
/// going", and your answer's chip at the end, or Reply. When the chip
/// would crowd who is going, at large text on a small phone, it goes under
/// them, `space-2` below (`TextAndEnd`). While nobody is going, the chip is
/// there alone, at the end.
class UpNextFooter extends StatelessWidget {
  const UpNextFooter({super.key, required this.going, required this.answer});

  /// The group's members going, in the order they answered.
  final List<CrewMember> going;

  /// Your answer, or null for Reply.
  final RsvpResponse? answer;

  @override
  Widget build(BuildContext context) {
    final chip = AnswerChip(answer: answer, compact: false);
    if (going.isEmpty) {
      return Align(alignment: AlignmentDirectional.centerEnd, child: chip);
    }
    return TextAndEnd(
      underGap: AppSpacing.space2,
      text: UpNextGoingLine(going: going),
      end: chip,
    );
  }
}
