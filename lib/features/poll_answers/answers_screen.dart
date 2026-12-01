import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import '../event/event_tab.dart';
import '../events/events_failure.dart';
import '../events/events_providers.dart';
import 'answers_page.dart';
import 'answers_skeleton.dart';
import 'answers_table.dart';
import 'read_again_when_shown.dart';

/// Everyone's answers (MvpPollGrid, MvpPollGridFive), pushed from a date
/// poll's See everyone's answers inside the tab its page is in, keeping
/// the tab bar. Back names the event.
///
/// It reads the same event as the poll's page (`eventDetailProvider`),
/// with its days and votes, and the group's active members
/// (`crewGroupProvider`): only they are shown and counted. Votes aren't
/// live (Sprint 7, decision 12): it reads them again when it shows
/// (`ReadAgainWhenShown`) and on a pull down, keeping what shows while it
/// does; a failed pull down says so in a toast. Its first load shows the
/// skeleton after the quiet wait, and a failed one, or one still running
/// after 10 seconds, the error state with Try again (`LoadView`). An event
/// that isn't there, can't be seen, or was never a poll says so and offers
/// the way back.
///
/// After the pick the votes stay, read-only, so the grid still shows.
class AnswersScreen extends ConsumerWidget {
  const AnswersScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final tab = EventTab.of(context);
    final groupId = ref.watch(currentGroupIdProvider);
    final personId = ref.watch(currentPersonProvider)?.id;
    final detail = ref.watch(eventDetailProvider(eventId));
    final crew = groupId == null ? null : ref.watch(crewGroupProvider(groupId));
    final zone = ref.watch(phoneTimeZoneProvider);
    final today = PhoneToday.of(ref.watch(clockProvider), zone).day;
    final title = detail.value?.event.title;
    final notAPoll = detail.hasValue && detail.requireValue.poll == null;
    final detailFailed = detail.hasError && !detail.hasValue;
    final crewFailed = crew != null && crew.hasError && !crew.hasValue;
    final failed = detailFailed || crewFailed || notAPoll;

    void back() {
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
      } else {
        context.go(tab.root);
      }
    }

    return ReadAgainWhenShown(
      onShown: () {
        // Only what has landed: a first load still running stays as it is.
        final shown = ref.read(eventDetailProvider(eventId));
        if (shown.hasValue && !shown.isLoading) {
          ref.invalidate(eventDetailProvider(eventId));
        }
      },
      child: AppScreen(
        topBar: AppTopBar.pushed(
          parentTitle: title ?? tab.title(strings),
          onBack: back,
        ),
        body: LoadView(
          hasContent:
              detail.hasValue &&
              !notAPoll &&
              (crew?.hasValue ?? false) &&
              personId != null,
          failed: failed,
          // Once something failed, only its own retry counts as working.
          working: failed
              ? (detailFailed && detail.isLoading) ||
                    (crewFailed && crew.isLoading)
              : detail.isLoading || (crew?.isLoading ?? false),
          onRefresh: () => Future.wait([
            ref.refresh(eventDetailProvider(eventId).future),
            if (groupId != null) ref.refresh(crewGroupProvider(groupId).future),
          ]),
          content: (context) => AnswersPage(
            table: AnswersTable.of(
              detail: detail.requireValue,
              crew: crew!.requireValue,
              personId: personId!,
            ),
            today: today,
            zone: zone,
          ),
          loading: (context) => const AnswersSkeleton(),
          failure: (context, {required onRetry, required retrying}) =>
              AppCenteredBody(
                child: notAPoll || _isNotFound(detail.error)
                    ? ErrorState.wayBack(
                        title: strings.eventNotFoundTitle,
                        message: strings.eventNotFoundMessage,
                        backLabel: strings.eventNotFoundBack(
                          title ?? tab.title(strings),
                        ),
                        onBack: back,
                      )
                    : ErrorState(
                        title: strings.eventLoadFailedTitle,
                        message: strings.eventLoadFailedMessage,
                        retrying: retrying,
                        onRetry: onRetry,
                      ),
              ),
          // Whatever isn't here yet: what failed, or what ran too long.
          onRetry: () {
            if (!detail.hasValue) ref.invalidate(eventDetailProvider(eventId));
            if (groupId != null && !(crew?.hasValue ?? false)) {
              ref.invalidate(crewGroupProvider(groupId));
            }
          },
        ),
      ),
    );
  }

  /// No such event, or one the signed-in person can't see: trying again
  /// can't help.
  static bool _isNotFound(Object? error) =>
      error is EventsFailure &&
      (error.problem == EventsProblem.notFound ||
          error.problem == EventsProblem.notAMember);
}
