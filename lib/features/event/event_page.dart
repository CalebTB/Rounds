import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'event_details.dart';
import 'event_rsvp.dart';
import 'event_view.dart';
import 'whos_coming_card.dart';

/// The event page's one scroll (MvpEvent): the title in `title-1`, the
/// details, Who's coming, and your RSVP under it. The Bring list, Chat and
/// Costs come with their own sprints.
///
/// With [opening], as when it opens from an event card (Motion 14 · Card
/// to event page, "Title and details rise in, in order"), the title, the
/// details, and Who's coming with the RSVP rise in one after another, a
/// `durationStagger` apart, after [riseAfter] (`RiseIn`). Otherwise, and
/// with Reduce Motion on, it is in place at once.
class EventPage extends StatelessWidget {
  const EventPage({
    super.key,
    required this.view,
    required this.when,
    this.opening = false,
    this.riseAfter = Duration.zero,
  });

  final EventView view;

  /// The day and time line (`EventWhenWords`).
  final String when;
  final bool opening;
  final Duration riseAfter;

  /// The title in `title-1`. A one-word title that is wider than the
  /// screen, as "Friendsgiving" is at the largest text on a small phone,
  /// shrinks to fit on its line rather than break the word, as a one-word
  /// title in the top bar does (Sprint 1, decision 28).
  Widget _title(AppColors c) {
    final title = view.event.title;
    final style = AppTextStyles.title1.copyWith(color: c.text);
    if (title.trim().contains(_space)) return Text(title, style: style);
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(title, maxLines: 1, softWrap: false, style: style),
    );
  }

  static final _space = RegExp(r'\s');

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget rising(int order, Widget child) =>
        RiseIn(order: order, after: riseAfter, play: opening, child: child);
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              rising(
                1,
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.space1,
                    AppSpacing.space2,
                    AppSpacing.space1,
                    AppSpacing.space3,
                  ),
                  child: Semantics(header: true, child: _title(c)),
                ),
              ),
              rising(2, EventDetails(view: view, when: when)),
              rising(
                3,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.space4),
                      child: WhosComingCard(view: view),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.space3),
                      child: EventRsvp(
                        eventId: view.event.id,
                        answer: view.myAnswer,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
