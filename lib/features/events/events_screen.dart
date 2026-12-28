import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/account_button.dart';
import '../../core/config/group_limits_providers.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/state/while_shown.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'events_skeleton.dart';
import 'events_view.dart';
import 'live_answers.dart';
import 'new_event_button.dart';
import 'past_events_view.dart';
import 'upcoming_events_view.dart';
import '../groups/selector/group_selector.dart';
import '../photos/cover/event_covers.dart';
import '../search/search_from.dart';
import '../search/search_glass.dart';

/// The Events tab (MvpEvents, MvpEventsEmpty, MvpEventsPast): "Events"
/// pinned in the top bar with the "+" for a new event and your avatar,
/// the Upcoming | Past switch pinned under it (`AppViewSwitch`), and the
/// view it picks under that, crossfading from one to the other in
/// `durationFast` (SegmentedControl README, "the list under it
/// crossfades"), which is the fast crossfade with Reduce Motion on too.
///
/// Upcoming lists the events still to come under This week and each
/// month (`UpcomingEventsView`); Past the events whose day is over under
/// each month, newest first (`PastEventsView`). A cancelled event stays in
/// either, struck through, with its chip (Sprint 5); no "Picking a day"
/// rows until Sprint 7.
///
/// While the tab shows, answers are heard live, and Upcoming's counts
/// follow without a pull down (`liveGroupAnswersProvider`, `WhileShown`),
/// and so are the events' covers.
///
/// A group with Rounds+ has the magnifying glass before the "+"
/// (V2SearchFromEvents, search-1); a group without it has none and nothing
/// in its place (V2SearchHiddenEvents; `hasSearch`).
class EventsScreen extends ConsumerWidget {
  const EventsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final groupId = ref.watch(currentGroupIdProvider);
    final view = ref.watch(eventsViewProvider);
    final fade = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    final Widget shown = groupId == null
        ? const EventsSkeleton()
        : switch (view) {
            EventsView.upcoming => UpcomingEventsView(
              key: ValueKey((groupId, view)),
              groupId: groupId,
            ),
            EventsView.past => PastEventsView(
              key: ValueKey((groupId, view)),
              groupId: groupId,
            ),
          };
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ContentMargins(
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space3),
            child: AppViewSwitch<EventsView>(
              semanticLabel: strings.eventsViewLabel,
              picked: view,
              onPicked: ref.read(eventsViewProvider.notifier).pick,
              options: [
                AppChoiceOption(
                  value: EventsView.upcoming,
                  label: strings.eventsViewUpcoming,
                ),
                AppChoiceOption(
                  value: EventsView.past,
                  label: strings.eventsViewPast,
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: KeptSwitcher(
            duration: fade.duration,
            switchInCurve: fade.curve,
            switchOutCurve: fade.curve,
            layoutBuilder: (current, previous) =>
                Stack(fit: StackFit.expand, children: [...previous, ?current]),
            child: shown,
          ),
        ),
      ],
    );
    return AppScreen(
      topBar: AppTopBar.tabRoot(
        title: strings.tabEvents,
        actions: [
          if (hasSearch(ref, groupId))
            SearchGlass(groupId: groupId!, from: SearchFrom.events),
          const NewEventButton(),
          const AccountButton(),
        ],
        selector: groupSelectorOf(ref),
      ),
      body: groupId == null
          ? body
          : WhileShown(
              listen: liveGroupAnswersProvider(groupId),
              child: WhileShown(
                listen: liveEventCoversProvider,
                // The glass follows Rounds+ starting and ending (search-1).
                child: WhileShown(
                  listen: liveGroupLimitsProvider(groupId),
                  child: body,
                ),
              ),
            ),
    );
  }
}
