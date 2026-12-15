import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/connectivity/connectivity_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../event/event_tab.dart';
import '../events/events_providers.dart';
import 'auto/auto_nudges_row.dart';
import 'nudge_all_controller.dart';
import 'waiting_failure.dart';
import 'waiting_providers.dart';
import 'who_hasnt_page.dart';

/// Who hasn't (V2NudgeWho; nudges-1, Builds 2 and 3), pushed from the
/// host's "Waiting on 4" in Who's coming inside the tab the event page is
/// in, keeping the tab bar. Back names the event.
///
/// Only the event's host reads it (`event_waiting`); anyone else, or an
/// event that isn't there, gets the way back. Its first load shows the
/// skeleton after the quiet wait, and a failed one the error state with
/// Try again (`LoadView`). Pull down to read it again.
///
/// Nudge all sends at once (`NudgeAllController`) and then reads "Nudged
/// today" (Motion 32). A Nudge all that doesn't go says so in a toast:
///   * pressed today already, as from the chat's event card: the button
///     reads Nudged today, and the toast says so;
///   * nobody waiting any more: the lists are read again, and the toast
///     says so;
///   * no connection: the problem toast, whose Retry sends it again;
///   * anything else: the problem toast, whose Retry reads it again.
class WhoHasntScreen extends ConsumerWidget {
  const WhoHasntScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final tab = EventTab.of(context);
    final title = ref.watch(eventDetailProvider(eventId)).value?.event.title;
    final waiting = ref.watch(eventWaitingProvider(eventId));
    final nudge = ref.watch(nudgeAllProvider(eventId));
    final online = ref.watch(isOnlineProvider).value ?? true;
    final clock = ref.watch(clockProvider);
    final zone = ref.watch(phoneTimeZoneProvider);

    void back() {
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
      } else {
        context.go(tab.root);
      }
    }

    return AppScreen(
      topBar: AppTopBar.pushed(
        parentTitle: title ?? tab.title(strings),
        onBack: back,
      ),
      body: LoadView(
        hasContent: waiting.hasValue,
        failed: waiting.hasError && !waiting.hasValue,
        working: waiting.isLoading,
        onRefresh: () => ref.refresh(eventWaitingProvider(eventId).future),
        content: (context) {
          final shown = waiting.requireValue;
          final sent = nudge.sent;
          final now = clock.now();
          final nudgedToday =
              shown.nudgedAllBy(now) ||
              (sent?.backAt != null && sent!.backAt!.isAfter(now));
          return WhoHasntPage(
            waiting: shown,
            today: PhoneToday.of(clock, zone).day,
            zone: zone,
            nudgedToday: nudgedToday,
            nudgedCount: sent?.nudged ?? shown.nudgedCount,
            sending: nudge.sending,
            ticked: sent?.backAt != null,
            onNudgeAll: online
                ? () => unawaited(_nudgeAll(context, ref))
                : null,
            // Part C's row, once the event's title, which its sheet names,
            // is read.
            autoRow: title == null
                ? null
                : AutoNudgesRow(eventId: eventId, eventTitle: title),
          );
        },
        loading: (context) => Padding(
          padding: const EdgeInsets.all(AppSpacing.space4),
          child: SkeletonList(
            rows: 4,
            semanticLabel: strings.waitingLoadingLabel,
          ),
        ),
        failure: (context, {required onRetry, required retrying}) =>
            AppCenteredBody(
              child: _isNotFound(waiting.error)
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
        onRetry: () => ref.invalidate(eventWaitingProvider(eventId)),
      ),
    );
  }

  Future<void> _nudgeAll(BuildContext context, WidgetRef ref) async {
    final toasts = ToastHost.maybeOf(context);
    final strings = AppLocalizations.of(context);
    final failure = await ref.read(nudgeAllProvider(eventId).notifier).send();
    if (failure == null) return;
    switch (failure.problem) {
      case WaitingProblem.tooSoon:
        toasts?.show(AppToastMessage.confirm(strings.nudgeAllTooSoon));
      case WaitingProblem.nothingToNudge:
        toasts?.show(AppToastMessage.confirm(strings.nudgeAllNobody));
      case WaitingProblem.unreachable:
        toasts?.show(
          AppToastMessage.problem(
            strings.nudgeAllFailed,
            onRetry: () {
              if (context.mounted) unawaited(_nudgeAll(context, ref));
            },
          ),
        );
      case WaitingProblem.notFound || WaitingProblem.refused:
        toasts?.show(
          AppToastMessage.problem(
            strings.nudgeAllOutOfDate,
            onRetry: () {
              if (context.mounted) {
                ref.invalidate(eventWaitingProvider(eventId));
              }
            },
          ),
        );
    }
  }

  /// No such event, or one the signed-in person doesn't host: trying again
  /// can't help.
  static bool _isNotFound(Object? error) =>
      error is WaitingFailure &&
      (error.problem == WaitingProblem.notFound ||
          error.problem == WaitingProblem.refused);
}
