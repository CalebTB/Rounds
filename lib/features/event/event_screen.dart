import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/calendar/calendar_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/state/while_shown.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import '../events/event.dart';
import '../events/events_failure.dart';
import '../events/events_providers.dart';
import '../events/live_answers.dart';
import '../events/rsvp_response.dart';
import '../santa/state/santa_providers.dart';
import 'add_to_calendar_flow.dart';
import 'cancel_event_flow.dart';
import 'event_answer_controller.dart';
import 'event_host_menu.dart';
import 'event_member_menu.dart';
import 'event_page.dart';
import 'event_skeleton.dart';
import 'event_tab.dart';
import 'event_view.dart';
import 'event_when_words.dart';
import 'past_event_page.dart';
import 'past_event_words.dart';

/// Event detail (MvpEvent): the single-scroll page with Who's coming and
/// your RSVP under it, or, once its day is over, the past event's page
/// with who came and Do it again and no More (MvpEventPast; Sprint 5,
/// decision 8), read from the clock as it builds; inside the tab it was
/// opened from, keeping the tab bar. Back names that tab. More opens the host's menu, with Edit event,
/// Add to calendar and Cancel event (Sprint 2, decision 11; MvpEventMenu;
/// Sprint 5), or a member's, with Add to calendar. A cancelled event has
/// no More (MvpEventCancelled). Share invite waits for the invite link.
///
/// While it shows, answers are heard live (`liveEventAnswersProvider`,
/// `WhileShown`): Who's coming's faces and counts follow without a pull
/// down.
///
/// Its first load shows the skeleton after the quiet wait, and a failed
/// one, or one still running after 10 seconds, the error state with Try
/// again (`LoadView`). An event that isn't there, or that the signed-in
/// person can't see, says so and offers the way back instead. Pull down to
/// refresh: what shows stays while it does, and when that fails a toast
/// says so (Sprint 1, decision 12).
///
/// With [opening], as when an event card opens it with Motion 14's
/// container transform, the top bar fades in and the title and details
/// rise in, in order (`EventPage`). Content that lands late rises as soon
/// as it lands.
class EventScreen extends ConsumerStatefulWidget {
  const EventScreen({super.key, required this.eventId, this.opening = false});

  final String eventId;
  final bool opening;

  @override
  ConsumerState<EventScreen> createState() => _EventScreenState();
}

