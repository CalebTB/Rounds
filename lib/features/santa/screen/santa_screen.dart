import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/time_zone_provider.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/setup/setup_gate.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../one_offs/event_crew.dart';
import '../../event/event_tab.dart';
import '../../events/events_failure.dart';
import '../../events/events_providers.dart';
import '../data/santa_failure.dart';
import '../host/santa_draw_stage.dart';
import '../state/santa_answer_controller.dart';
import '../state/santa_providers.dart';
import '../widgets/match_card_controller.dart';
import 'santa_navigation.dart';
import 'santa_page.dart';
import 'santa_people.dart';
import 'santa_skeleton.dart';
import 'santa_words.dart';

/// The Secret Santa screen, pushed inside the tab its event page is in,
/// keeping the tab bar; back names the event (MvpSanta). What it shows is
/// `SantaPage`'s, for the state the Secret Santa is in.
///
/// Your match hides again every time you leave the screen: when it is
/// popped, when another screen covers it, when you switch tabs, and when
/// the app goes to the background or the phone is locked (screen build
/// notes, set 9). When names are drawn while it is open, as on the
/// host's phone, the match card rises in (Motion 24).
///
/// Its first load shows the skeleton after the quiet wait, and a failed
/// one, or one still running after 10 seconds, the error state with Try
/// again (`LoadView`). An event that isn't there, or has Secret Santa
/// switched off, says so and offers the way back instead. Pull down to
/// refresh: what shows stays while it does, and when that fails a toast
/// says so.
class SantaScreen extends ConsumerStatefulWidget {
  const SantaScreen({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<SantaScreen> createState() => _SantaScreenState();
}

class _SantaScreenState extends ConsumerState<SantaScreen> {
  final _matchCard = MatchCardController();
  late final AppLifecycleListener _lifecycle;

  /// Whether this screen is the one showing, as its tickers say: false
  /// while another screen covers it or another tab shows.
  bool _showing = true;

  /// Whether this screen has shown the Secret Santa before its draw, so a
  /// draw that lands now rises in.
  bool _sawOpen = false;
  bool _matchArrives = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onInactive: _matchCard.reset,
      onHide: _matchCard.reset,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final showing = TickerMode.valuesOf(context).enabled;
    if (_showing && !showing) _matchCard.reset();
    _showing = showing;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _matchCard.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final tab = EventTab.of(context);
    final eventId = widget.eventId;
    final groupId = ref.watch(currentGroupIdProvider);
    // Inside a one-off, its people (Sprint 17).
    final oneOffId = ref.watch(currentOneOffIdProvider);
    final crewOf = eventCrewOf(
      eventId: eventId,
      groupId: groupId,
      oneOffId: oneOffId,
    );
    final santa = ref.watch(shownSantaProvider(eventId));
    final event = ref.watch(eventDetailProvider(eventId));
    final crew = crewOf == null ? null : ref.watch(crewOf);
    final zone = ref.watch(phoneTimeZoneProvider);
    final drawPlaying = ref.watch(santaDrawPlayingProvider(eventId));

    final santaFailed = santa.hasError && !santa.hasValue;
    final eventFailed = event.hasError && !event.hasValue;
    final crewFailed = crew != null && crew.hasError && !crew.hasValue;
    final failed = santaFailed || eventFailed || crewFailed;
    final title = event.value?.event.title;

    return AppScreen(
      topBar: AppTopBar.pushed(
        parentTitle: title ?? tab.title(strings),
        onBack: () => _back(tab),
      ),
      body: LoadView(
        hasContent:
            santa.hasValue && event.hasValue && (crew?.hasValue ?? false),
        failed: failed,
        // Once something failed, only its own retry counts as working.
        working: failed
            ? (santaFailed && santa.isLoading) ||
                  (eventFailed && event.isLoading) ||
                  (crewFailed && crew.isLoading)
            : santa.isLoading || event.isLoading || (crew?.isLoading ?? false),
        onRefresh: () => _refresh(groupId, oneOffId),
        content: (context) {
          final detail = santa.requireValue;
          if (SantaPage.opensFor(detail, drawPlaying: drawPlaying)) {
            _sawOpen = true;
          } else if (_sawOpen) {
            _matchArrives = true;
          }
          return SantaPage(
            detail: detail,
            drawPlaying: drawPlaying,
            people: SantaPeople(crew!.requireValue),
            line: strings.santaLine(
              detail,
              event.requireValue.event.datedStart,
              zone,
            ),
            matchCard: _matchCard,
            matchArrives: _matchArrives,
            onOpenWish: () {
              // Hidden before the page slides over it, not after.
              _matchCard.reset();
              openSantaWish(context, tabRoot: tab.root, eventId: eventId);
            },
          );
        },
        loading: (context) => const SantaSkeleton(),
        failure: (context, {required onRetry, required retrying}) {
          final gone = _gone(strings, santa.error, event.error);
          return AppCenteredBody(
            child: gone == null
                ? ErrorState(
                    title: strings.santaLoadFailedTitle,
                    message: strings.santaLoadFailedMessage,
                    retrying: retrying,
                    onRetry: onRetry,
                  )
                : ErrorState.wayBack(
                    title: gone.title,
                    message: gone.message,
                    backLabel: strings.eventNotFoundBack(
                      title ?? tab.title(strings),
                    ),
                    onBack: () => _back(tab),
                  ),
          );
        },
        // Whatever isn't here yet: what failed, or what ran too long.
        onRetry: () {
          if (!santa.hasValue) ref.invalidate(santaDetailProvider(eventId));
          if (!event.hasValue) ref.invalidate(eventDetailProvider(eventId));
          if (!(crew?.hasValue ?? false)) {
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

  /// The words for a Secret Santa that trying again can't bring back: it
  /// is switched off, or the event isn't there for the signed-in person.
  /// Null for anything else.
  static ({String title, String message})? _gone(
    AppLocalizations strings,
    Object? santaError,
    Object? eventError,
  ) {
    if (santaError is SantaFailure && santaError.problem == SantaProblem.off) {
      return (title: strings.santaOffTitle, message: strings.santaOffMessage);
    }
    final notFound =
        (santaError is SantaFailure &&
            santaError.problem == SantaProblem.notFound) ||
        (eventError is EventsFailure &&
            (eventError.problem == EventsProblem.notFound ||
                eventError.problem == EventsProblem.notAMember));
    if (!notFound) return null;
    return (
      title: strings.santaNotFoundTitle,
      message: strings.santaNotFoundMessage,
    );
  }

  /// A pull down: the Secret Santa, its event and the group again,
  /// throwing when any fails, so the toast says so and what shows stays.
  Future<void> _refresh(String? groupId, String? oneOffId) async {
    final eventId = widget.eventId;
    await Future.wait([
      ref.refresh(santaDetailProvider(eventId).future),
      ref.refresh(eventDetailProvider(eventId).future),
      ?refreshEventCrew(
        ref,
        eventId: eventId,
        groupId: groupId,
        oneOffId: oneOffId,
      ),
    ]);
  }

  /// Back to the event page under this one, or to it when nothing is
  /// under it.
  void _back(EventTab tab) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      context.go(AppRoutes.eventOn(tab.root, widget.eventId));
    }
  }
}
