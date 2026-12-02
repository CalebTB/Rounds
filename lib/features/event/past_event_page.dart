import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/event_navigation.dart';
import 'event_view.dart';
import 'past_event_chat.dart';
import 'who_came_card.dart';

/// A past event's page (MvpEventPast), what the event page shows once the
/// event's day is over: the Past chip, the title in `title-1`, its day and
/// place in `callout` and `text-muted`, the went stat, Who came, and Do it
/// again, which opens Create event filled in from it (Sprint 5, decision
/// 11). No RSVP: it can't be answered any more.
///
/// Under the stats, the chat: the board's note that it was cleared, or
/// until then its countdown and the Chat card (`PastEventChat`, Sprint 9).
/// The board's "spent" and "Settled" stats and its costs row are Money's
/// (Sprint 10): they come with their sprint.
///
/// With [opening] the parts rise in after [riseAfter], as the event page's
/// do when a card grows into it (Motion 14, `RiseIn`).
class PastEventPage extends StatelessWidget {
  const PastEventPage({
    super.key,
    required this.view,
    required this.line,
    this.opening = false,
    this.riseAfter = Duration.zero,
  });

  final EventView view;

  /// The day and place line (`PastEventWords.pastEventLine`).
  final String line;
  final bool opening;
  final Duration riseAfter;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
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
                    AppSpacing.space1,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.space2,
                    children: [
                      AppChip(label: strings.pastEventChip, compact: true),
                      Semantics(
                        header: true,
                        child: OneWordFits(
                          view.event.title,
                          style: AppTextStyles.title1.copyWith(color: c.text),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              rising(
                2,
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.space1,
                    0,
                    AppSpacing.space1,
                    AppSpacing.space4,
                  ),
                  child: Text(
                    line,
                    style: AppTextStyles.callout.copyWith(color: c.textMuted),
                  ),
                ),
              ),
              rising(
                3,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _WentStat(count: view.goingCount),
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.space3),
                      child: PastEventChat(event: view.event),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.space3),
                      child: WhoCameCard(view: view),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.space4),
                      child: AppButton(
                        label: strings.pastEventDoItAgain,
                        icon: AppIcons.repeat,
                        tone: AppButtonTone.secondary,
                        onPressed: () => openEventAgain(context, view.event),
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

/// How many went (MvpEventPast's first stat): the number in `title-2`
/// over "went" in `footnote` and `text-muted`, in a standard card a third
/// of the row wide, as the board's grid of three draws it with its other
/// two stats still to come. It grows past its third when its words would
/// break, at a large text size.
class _WentStat extends StatelessWidget {
  const _WentStat({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => Align(
        alignment: AlignmentDirectional.centerStart,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            // One of three, `space-2` apart.
            minWidth: (constraints.maxWidth - AppSpacing.space2 * 2) / 3,
          ),
          child: MergeSemantics(
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    strings.pastEventWentCount(count),
                    style: AppTextStyles.title2.copyWith(color: c.text),
                  ),
                  Text(
                    strings.pastEventWent,
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