class _EventScreenState extends ConsumerState<EventScreen>
    with SingleTickerProviderStateMixin {
  /// How far the open has run, on the frame clock the motions run on, so
  /// content that lands part way waits only for the rest.
  late final AnimationController _sinceOpened = AnimationController(
    vsync: this,
    duration: AppDurations.durationFast,
    // Timed at its full length with the phone's own Reduce Motion on too
    // (decision 24).
    animationBehavior: ReduceMotion.behavior,
  );

  /// How long the content waits before it rises, fixed when it first
  /// shows: Motion 14 waits `durationFast` for the card's words to fade.
  Duration? _riseAfter;

  @override
  void initState() {
    super.initState();
    if (widget.opening) _sinceOpened.forward();
  }

  @override
  void dispose() {
    _sinceOpened.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final tab = EventTab.of(context);
    final eventId = widget.eventId;
    final groupId = ref.watch(currentGroupIdProvider);
    final personId = ref.watch(currentPersonProvider)?.id;
    final detail = ref.watch(eventDetailProvider(eventId));
    final crew = groupId == null ? null : ref.watch(crewGroupProvider(groupId));
    final picked = ref.watch(eventAnswerProvider(eventId));
    final zone = ref.watch(phoneTimeZoneProvider);
    final now = ref.watch(clockProvider).now();
    final event = detail.value?.event;
    // Over and not cancelled: the past event's page (MvpEventPast).
    final past = event != null && !event.isCancelled && event.isPastAt(now);
    final detailFailed = detail.hasError && !detail.hasValue;
    final crewFailed = crew != null && crew.hasError && !crew.hasValue;
    final failed = detailFailed || crewFailed;

    return WhileShown(
      listen: liveEventAnswersProvider(eventId),
      child: AppScreen(
        topBar: RiseIn(
          order: 1,
          after: AppDurations.durationFast,
          rises: false,
          play: widget.opening,
          child: AppTopBar.pushed(
            parentTitle: tab.title(strings),
            onBack: () => _back(tab),
            actions: [
              if (event != null && !event.isCancelled && !past)
                AppIconButton(
                  icon: AppIcons.more,
                  semanticLabel: strings.eventMoreOptions,
                  onPressed: () => _openMenu(event, personId: personId),
                ),
            ],
          ),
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
          onRefresh: () => _refresh(groupId),
          content: (context) {
            final shown = detail.requireValue;
            final myAnswer = picked == null
                ? shown.answerOf(personId)
                : picked.response;
            final view = EventView.of(
              detail: shown,
              crew: crew!.requireValue,
              personId: personId!,
              myAnswer: myAnswer,
              myGuests: myAnswer != RsvpResponse.going
                  ? 0
                  : picked?.guests ?? shown.guestsOf(personId),
            );
            final riseAfter = _riseAfter ??=
                AppDurations.durationFast * (1 - _sinceOpened.value);
            if (past) {
              return PastEventPage(
                view: view,
                line: strings.pastEventLine(
                  view.event,
                  zone,
                  PhoneToday.of(ref.read(clockProvider), zone).day,
                ),
                opening: widget.opening,
                riseAfter: riseAfter,
              );
            }
            return EventPage(
              view: view,
              when: strings.eventWhen(
                view.event.datedStart,
                zone,
                twentyFourHour: MediaQuery.alwaysUse24HourFormatOf(context),
              ),
              opening: widget.opening,
              riseAfter: riseAfter,
            );
          },
          loading: (context) => const EventSkeleton(),
          failure: (context, {required onRetry, required retrying}) =>
              AppCenteredBody(
                child: _isNotFound(detail.error)
                    ? ErrorState.wayBack(
                        title: strings.eventNotFoundTitle,
                        message: strings.eventNotFoundMessage,
                        backLabel: strings.eventNotFoundBack(
                          tab.title(strings),
                        ),
                        onBack: () => _back(tab),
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

  /// A pull down: the event and the group again, throwing when either
  /// fails, so the toast says so and what shows stays; and its Secret
  /// Santa, when it has one.
  Future<void> _refresh(String? groupId) async {
    // The Secret Santa card reads its own; it loads again beside the page,
    // and keeps what it shows if that fails.
    if (ref
            .read(eventDetailProvider(widget.eventId))
            .value
            ?.event
            .secretSanta ??
        false) {
      ref.invalidate(santaDetailProvider(widget.eventId));
    }
    await Future.wait([
      ref.refresh(eventDetailProvider(widget.eventId).future),
      if (groupId != null) ref.refresh(crewGroupProvider(groupId).future),
    ]);
  }

  /// Back to the tab: the screen under this one, or the tab's root when
  /// nothing is under it.
  void _back(EventTab tab) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      context.go(tab.root);
    }
  }

  /// The More menu: the host's, or a member's. Edit event opens the
  /// create form filled in, full screen over the tabs; Add to calendar the
  /// phone's own add-event screen; Cancel event asks first, and says so
  /// here once it is cancelled.
  void _openMenu(Event event, {required String? personId}) {
    final strings = AppLocalizations.of(context);
    final router = GoRouter.of(context);
    final toasts = ToastHost.maybeOf(context);
    final zone = ref.read(phoneTimeZoneProvider);
    void addToCalendar() => unawaited(
      addEventToCalendar(
        context,
        calendar: ref.read(calendarAdderProvider),
        event: event,
        zone: zone,
      ),
    );
    if (!event.isHostedBy(personId)) {
      final groupId = ref.read(currentGroupIdProvider);
      final host = groupId == null
          ? null
          : ref.read(crewGroupProvider(groupId)).value?.member(event.creatorId);
      unawaited(
        showEventMemberMenu(
          context,
          title: event.title,
          subtitle: strings.eventMemberMenuLine(
            event.datedStart,
            zone,
            hostName: host?.firstName,
          ),
          onAddToCalendar: addToCalendar,
        ),
      );
      return;
    }
    unawaited(
      showEventHostMenu(
        context,
        title: event.title,
        subtitle: strings.eventMenuLine(event.datedStart, zone),
        onEdit: () => unawaited(router.push(AppRoutes.editEvent(event.id))),
        onAddToCalendar: addToCalendar,
        onCancel: () => unawaited(
          askAndCancelEvent(
            context,
            event: event,
            problemToasts: toasts,
            doneToasts: () => toasts,
          ),
        ),
      ),
    );
  }
}
