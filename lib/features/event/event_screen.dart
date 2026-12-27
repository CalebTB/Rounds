import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/account_button.dart';
import '../../core/auth/auth_providers.dart';
import '../../core/calendar/calendar_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/state/while_shown.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../chat/chat_providers.dart';
import '../chat/chat_room.dart';
import '../crew/crew_group.dart';
import '../events/event.dart';
import '../events/events_failure.dart';
import '../events/events_providers.dart';
import '../events/live_answers.dart';
import '../events/rsvp_response.dart';
import '../money/money_providers.dart';
import '../nudge/nudge_kind.dart';
import '../nudge/nudge_providers.dart';
import '../photos/event/event_pages_layout.dart';
import '../poll/poll_detail.dart';
import '../poll/poll_pick_controller.dart';
import '../poll/poll_shown_again.dart';
import '../poll/poll_view.dart';
import '../poll/poll_vote_controller.dart';
import '../poll/poll_words.dart';
import '../groups/selector/group_selector.dart';
import '../inbox/bell_button.dart';
import '../one_offs/copy_one_off_link.dart';
import '../one_offs/event_crew.dart';
import '../one_offs/guests/link_guest_counts.dart';
import '../one_offs/one_offs_providers.dart';
import '../one_offs/round/make_round_sheet.dart';
import '../one_offs/round/round_people.dart';
import '../one_offs/web_guest_answers.dart';
import '../events/event_navigation.dart';
import '../photos/cover/cover_place.dart';
import '../photos/cover/event_cover_frame.dart';
import '../photos/cover/event_cover_top.dart';
import '../photos/cover/event_covers.dart';
import '../photos/cover/pick_event_cover.dart';
import '../photos/data/photo_reads.dart';
import '../photos/data/photos_pass.dart';
import '../photos/event/add_event_photos.dart';
import '../photos/event/event_pages.dart';
import '../../core/theme/event_pages_amounts.dart';
import '../photos/event/event_pages_bar.dart';
import '../photos/event/event_pages_controller.dart';
import '../photos/event/event_pages_switch.dart';
import '../photos/event/event_photo_adding.dart';
import '../photos/event/event_photos_access.dart';
import '../photos/event/event_photos_page.dart';
import '../santa/state/santa_providers.dart';
import 'add_to_calendar_flow.dart';
import 'cancel_event_flow.dart';
import 'event_answer_controller.dart';
import 'event_copy_invite_link.dart';
import 'event_host_menu.dart';
import 'event_member_menu.dart';
import 'event_page.dart';
import 'event_skeleton.dart';
import 'event_tab.dart';
import 'event_view.dart';
import 'event_when_words.dart';
import 'past_event_page.dart';
import 'past_event_words.dart';
import 'poll_host_menu.dart';

