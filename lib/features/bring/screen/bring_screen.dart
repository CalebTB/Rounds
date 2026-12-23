import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/limits_providers.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../event/event_tab.dart';
import '../../events/events_providers.dart';
import '../data/bring_failure.dart';
import '../state/bring_controller.dart';
import '../state/bring_providers.dart';
import '../widgets/bring_faces.dart';
import 'bring_actions.dart';
import 'bring_page.dart';
import 'bring_skeleton.dart';
import '../../one_offs/event_crew.dart';
import '../../../core/setup/setup_gate.dart';

/// An event's bring list, pushed inside the tab its event page is in,
/// keeping the tab bar; back names the event (MvpBring). What it shows is
/// `BringPage`'s.
///
/// Its first load shows the skeleton after the quiet wait, and a failed
/// one, or one still running after 10 seconds, the error state with Try
/// again (`LoadView`). A list switched off, or for an event that was
/// cancelled or isn't there, says so and offers the way back instead.
///
/// Opened over its event's chat from a grey line, its back names the chat
/// (`EventTab.overEventChat`) and [openedFor] glows once (Motion 52).
///
/// Pull down to read it again: what shows stays while it does, and when
/// that fails a toast says so.
class BringScreen extends ConsumerWidget {
  const BringScreen({super.key, required this.eventId, this.openedFor});

  final String eventId;

  /// The id of the thing a grey line opened the list for.
  final String? openedFor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final tab = EventTab.of(context);
    final list = ref.watch(shownBringListProvider(eventId));
    final title = ref.watch(eventDetailProvider(eventId)).value?.event.title;
    final backTitle = tab.isOverEventChat
        ? tab.title(strings)
        : title ?? tab.title(strings);
    final groupId = list.value?.groupId;
    final oneOffId = ref.watch(currentOneOffIdProvider);
    final crewOf = list.value == null
        ? null
        : eventCrewOf(eventId: eventId, groupId: groupId, oneOffId: oneOffId);
    final crew = crewOf == null ? null : ref.watch(crewOf);
    final limits = ref.watch(bringLimitsProvider).value;

    final listFailed = list.hasError && !list.hasValue;
    final crewFailed = crew != null && crew.hasError && !crew.hasValue;
    final failed = listFailed || crewFailed;

    return AppScreen(
      topBar: AppTopBar.pushed(
        parentTitle: backTitle,
        onBack: () => _back(context, tab),
      ),
      body: LoadView(
        hasContent: list.hasValue && (crew?.hasValue ?? false),
        failed: failed,
        // Once something failed, only its own retry counts as working.
        working: failed
            ? (listFailed && list.isLoading) || (crewFailed && crew.isLoading)
            : list.isLoading || (crew?.isLoading ?? true),
        onRefresh: () async {
          await ref.read(bringControllerProvider(eventId).notifier).refresh();
        },
        content: (context) => BringPage(
          list: list.requireValue,
          faces: BringFaces(crew!.requireValue),
          actions: BringActions.of(context, eventId),
          labelMaxLength: limits?.labelMaxLength,
          maxPerEvent: limits?.maxPerEvent,
          openedFor: openedFor,
        ),
        loading: (context) => const BringSkeleton(),
        failure: (context, {required onRetry, required retrying}) {
          final gone = _gone(strings, list.error);
          return AppCenteredBody(
            child: gone == null
                ? ErrorState(
                    title: strings.bringLoadFailedTitle,
                    message: strings.bringLoadFailedMessage,
                    retrying: retrying,
                    onRetry: onRetry,
                  )
                : ErrorState.wayBack(
                    title: gone.title,
                    message: gone.message,
                    backLabel: strings.eventNotFoundBack(backTitle),
                    onBack: () => _back(context, tab),
                  ),
          );
        },
        // Whatever isn't here yet: what failed, or what ran too long.
        onRetry: () {
          if (!list.hasValue) ref.invalidate(bringListProvider(eventId));
          if (crewOf != null && !(crew?.hasValue ?? false)) {
            retryEventCrew(
              ref,
              eventId: eventId,
              groupId: groupId,
              oneOffId: oneOffId,
            );
          }
        },
      ),
    );
  }

  /// The words for a list that trying again can't bring back: switched
  /// off, its event cancelled, or not there for the signed-in person. Null
  /// for anything else.
  static ({String title, String message})? _gone(
    AppLocalizations strings,
    Object? error,
  ) {
    if (error is! BringFailure) return null;
    return switch (error.problem) {
      BringProblem.off => (
        title: strings.bringOffTitle,
        message: strings.bringOffMessage,
      ),
      BringProblem.cancelled => (
        title: strings.bringCancelledTitle,
        message: strings.bringCancelledMessage,
      ),
      BringProblem.notFound => (
        title: strings.bringNotFoundTitle,
        message: strings.bringNotFoundMessage,
      ),
      _ => null,
    };
  }

  /// Back to the event page or the chat under this one, or to it when
  /// nothing is under it.
  void _back(BuildContext context, EventTab tab) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      context.go(
        tab.isOverEventChat ? tab.root : AppRoutes.eventOn(tab.root, eventId),
      );
    }
  }
}
