import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/theme/theme.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import '../event/event_tab.dart';
import '../events/events_providers.dart';
import 'poll_pick_card.dart';
import 'poll_pick_controller.dart';
import 'poll_pick_flow.dart';
import 'poll_section_parts.dart';
import 'poll_unanswered_card.dart';
import 'poll_view.dart';
import 'poll_vote_card.dart';
import 'poll_words.dart';

/// A date poll's part of its event page, under the details, until the
/// host picks a day (Sprint 7; one page shows the poll and then the
/// event, as Motion 22 draws it).
///
/// For everyone but the host (MvpPoll): "Which days work for you?", who
/// picks the day, the vote rows, and the line saying how many are left.
///
/// For the host (MvpPollHost): "Pick the day", how many have answered,
/// the days ranked with Pick, then a row with Nudge for each friend who
/// hasn't answered; then the host's own vote rows (Caleb's decision 1:
/// they start as Can on every day and can change any).
///
/// Both end with "See everyone's answers", which opens Everyone's answers
/// in the same tab. Votes aren't live: the page reads them again on a pull
/// down and when it shows again (decision 7).
class PollSection extends ConsumerWidget {
  const PollSection({super.key, required this.view});

  final PollView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final zone = ref.watch(phoneTimeZoneProvider);
    final today = PhoneToday.of(ref.watch(clockProvider), zone).day;
    final eventId = view.event.id;
    final host = view.host;
    final votes = PollVoteCard(view: view, today: today);
    final link = PollAnswersLink(
      label: strings.pollAnswersLink,
      onTap: () => unawaited(
        context.push(AppRoutes.answersOn(EventTab.of(context).root, eventId)),
      ),
    );
    if (!view.hosting) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          PollHeading(
            title: strings.pollVoteHeading,
            line: host == null
                ? strings.pollVoteHostPicksNoHost
                : strings.pollVoteHostPicks(host.firstName),
          ),
          votes,
          PollStatusLine(strings.pollVoteStatus(view)),
          link,
        ],
      );
    }
    final picking = ref.watch(
      pollPickProvider(eventId).select((pick) => pick.sending != null),
    );
    void reload() => ref.invalidate(eventDetailProvider(eventId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        PollHeading(
          title: strings.pollPickHeading,
          line: strings.pollPickAnswered(view.answeredCount, view.memberCount),
        ),
        PollPickCard(
          view: view,
          today: today,
          picking: picking,
          onPick: (day) => unawaited(_pick(context, ref, day)),
        ),
        if (view.unanswered.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space3),
            child: PollUnansweredCard(
              eventId: eventId,
              unanswered: view.unanswered,
              onStale: reload,
            ),
          ),
        PollHeading(
          title: strings.pollVoteHeading,
          line: strings.pollVoteYours,
        ),
        votes,
        link,
      ],
    );
  }

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    PollDayView day,
  ) async {
    final groupId = ref.read(currentGroupIdProvider);
    final crew = groupId == null
        ? null
        : ref.read(crewGroupProvider(groupId)).value;
    await askAndPickDay(
      context,
      view: view,
      day: day,
      members: crew?.members ?? const [],
    );
  }
}