/// Event detail (MvpEvent): the single-scroll page with Who's coming and
/// your RSVP under it, or, once its day is over, the past event's page
/// with who came and Do it again and no More (MvpEventPast; Sprint 5,
/// decision 8), read from the clock as it builds; inside the tab it was
/// opened from, keeping the tab bar. Back names that tab. More opens the host's menu, with Edit event,
/// Add to calendar and Cancel event (Sprint 2, decision 11; MvpEventMenu;
/// Sprint 5), or a member's, with Add to calendar; both with Add expense,
/// which opens Add expense with the event filled in (Sprint 10). A
/// cancelled event has no More (MvpEventCancelled). Share invite waits for
/// the invite link.
///
/// A date poll (Sprint 7) is the same page: its poll part, then, once its
/// host picks a day, the event (`EventPage`). On the host's phone the
/// page turns into the event in place as the pick lands (Motion 22); on
/// any other phone, and with Reduce Motion on, it swaps with the fast
/// crossfade the next time it loads. Votes aren't live: a poll is read
/// again on a pull down and each time the page shows again
/// (`PollShownAgain`, decision 7). The host's More on a poll has Cancel
/// only (`showPollHostMenu`); a member has none.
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
///
/// An event in a group with Rounds+ has two pages, Details and Photos,
/// under one heading and a switch (photos-1; V2EventDetails, V2PhotosAll;
/// `EventPages`, Motion 60): swipe or tap the switch to change page, and a
/// swipe in from the left edge is still Back. Scrolled, the heading folds
/// away and the bar carries the event's name, with a "+" on Photos
/// (`EventPagesBar`). A past event in a group that never had Rounds+ has
/// the two pages too, with Photos offering it; any other event there, and
/// every one-off, looks as it did before (`EventPhotosAccess`). With
/// [onPhotos] it opens on Photos, when it has that page.
///
/// With a cover (photos-2) the picture runs across its top, under the bar
/// and the phone's status bar (V2EventCoverUpcoming, V2EventCover;
/// `EventCoverFrame`, `EventCoverTop`), there from the first frame when the
/// event is known to have one, and opening or folding as one comes or goes.
/// Its host sets it from More, which a past event of theirs has for that.
/// In a group that never had Rounds+ an event with a cover has its Details
/// alone, before and after it (V2FreeEventCover, V2FreePastCover).
///
/// With [asTab] it is a one-off's Event tab (Sprint 17, V2OneOffInside):
/// the group selector and the bell in the top bar in place of back, and
/// More beside the bell while there is one; the event's people are the
/// one-off's (`eventCrewOf`).
class EventScreen extends ConsumerStatefulWidget {
  const EventScreen({
    super.key,
    required this.eventId,
    this.opening = false,
    this.asTab = false,
    this.onPhotos = false,
  });

  final String eventId;
  final bool opening;

  /// Whether it opens on its Photos page rather than its Details
  /// (`AppRoutes.eventPhotosOn`).
  final bool onPhotos;

  /// Whether it is a one-off's Event tab rather than a page pushed in a
  /// tab.
  final bool asTab;

  @override
  ConsumerState<EventScreen> createState() => _EventScreenState();
}

