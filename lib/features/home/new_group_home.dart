import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import 'get_started_section.dart';
import 'home_group_card.dart';
import 'new_group_progress.dart';

/// Home for a new group, under the large title (MvpHomeNew,
/// MvpHomeNewJoined): the group's card, then Get started with its two steps
/// and the footnote.
///
/// On the first arrival ([arriving]) the two blocks rise in, the card
/// after [wait] and the steps one `durationStagger` after it (Motion 23;
/// `ArrivalSchedule` says how long, from when the content shows).
class NewGroupHome extends StatelessWidget {
  const NewGroupHome({
    super.key,
    required this.progress,
    required this.arriving,
    this.wait = Duration.zero,
  });

  final NewGroupProgress progress;
  final bool arriving;
  final Duration wait;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        RiseIn(
          after: wait,
          play: arriving,
          child: HomeGroupCard(progress: progress),
        ),
        RiseIn(
          order: 1,
          after: wait,
          play: arriving,
          child: GetStartedSection(progress: progress),
        ),
      ],
    );
  }
}
