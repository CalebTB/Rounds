import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/connectivity/connectivity_providers.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/state/while_shown.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import '../events/events_failure.dart';
import '../events/events_providers.dart';
import '../events/live_answers.dart';
import '../events/rsvp_response.dart';
import '../nudge/nudge_kind.dart';
import '../nudge/nudge_providers.dart';
import '../one_offs/guests/group_guest_list.dart';
import '../one_offs/guests/guest_link_card.dart';
import '../one_offs/guests/remove_guest_flow.dart';
import '../one_offs/one_offs_providers.dart';
import 'event_answer_controller.dart';
import 'event_tab.dart';
import 'guest_list.dart';
import 'guests_page.dart';
import 'guests_skeleton.dart';

/// The guest list (MvpGuests), pushed from Who's coming's See all inside
/// the tab the event page is in, keeping the tab bar. Back names the
/// event.
///
/// It reads the same event as its page (`eventDetailProvider`), with your
/// answer as the page shows it, and follows answers live while it shows
/// (`liveEventAnswersProvider`, `WhileShown`). Its first load shows the
/// skeleton after the quiet wait, and a failed one, or one still running
/// after 10 seconds, the error state with Try again (`LoadView`). An event
/// that isn't there, or that the signed-in person can't see, says so and
/// offers the way back. Pull down to refresh: what shows stays while it
/// does, and when that fails a toast says so.
///
/// A cancelled event's list reads the same, under "Who was coming", and
/// leaves out when people were invited (`GuestsPage`).
///
/// The host sees Nudge on each No reply yet row while the event is on:
/// never on a cancelled or past one, and never for a member (screen build
/// notes, set 3). Who they nudged in the last day is read with the list
/// (`nudgedRecentlyProvider`), and read again with it on a pull down.
///
/// A group event with guests (Sprint 17, V2GuestList) reads its people
/// too (`event_people`) and keeps its guests apart; its host gets the
/// invite link card on top and taps a guest to remove them, as on a
/// one-off's Guests tab. Until the people are read the members show.
class GuestsScreen extends ConsumerWidget {
  const GuestsScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final tab = EventTab.of(context);
    final groupId = ref.watch(currentGroupIdProvider);
    final personId = ref.watch(currentPersonProvider)?.id;
    final detail = ref.watch(eventDetailProvider(eventId));
    final crew = groupId == null ? null : ref.watch(crewGroupProvider(groupId));
    final picked = ref.watch(eventAnswerProvider(eventId));
    final zone = ref.watch(phoneTimeZoneProvider);
    final clock = ref.watch(clockProvider);
    final today = PhoneToday.of(clock, zone).day;
    final title = detail.value?.event.title;
    final guestsOn = detail.value?.event.guestsOn ?? false;
    final people = guestsOn ? ref.watch(eventPeopleProvider(eventId)) : null;
    final online = ref.watch(isOnlineProvider).value ?? true;
    final detailFailed = detail.hasError && !detail.hasValue;
    final crewFailed = crew != null && crew.hasError && !crew.hasValue;
    final failed = detailFailed || crewFailed;
    final event = detail.value?.event;
    final NudgeTopic? nudges =
        event != null &&
            event.isHostedBy(personId) &&
            !event.isCancelled &&
            !event.isPastAt(clock.now())
        ? (eventId, NudgeKind.rsvp)
        : null;

    void back() {
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
      } else {
        context.go(tab.root);
      }
    }

    return WhileShown(
      listen: liveEventAnswersProvider(eventId),
      child: AppScreen(
        topBar: AppTopBar.pushed(
          parentTitle: title ?? tab.title(strings),
          onBack: back,
        ),
        body: LoadView(
          hasContent:
              detail.hasValue && (crew?.hasValue ?? false) && personId != null,
          failed: failed,
          // Once something failed, only its own retry counts as working.
          working: failed
              ? (detailFailed && detail.isLoading) ||
                    (crewFailed && crew.isLoading)
              : detail.isLoading || (crew?.isLoading ?? false),
          onRefresh: () {
            if (nudges != null) ref.invalidate(nudgedRecentlyProvider(nudges));
            return Future.wait([
              ref.refresh(eventDetailProvider(eventId).future),
              if (guestsOn) ref.refresh(eventPeopleProvider(eventId).future),
              if (groupId != null)
                ref.refresh(crewGroupProvider(groupId).future),
            ]);
          },
          content: (context) {
            final shown = detail.requireValue;
            final myAnswer = picked == null
                ? shown.answerOf(personId)
                : picked.response;
            final group = crew!.requireValue;
            final members = GuestList.of(
              detail: shown,
              crew: group,
              personId: personId!,
              myAnswer: myAnswer,
              myGuests: myAnswer != RsvpResponse.going
                  ? 0
                  : picked?.guests ?? shown.guestsOf(personId),
              today: today,
              zone: zone,
            );
            final guests = people?.value;
            final hosting = shown.event.isHostedBy(personId);
            return GuestsPage(
              list: guests == null
                  ? members
                  : withLinkGuests(
                      members,
                      people: guests,
                      groupName: group.name,
                      personId: personId,
                      today: today,
                      zone: zone,
                    ),
              top: guestsOn && hosting && !shown.event.isCancelled
                  ? GuestLinkCard(
                      eventId: eventId,
                      title: shown.event.title,
                      online: online,
                    )
                  : null,
              onRemove: guestsOn && hosting && online
                  ? (row) => removeGuest(
                      context,
                      eventId: eventId,
                      eventTitle: shown.event.title,
                      row: row,
                    )
                  : null,
              nudges: nudges,
              onStale: () {
                ref.invalidate(eventDetailProvider(eventId));
                if (guestsOn) ref.invalidate(eventPeopleProvider(eventId));
                if (nudges != null) {
                  ref.invalidate(nudgedRecentlyProvider(nudges));
                }
              },
            );
          },
          loading: (context) => const GuestsSkeleton(),
          failure: (context, {required onRetry, required retrying}) =>
              AppCenteredBody(
                child: _isNotFound(detail.error)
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