class _EventScreenState extends ConsumerState<EventScreen>
    with TickerProviderStateMixin
    implements CoverPlace {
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

  /// Where the event's two pages stand, once it has two.
  EventPagesController? _pages;

  /// Whether the event has had a cover while it was open: its page keeps
  /// the shape that has one, for the cover to fold out of.
  bool _hadCover = false;

  /// Whether it has shown as the one page an event with no cover and no
  /// Photos page is. A cover from then on opens over it, and nothing rises
  /// in a second time.
  bool _shownPlain = false;

  /// Whether a photo is on its way from full screen to be the cover (Motion
  /// 59): the cover's room is there at once under it, and the bar over the
  /// cover fades in once it has landed.
  bool _coverLands = false;
  Timer? _landing;

  /// The Photos page's scroll, so new photos can be shown at its top.
  final _photosScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    if (widget.opening) _sinceOpened.forward();
  }

  @override
  void dispose() {
    _pages?.dispose();
    _landing?.cancel();
    _photosScroll.dispose();
    _sinceOpened.dispose();
    super.dispose();
  }

  @override
  Rect? makeReady() {
    final box = context.findRenderObject();
    if (!mounted || box is! RenderBox || !box.hasSize) return null;
    setState(() => _coverLands = true);
    if (_photosScroll.hasClients) _photosScroll.jumpTo(0);
    _landing?.cancel();
    _landing = Timer(AppDurations.durationBase, () {
      if (mounted) setState(() => _coverLands = false);
    });
    return box.localToGlobal(Offset.zero) &
        Size(box.size.width, EventPages.coverHeightOf(context));
  }

  /// The pages' controller, kept while the screen is up. One made before
  /// the event was read, on Photos, is made again when the event turns out
  /// to have no such page.
  EventPagesController _pagesFor({
    required bool covered,
    required bool detailsAlone,
  }) {
    final had = _pages;
    if (had != null) {
      if (!detailsAlone || had.page.value == EventPagesController.details) {
        return had;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) => had.dispose());
    }
    return _pages = EventPagesController(
      vsync: this,
      startOn: widget.onPhotos && !detailsAlone
          ? EventPagesController.photos
          : EventPagesController.details,
      covered: covered && !_shownPlain,
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final tab = EventTab.of(context);
    final eventId = widget.eventId;
    final groupId = ref.watch(currentGroupIdProvider);
    // Inside a one-off its people are its crew (Sprint 17).
    final oneOffId = ref.watch(currentOneOffIdProvider);
    final personId = ref.watch(currentPersonProvider)?.id;
    final detail = ref.watch(eventDetailProvider(eventId));
    final crewOf = eventCrewOf(
      eventId: eventId,
      groupId: groupId,
      oneOffId: oneOffId,
    );
    final crew = crewOf == null ? null : ref.watch(crewOf);
    final picked = ref.watch(eventAnswerProvider(eventId));
    final votes = ref.watch(pollVotesProvider(eventId));
    final pick = ref.watch(pollPickProvider(eventId));
    final zone = ref.watch(phoneTimeZoneProvider);
    final now = ref.watch(clockProvider).now();
    final event = detail.value?.event;
    // Over and not cancelled: the past event's page (MvpEventPast).
    final past = event != null && !event.isCancelled && event.isPastAt(now);
    final detailFailed = detail.hasError && !detail.hasValue;
    final crewFailed = crew != null && crew.hasError && !crew.hasValue;
    final failed = detailFailed || crewFailed;

    // Whether it has a Photos page comes from its group's Rounds+, read
    // beside the event so the page doesn't change once it shows. A failed
    // read is no Photos page until the next pull down.
    final passGroup =
        event?.groupId ?? (event == null && oneOffId == null ? groupId : null);
    final pass = passGroup == null
        ? null
        : ref.watch(photosPassProvider(passGroup));
    final passKnown = pass == null || pass.hasValue || pass.hasError;
    final hadPlus =
        event?.groupId != null &&
        pass?.value != null &&
        pass!.value!.state != PhotosPassState.never;
    final photos = hadPlus ? ref.watch(eventPhotosProvider(eventId)) : null;
    // A few events have the page only while they have photos.
    final countKnown =
        event == null ||
        photos == null ||
        photos.hasValue ||
        photos.hasError ||
        !EventPhotosAccess.needsCount(event: event, pass: pass?.value);
    // Its cover is read for every event at once, so it is known before the
    // event is. A one-off has none.
    final cover = widget.asTab
        ? const EventCover()
        : ref.watch(eventCoverProvider(eventId));
    final coverKnown = widget.asTab || ref.watch(eventCoversKnownProvider);
    final covered = cover.onEvent && !(failed && event == null);
    _hadCover = _hadCover || covered;
    final offered = event == null || widget.asTab
        ? null
        : EventPhotosAccess.of(
            event: event,
            past: past,
            pass: pass?.value,
            photoCount: photos?.value?.length,
          );
    // A group without Rounds+ is told nothing of it on an event with a
    // cover: it is one page.
    final access = _hadCover && offered?.page == EventPhotosKind.locked
        ? null
        : offered;
    final pages = access == null && !_hadCover
        ? null
        : _pagesFor(
            covered: covered,
            detailsAlone: event != null && access == null,
          );
    pages?.coverIs(
      covered: covered,
      still: ReduceMotion.isOn(context),
      atOnce: _coverLands,
    );
    final adding = access?.page == EventPhotosKind.photos
        ? ref.watch(eventPhotoAddingProvider(eventId))
        : null;
    // The photos everyone sees: those read, and this phone's just up.
    final read = photos?.value ?? const [];
    final photoCount =
        read.length +
        (adding?.landed.keys
                .where((id) => read.every((photo) => photo.id != id))
                .length ??
            0);
    final canAddPhotos =
        access != null &&
        access.canAdd &&
        read.length < EventPagesAmounts.eventHolds;
    final photosWaiting = !passKnown || !countKnown || !coverKnown;

    final polling = event?.isPolling ?? false;
    final hostsPoll = polling && event!.isHostedBy(personId);
    final VoidCallback? onMore;
    if (event == null || event.isCancelled) {
      onMore = null;
    } else if (past) {
      // Only its host has anything to do with it: its cover.
      onMore = event.groupId != null && event.isHostedBy(personId)
          ? () => _openPastMenu(
              event,
              hasPhotos:
                  access?.page == EventPhotosKind.photos && photoCount > 0,
            )
          : null;
    } else {
      onMore = !polling || hostsPoll
          ? () => _openMenu(event, personId: personId)
          : null;
    }
    final more = onMore == null
        ? null
        : AppIconButton(
            icon: AppIcons.more,
            semanticLabel: strings.eventMoreOptions,
            onPressed: onMore,
          );
    final bar = widget.asTab
        ? AppTopBar.home(
            actions: [const BellButton(), ?more, const AccountButton()],
            selector: groupSelectorOf(ref),
          )
        : RiseIn(
            order: 1,
            after: AppDurations.durationFast,
            rises: false,
            play: widget.opening,
            child: pages == null
                ? AppTopBar.pushed(
                    parentTitle: tab.title(strings),
                    onBack: () => _back(tab),
                    actions: [?more],
                  )
                : EventPagesBar(
                    controller: pages,
                    parentTitle: tab.title(strings),
                    onBack: () => _back(tab),
                    title: event?.title,
                    onMore: onMore,
                    onAdd: canAddPhotos ? () => _addPhotos(event!) : null,
                  ),
          );
    Widget framed(Widget body) => widget.asTab
        ? AppScreen(topBar: bar, body: body)
        : CoverPlaceScope(
            place: this,
            // A cover set, changed or removed on another phone follows.
            child: WhileShown(
              listen: liveEventCoversProvider,
              child: EventCoverFrame(
                controller: pages,
                bar: KeptOpacity(
                  opacity: _coverLands ? 0 : 1,
                  duration: MotionPlan.fade.duration,
                  curve: MotionPlan.fade.curve,
                  child: bar,
                ),
                body: body,
              ),
            ),
          );
    return WhileShown(
      listen: liveEventAnswersProvider(eventId),
      child: PollShownAgain(
        onShownAgain: polling
            ? () => ref.invalidate(eventDetailProvider(eventId))
            : null,
        child: framed(
          LoadView(
            hasContent:
                detail.hasValue &&
                (crew?.hasValue ?? false) &&
                personId != null &&
                !photosWaiting,
            failed: failed,
            // Once something failed, only its own retry counts as working.
            working: failed
                ? (detailFailed && detail.isLoading) ||
                      (crewFailed && crew.isLoading)
                : detail.isLoading ||
                      (crew?.isLoading ?? false) ||
                      photosWaiting,
            onRefresh: () => _refresh(groupId, oneOffId),
            refreshUnder: covered ? MediaQuery.paddingOf(context).top : 0,
            content: (context) {
              // Inside a one-off, its web guests are on it too.
              final shown = oneOffId == eventId
                  ? withWebGuestAnswers(
                      detail.requireValue,
                      ref.watch(eventPeopleProvider(eventId)).value ?? const [],
                    )
                  : detail.requireValue;
              final myAnswer = picked == null
                  ? shown.answerOf(personId)
                  : picked.response;
              final members = EventView.of(
                detail: shown,
                crew: crew!.requireValue,
                personId: personId!,
                myAnswer: myAnswer,
                myGuests: myAnswer != RsvpResponse.going
                    ? 0
                    : picked?.guests ?? shown.guestsOf(personId),
              );
              // A group event with guests counts them too (Sprint 17).
              final view = members.withGuestsOf == null
                  ? members
                  : withLinkGuestCounts(
                      members,
                      ref.watch(eventPeopleProvider(eventId)).value ?? const [],
                    );
              final riseAfter = _riseAfter ??=
                  AppDurations.durationFast * (1 - _sinceOpened.value);
              final opening = widget.opening && (pages == null || !_shownPlain);
              if (pages == null) _shownPlain = true;
              String pastLine() => strings.pastEventLine(
                view.event,
                zone,
                PhoneToday.of(ref.read(clockProvider), zone).day,
              );
              Widget pastPage([EventPagesTop? top]) {
                return PastEventPage(
                  top: top,
                  view: view,
                  // A finished one-off's host makes it a round (Sprint 17).
                  onMakeRound: oneOffId == eventId && view.hosting
                      ? () => unawaited(
                          openMakeRound(
                            context,
                            eventId: eventId,
                            title: view.event.title,
                            came: roundPeople(
                              ref.read(eventPeopleProvider(eventId)).value ??
                                  const [],
                              personId,
                            ).length,
                          ),
                        )
                      : null,
                  // Its guests don't repeat a one-off (Sprint 17).
                  doItAgain: oneOffId != eventId,
                  line: pastLine(),
                  opening: opening,
                  riseAfter: riseAfter,
                );
              }

              Widget page([EventPagesTop? top]) => _pageFor(
                context,
                view: view,
                poll: shown.poll,
                zone: zone,
                votes: votes,
                crew: crew.requireValue,
                personId: personId,
                landing: pick.picked,
                opening: opening,
                riseAfter: riseAfter,
                top: top,
              );
              if (pages == null) return past ? pastPage() : page();
              return EventPages(
                controller: pages,
                heading: past
                    ? PastEventHeading(
                        view: view,
                        line: pastLine(),
                        opening: opening,
                        riseAfter: riseAfter,
                      )
                    : EventPageHeading(
                        view: view,
                        landing:
                            !view.event.isPolling &&
                            _landsInPlace(context, pick.picked),
                        opening: opening,
                        riseAfter: riseAfter,
                      ),
                cover: EventCoverTop(
                  eventId: eventId,
                  onNeeds: pages.coverNeedsIs,
                ),
                pageSwitch: access == null
                    ? null
                    : RiseIn(
                        order: 2,
                        after: riseAfter,
                        play: opening,
                        child: EventPagesSwitch(
                          controller: pages,
                          photoCount: photoCount,
                          adding: adding?.share,
                        ),
                      ),
                details: (context, top) => past ? pastPage(top) : page(top),
                photos: access == null
                    ? null
                    : (context, top) => EventPhotosPage(
                        eventId: eventId,
                        access: access,
                        past: past,
                        top: top,
                        scroll: _photosScroll,
                        personId: personId,
                        nameOf: (id) => crew.requireValue.member(id)?.firstName,
                        onAdd: () => _addPhotos(view.event),
                      ),
              );
            },
            loading: (context) => EventSkeleton(
              onPhotos: widget.onPhotos,
              cover: covered ? EventCoverTop(eventId: eventId) : null,
            ),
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
              if (!detail.hasValue) {
                ref.invalidate(eventDetailProvider(eventId));
              }
              if (!(crew?.hasValue ?? false)) {
                retryEventCrew(
                  ref,
                  eventId: eventId,
                  groupId: groupId,
                  oneOffId: oneOffId,
                );
              }
              if (!passKnown) ref.invalidate(photosPassProvider(passGroup!));
              if (!countKnown) ref.invalidate(eventPhotosProvider(eventId));
              if (!coverKnown) ref.invalidate(eventCoversProvider);
            },
          ),
        ),
      ),
    );
  }

  /// The page for an event that isn't over: its poll part while it is a
  /// poll, with your [votes] showing; then the event. The page that showed
  /// the poll stays in place as it turns into the event on the host's
  /// phone ([landing], Motion 22); otherwise a change between the two
  /// crossfades, fast, as Reduce Motion and a friend's phone have it.
  Widget _pageFor(
    BuildContext context, {
    required EventView view,
    required PollDetail? poll,
    required PhoneTimeZone zone,
    required Map<String, bool> votes,
    required CrewGroup crew,
    required String personId,
    required bool landing,
    required bool opening,
    required Duration riseAfter,
    EventPagesTop? top,
  }) {
    final strings = AppLocalizations.of(context);
    final twentyFourHour = MediaQuery.alwaysUse24HourFormatOf(context);
    final event = view.event;
    final inPlace = _landsInPlace(context, landing);
    final page = EventPage(
      view: view,
      when: event.isPolling
          ? strings.pollWhen(
              poll?.options ?? const [],
              zone,
              twentyFourHour: twentyFourHour,
            )
          : event.hasNoDay
          ? null
          : strings.eventWhen(
              event.datedStart,
              zone,
              twentyFourHour: twentyFourHour,
            ),
      poll: event.isPolling && poll != null
          ? PollView.of(
              event: event,
              poll: poll,
              crew: crew,
              personId: personId,
              picked: votes,
              zone: zone,
              today: PhoneToday.of(ref.read(clockProvider), zone),
            )
          : null,
      landing: inPlace && !event.isPolling,
      opening: opening,
      riseAfter: riseAfter,
      top: top,
    );
    final plan = MotionPlan.fade;
    return KeptSwitcher(
      duration: plan.duration,
      switchInCurve: plan.curve,
      switchOutCurve: plan.curve,
      layoutBuilder: (current, previous) =>
          Stack(fit: StackFit.expand, children: [...previous, ?current]),
      child: KeyedSubtree(
        key: ValueKey(event.isPolling || inPlace),
        child: page,
      ),
    );
  }

  /// Whether a pick that has [landed] on this phone turns the poll into
  /// the event in place (Motion 22), rather than by the plain crossfade.
  static bool _landsInPlace(BuildContext context, bool landed) =>
      landed && !ReduceMotion.isOn(context);

  /// No such event, or one the signed-in person can't see: trying again
  /// can't help.
  static bool _isNotFound(Object? error) =>
      error is EventsFailure &&
      (error.problem == EventsProblem.notFound ||
          error.problem == EventsProblem.notAMember);

  /// A pull down: the event and the group again, throwing when either
  /// fails, so the toast says so and what shows stays; and its Secret
  /// Santa, when it has one, and its Chat card.
  Future<void> _refresh(String? groupId, String? oneOffId) async {
    ref.invalidate(eventCoversProvider);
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
    // The Chat card reads its own too, and keeps its line while it does;
    // so do the event's costs.
    ref.invalidate(chatSummaryProvider(ChatRoom.event(widget.eventId)));
    ref.invalidate(eventCostsProvider(widget.eventId));
    final event = ref.read(eventDetailProvider(widget.eventId)).value?.event;
    if (event != null && event.isPolling) {
      ref.invalidate(nudgedRecentlyProvider((event.id, NudgeKind.poll)));
    }
    // A group event's guests are read beside it, and keep their count.
    if (event != null && event.guestsOn && oneOffId != widget.eventId) {
      ref.invalidate(eventPeopleProvider(widget.eventId));
    }
    // Its group's Rounds+ and its photos are read beside it too, and keep
    // what they show.
    final photosGroup = event?.groupId;
    if (photosGroup != null) {
      ref
        ..invalidate(photosPassProvider(photosGroup))
        ..invalidate(eventPhotosProvider(widget.eventId));
    }
    await Future.wait([
      ref.refresh(eventDetailProvider(widget.eventId).future),
      ?refreshEventCrew(
        ref,
        eventId: widget.eventId,
        groupId: groupId,
        oneOffId: oneOffId,
      ),
    ]);
  }

  /// Opens Add photos (V2PhotosAdd). What is picked shows at the top of
  /// the Photos page, which the pages turn to.
  void _addPhotos(Event event) => unawaited(
    showAddEventPhotos(
      context,
      ref,
      eventId: event.id,
      eventTitle: event.title,
      onAdded: () {
        if (!mounted) return;
        final still = ReduceMotion.isOn(context);
        _pages?.turnTo(EventPagesController.photos, still: still);
        if (!_photosScroll.hasClients) return;
        if (still) return _photosScroll.jumpTo(0);
        unawaited(
          _photosScroll.animateTo(
            0,
            duration: AppDurations.durationBase,
            curve: AppEasing.easeSettle,
          ),
        );
      },
    ),
  );

  /// Back to the tab: the screen under this one, or the tab's root when
  /// nothing is under it. Over a crew chat (`EventTab.overCrewChat`), the
  /// crew chat is the screen under it, as it was left.
  void _back(EventTab tab) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      context.go(tab.root);
    }
  }

  /// The event's cover, picked or changed from its menu. What came of it
  /// is said here, once the menu has gone.
  void _pickCover(String eventId) =>
      unawaited(pickEventCover(context, eventId: eventId));

  /// The host's More menu once it is over (V2EventMenuPast).
  void _openPastMenu(Event event, {required bool hasPhotos}) {
    final day = event.datedStart.dayIn(ref.read(phoneTimeZoneProvider));
    unawaited(
      showPastEventHostMenu(
        context,
        title: event.title,
        subtitle: AppLocalizations.of(
          context,
        ).eventCoverPastMenuLine(day.toDateTime()),
        onCover: () => _pickCover(event.id),
        onCollage: hasPhotos
            ? () => unawaited(
                GoRouter.of(context).push<void>(AppRoutes.collage(event.id)),
              )
            : null,
        onAgain: () => openEventAgain(context, event),
      ),
    );
  }

  /// The More menu: the host's, or a member's. Edit event opens the
  /// create form filled in, full screen over the tabs; Add to calendar the
  /// phone's own add-event screen; Add expense the expense form with the
  /// event filled in, full screen over the tabs, and the costs read again
  /// when it closes; Cancel event asks first, and says so here once it is
  /// cancelled. A poll's More has Cancel alone: a cost can't go on a poll
  /// with no day.
  void _openMenu(Event event, {required String? personId}) {
    final strings = AppLocalizations.of(context);
    final router = GoRouter.of(context);
    final toasts = ToastHost.maybeOf(context);
    final zone = ref.read(phoneTimeZoneProvider);
    void addExpense() => unawaited(
      router.push<void>(AppRoutes.newExpense(eventId: event.id)).then((_) {
        if (mounted) ref.invalidate(eventCostsProvider(event.id));
      }),
    );
    // A one-off copies its own guest link, host only; a group's event the
    // group's invite (Sprint 17).
    final oneOff = event.groupId == null;
    void copyGroupLink() => unawaited(copyGroupInviteLink(context));
    void copyOwnLink() => unawaited(copyOneOffLink(context, eventId: event.id));
    void addToCalendar() => unawaited(
      addEventToCalendar(
        context,
        calendar: ref.read(calendarAdderProvider),
        event: event,
        zone: zone,
      ),
    );
    if (event.isPolling) {
      unawaited(
        showPollHostMenu(
          context,
          title: event.title,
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
      return;
    }
    if (!event.isHostedBy(personId)) {
      final groupId = ref.read(currentGroupIdProvider);
      final oneOffId = ref.read(currentOneOffIdProvider);
      final crewOf = eventCrewOf(
        eventId: event.id,
        groupId: groupId,
        oneOffId: oneOffId,
      );
      final host = crewOf == null
          ? null
          : ref.read(crewOf).value?.member(event.creatorId);
      unawaited(
        showEventMemberMenu(
          context,
          title: event.title,
          subtitle: strings.eventMemberMenuLine(
            event.datedStart,
            zone,
            hostName: host?.firstName,
          ),
          onCopyInviteLink: oneOff ? null : copyGroupLink,
          onAddToCalendar: addToCalendar,
          onAddExpense: addExpense,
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
        onCover: oneOff ? null : () => _pickCover(event.id),
        onCopyInviteLink: oneOff ? copyOwnLink : copyGroupLink,
        onAddToCalendar: addToCalendar,
        onAddExpense: addExpense,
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
