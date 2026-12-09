import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/widgets/top_bar/top_bar_text_button.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import '../events/events_providers.dart';
import 'circle.dart';
import 'circle_failure.dart';
import 'circle_page.dart';
import 'circle_skeleton.dart';
import 'circles_providers.dart';

/// A circle (V2Circle), pushed inside the Crew tab from its tile, keeping
/// the tab bar. Its back reads Crew; Edit, on the right, shows only for
/// whoever started it and raises Edit circle.
///
/// It reads the group's circles, its members and its upcoming events, and
/// shows the circle's own (`Event.circleId`). Until all three are in it
/// shows its skeleton; if one fails, the error state with Try again. A
/// circle that isn't among yours any more, deleted or you taken out, shows
/// the way back to Crew. Pull down to refresh.
class CircleScreen extends ConsumerWidget {
  const CircleScreen({super.key, required this.circleId});

  final String circleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final groupId = ref.watch(currentGroupIdProvider);
    final me = ref.watch(currentPersonProvider)?.id;
    final circles = groupId == null
        ? null
        : ref.watch(groupCirclesProvider(groupId));
    final crew = groupId == null ? null : ref.watch(crewGroupProvider(groupId));
    final events = groupId == null
        ? null
        : ref.watch(upcomingEventsProvider(groupId));
    final today = PhoneToday.of(
      ref.watch(clockProvider),
      ref.watch(phoneTimeZoneProvider),
    ).day;
    final zone = ref.watch(phoneTimeZoneProvider);
    final circle = _find(circles?.value);
    final gone =
        (circles != null && circles.hasValue && circle == null) ||
        circles?.error is CircleFailure &&
            (circles!.error! as CircleFailure).problem !=
                CircleProblem.unreachable;
    final reads = [?circles, ?crew, ?events];
    final failed = gone || reads.any((read) => read.hasError);

    void back() {
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
      } else {
        context.go(AppRoutes.crew);
      }
    }

    return AppScreen(
      topBar: AppTopBar.pushed(
        parentTitle: strings.tabCrew,
        onBack: back,
        actions: [
          if (circle != null && circle.isCreator(me))
            TopBarTextButton.confirm(
              label: strings.circleEdit,
              onTap: () =>
                  unawaited(context.push(AppRoutes.editCircle(circleId))),
            ),
        ],
      ),
      body: LoadView(
        hasContent:
            circle != null &&
            reads.length == 3 &&
            reads.every((read) => read.hasValue),
        failed: failed,
        working: !gone && reads.any((read) => read.isLoading),
        onRefresh: groupId == null
            ? null
            : () => Future.wait([
                ref.refresh(groupCirclesProvider(groupId).future),
                ref.refresh(crewGroupProvider(groupId).future),
                ref.refresh(upcomingEventsProvider(groupId).future),
              ]),
        content: (context) => CirclePage(
          circle: circle!,
          group: crew!.requireValue,
          events: [
            for (final summary in events!.requireValue)
              if (summary.event.circleId == circleId) summary,
          ],
          personId: me,
          today: today,
          zone: zone,
          onNewEvent: () =>
              unawaited(context.push(AppRoutes.newEventFor(circleId))),
        ),
        loading: (context) => const CircleSkeleton(),
        failure: (context, {required onRetry, required retrying}) =>
            AppCenteredBody(
              child: gone
                  ? ErrorState.wayBack(
                      title: strings.circleGoneTitle,
                      message: strings.circleGoneMessage,
                      backLabel: strings.circleGoneBack(strings.tabCrew),
                      onBack: back,
                    )
                  : ErrorState(
                      title: strings.circleLoadFailedTitle,
                      message: strings.circleLoadFailedMessage,
                      retrying: retrying,
                      onRetry: onRetry,
                    ),
            ),
        // Whatever isn't here yet: what failed, or what ran too long.
        onRetry: () {
          if (groupId == null) return;
          if (circles == null || !circles.hasValue || circles.hasError) {
            ref.invalidate(groupCirclesProvider(groupId));
          }
          if (crew == null || !crew.hasValue || crew.hasError) {
            ref.invalidate(crewGroupProvider(groupId));
          }
          if (events == null || !events.hasValue || events.hasError) {
            ref.invalidate(upcomingEventsProvider(groupId));
          }
        },
      ),
    );
  }

  Circle? _find(List<Circle>? circles) {
    for (final circle in circles ?? const <Circle>[]) {
      if (circle.id == circleId) return circle;
    }
    return null;
  }
}
