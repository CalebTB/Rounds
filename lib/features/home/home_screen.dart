import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/after_home/after_home_providers.dart';
import '../../core/after_home/after_setup_wait.dart';
import '../../core/auth/account_button.dart';
import '../../core/auth/auth_providers.dart';
import '../../core/clock/freshness.dart';
import '../../core/connectivity/connectivity_providers.dart';
import '../../core/launch/launch_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/group_switch_motion.dart';
import '../../core/navigation/tab_scroll.dart';
import '../../core/setup/first_arrival.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/state/while_shown.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import '../crew/group_left_check.dart';
import '../events/events_providers.dart';
import '../events/live_answers.dart';
import '../events/new_event_button.dart';
import '../groups/selector/group_selector.dart';
import '../groups/selector/switch_fade_in.dart';
import '../inbox/bell_button.dart';
import '../inbox/inbox_providers.dart';
import '../money/money_providers.dart';
import '../money_tab/live_money_overview.dart';
import '../photos/cover/event_covers.dart';
import '../photos/cover/event_photo_counts.dart';
import '../tour/tour_anchor.dart';
import 'arrival_schedule.dart';
import 'arrival_welcome.dart';
import 'coming_up_skeleton.dart';
import 'home_balances.dart';
import 'home_load.dart';
import 'home_offline_banner.dart';
import 'home_plans.dart';
import 'home_scroll_body.dart';
import 'home_skeleton.dart';
import 'saved/saved_plans_fallback.dart';
import 'saved/saved_plans_providers.dart';
import 'up_next_skeleton.dart';

/// The Home tab: the top bar with the wordmark, the bell, the "+" for a
/// new event and your avatar, the large title, and under it what the
/// group's plans are (`HomePlans`): a new group's card and its two Get
/// started steps until the first event exists (MvpHomeNew,
/// MvpHomeNewJoined), then the soonest event as Up next with the next ones
/// and the group's next birthday under Coming up (MvpHome), each event
/// answerable in its card, then Balances while anything is owed either way
/// (`HomeBalances`), or "No plans yet" once every event is over. The
/// bell carries its dot while something is new (`BellButton`, Sprint 6).
/// Each time Home's reads land they are saved on the phone, with
/// Balances' money overview (`savingPlansProvider`, Sprint 15). Offline,
/// while the reads are loading or have failed, the saved plans show as
/// Home, Balances from the saved overview (`SavedPlansFallback`), and the
/// offline banner sits above the title with when they were saved
/// (MvpHomeOffline, `HomeOfflineBanner`); it shows over Home's own plans
/// too while offline. Back online the reads load again, the banner says
/// "Back online" and goes. Offline, Balances' Pay and Nudge are off.
///
/// It reads the group, whether the group has any event at all, and its
/// upcoming events (`HomeLoad`). The first load shows the skeleton after
/// the quiet wait: the new group's when the group is known to have no
/// event, otherwise the Up next card's and Coming up's (MvpHomeLoading).
/// A failed first load of any of the three, or one still running after 10
/// seconds, shows the error state with Try again (MvpHomeError, `LoadView`). Pull down to
/// refresh all three; a failed pull down keeps what is on screen and says
/// so in a toast (Sprint 1, decision 12). On the skeleton or the error
/// state a pull down tries again. When the app comes back to the front, or
/// the phone's day turns while it is open, the plans load again quietly
/// (`freshnessProvider`). While Home shows, answers are heard live
/// (`liveGroupAnswersProvider`, `WhileShown`), and so are costs and
/// shares (`liveMoneyOverviewProvider`). The money read is Balances' own:
/// it is no part of Home's first load, and a failed one leaves Balances
/// out rather than failing Home. A group read refused because
/// you are no longer in it checks whether you were removed
/// (`checkGroupLeftOnRefusal`).
///
/// The first Home after starting or joining a group plays Motion 23: the
/// top bar fades in and the title and what is under it rise in, block by
/// block, then "You're in" lands. Every later Home is the normal tab.
/// When the first read is slow, the blocks rise as soon as they land
/// (`ArrivalSchedule`). Once the toast has gone and a beat has passed, it
/// tells the after-Home gate, which may show the tour's offer (tour-1).
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  /// Taken once, so only this Home plays the arrival.
  late final bool _arriving;

  /// Motion 23's "You're in" lands only on the first Home after starting
  /// or joining a group; Motion 25's arrival has no toast.
  late final bool _welcomed;

  /// Motion 18: this Home arrives from a switch of group in the selector.
  /// Its blocks rise `space-3` over `durationBase` once the menu has gone;
  /// the top bar stays put.
  late final bool _switched;

  /// Always open: a switch's blocks rise as soon as Home is built.
  final _switchCue = ValueNotifier<bool>(true);

  /// Motion 25's cue, on a cold start: Home holds its arrival under the
  /// launch cover until the overlap opens.
  late final ValueListenable<bool>? _startUp;

  bool _toldReady = false;

  /// Whether Home shows its own reads or the saved plans.
  final _fallback = SavedPlansFallback();

  /// On the first arrival, how far Motion 23 has run since this Home
  /// opened, on the frame clock the motions run on.
  late final AnimationController _sinceOpened = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: ArrivalSchedule.window,
  );

  /// When the content plays its part, fixed when it first shows.
  ArrivalSchedule? _schedule;

  /// On the first arrival after setup, the wait for the after-Home gate's
  /// second door.
  Timer? _settling;

  @override
  void initState() {
    super.initState();
    _welcomed = ref.read(firstArrivalProvider).take();
    _startUp = ref.read(startUpArrivalProvider).cue;
    _switched = ref.read(groupSwitchMotionProvider).takeHomeRise();
    _arriving = _welcomed || _startUp != null || _switched;
    final cue = _startUp;
    // A cold start, or the first arrival after setup: the after-Home gate
    // watches it from here on.
    if (cue != null || _welcomed) ref.read(afterHomeGateProvider);
    if (!_arriving) return;
    if (cue == null) {
      _sinceOpened.forward();
    } else if (cue.value) {
      _sinceOpened.forward();
    } else {
      cue.addListener(_cued);
    }
  }

  void _cued() {
    if (!(_startUp?.value ?? true)) return;
    _startUp?.removeListener(_cued);
    if (mounted) _sinceOpened.forward();
  }

  /// Home's first read is in on a cold start, while the launch still
  /// covers it: the after-Home gate may show something now, so it is
  /// already there when Motion 25's overlap opens, with Home arriving
  /// under it (whats-new-1, Builds 3; Caleb, Dec 16).
  void _arrived() {
    if (mounted) unawaited(ref.read(afterHomeGateProvider).arrived(context));
  }

  /// The first arrival after setup, its content shown: 1.5 seconds on
  /// (`afterSetupWait`), while "You’re in" is still up, the after-Home
  /// gate's second door opens, so the tour's offer can rise (tour-1,
  /// Builds 3; Motion 47).
  void _settleAfter() {
    if (!_welcomed || _settling != null) return;
    _settling = Timer(afterSetupWait(), () {
      if (mounted) unawaited(ref.read(afterHomeGateProvider).settled(context));
    });
  }

  /// Once the first read has landed, with content or not, the launch
  /// cover may finish (Motion 25 waits for it).
  void _tellReady(HomeLoad? load) {
    if (_toldReady || load == null || !(load.hasContent || load.failed)) {
      return;
    }
    _toldReady = true;
    final arrival = ref.read(startUpArrivalProvider);
    final coldStart = _startUp != null;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      arrival.homeReady();
      if (coldStart) _arrived();
    });
  }

  @override
  void dispose() {
    _startUp?.removeListener(_cued);
    _settling?.cancel();
    _sinceOpened.dispose();
    _switchCue.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    // The gate only opens the tabs once there is a group.
    final groupId = ref.watch(currentGroupIdProvider);
    final personId = ref.watch(currentPersonProvider)?.id;
    final online = ref.watch(isOnlineProvider).value ?? true;
    final SavedPlansKey? savedKey = groupId == null || personId == null
        ? null
        : (personId: personId, groupId: groupId);
    // Saved again each time the reads land, while Home shows.
    if (savedKey != null) ref.watch(savingPlansProvider(savedKey));
    final savedRead = savedKey == null
        ? null
        : ref.watch(savedPlansProvider(savedKey));
    final saved = savedRead?.value;
    final live = groupId == null
        ? null
        : HomeLoad(
            group: ref.watch(crewGroupProvider(groupId)),
            hasAnyEvent: ref.watch(hasAnyEventProvider(groupId)),
            upcoming: ref.watch(upcomingEventsProvider(groupId)),
            coversKnown: ref.watch(eventCoversKnownProvider),
          );
    final load = _fallback.shown(load: live, saved: saved, online: online);
    final savedMoney = _fallback.showing ? saved?.money : null;
    // A failed read waits for the saved plans to be looked for, so the
    // launch cover opens onto them rather than the error state.
    if (!(savedRead?.isLoading ?? false) || (load?.hasContent ?? false)) {
      _tellReady(load);
    }
    final controller = ref.watch(tabScrollProvider(AppRoutes.home));
    if (groupId != null) checkGroupLeftOnRefusal(ref, groupId);
    // Back at the front, or past midnight: load the plans again quietly,
    // so Up next moves on from an event that is over (decision 9).
    ref.listen(freshnessProvider, (_, _) {
      if (groupId == null) return;
      ref.invalidate(hasAnyEventProvider(groupId));
      ref.invalidate(upcomingEventsProvider(groupId));
      ref.invalidate(eventCoversProvider);
      ref.invalidate(moneyOverviewProvider);
    });
    // Back online: load everything again, quietly where it shows.
    ref.listen(isOnlineProvider, (previous, next) {
      if (previous?.value != false || next.value != true) return;
      ref.invalidate(moneyOverviewProvider);
      ref.invalidate(eventCoversProvider);
      if (groupId == null) return;
      ref.invalidate(crewGroupProvider(groupId));
      ref.invalidate(hasAnyEventProvider(groupId));
      ref.invalidate(upcomingEventsProvider(groupId));
    });

    // One scroll body for every state, so the tab's scroll position and
    // the pull down stay with it as the error state gives way to Home.
    Widget scrolling(Widget child, {bool centered = false, Widget? banner}) =>
        HomeScrollBody(
          controller: controller,
          centered: centered,
          banner: banner,
          title: RiseIn(
            order: 1,
            after: AppDurations.durationFast,
            play: _arriving,
            child: AppLargeTitle(strings.tabHome),
          ),
          child: child,
        );

    final cue = _startUp;
    final screen = AppScreen(
      topBar: RiseIn(
        order: 1,
        after: AppDurations.durationFast,
        rises: false,
        play: _arriving && !_switched,
        child: AppTopBar.home(
          actions: const [
            TourAnchor(id: TourAnchorId.bell, child: BellButton()),
            TourAnchor(id: TourAnchorId.newEvent, child: NewEventButton()),
            AccountButton(),
          ],
          selector: switch (groupSelectorOf(ref)) {
            null => null,
            final pill => TourAnchor(
              id: TourAnchorId.groupSelector,
              child: pill,
            ),
          },
        ),
      ),
      body: _live(
        groupId,
        LoadView(
          hasContent: (load?.hasContent ?? false) && personId != null,
          failed: load?.failed ?? false,
          working: load?.working ?? false,
          onRetry: () => _retry(groupId, live),
          onRefresh: () => _refresh(groupId),
          content: (context) {
            final schedule = _schedule ??= ArrivalSchedule.after(
              ArrivalSchedule.window * _sinceOpened.value,
            );
            _settleAfter();
            final group = load!.group.requireValue;
            final shape = load.shape;
            final owing = HomeBalances.shows(
              ref.watch(moneyOverviewProvider).value ?? savedMoney,
            );
            return scrolling(
              centered: shape == HomeShape.allOver && !owing,
              banner: HomeOfflineBanner(
                online: online,
                savedAt: saved?.savedAt,
              ),
              ArrivalWelcome(
                play: _welcomed,
                groupName: group.name,
                toastWait: schedule.toastWait,
                child: HomePlans(
                  shape: shape,
                  group: group,
                  personId: personId!,
                  upcoming: load.upcoming.requireValue,
                  arriving: _arriving,
                  wait: schedule.blocksWait,
                  savedMoney: savedMoney,
                ),
              ),
            );
          },
          loading: (context) => scrolling(
            load?.knownNewGroup ?? false
                ? const HomeSkeleton()
                : const Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [UpNextSkeleton(), ComingUpSkeleton()],
                  ),
          ),
          failure: (context, {required onRetry, required retrying}) =>
              scrolling(
                centered: true,
                ErrorState(
                  title: strings.homeLoadFailedTitle,
                  message: strings.homeLoadFailedMessage,
                  retrying: retrying,
                  onRetry: onRetry,
                ),
              ),
        ),
      ),
    );
    if (cue == null && _switched) {
      // With Reduce Motion on the blocks stay in place; Home crossfades.
      return SwitchFadeIn(
        play: ReduceMotion.isOn(context),
        child: ArrivalCue(
          cue: _switchCue,
          distance: AppSpacing.space3,
          length: AppDurations.durationBase,
          child: screen,
        ),
      );
    }
    return cue == null
        ? screen
        : ArrivalCue(
            cue: cue,
            distance: AppSpacing.space6,
            length: AppDurations.durationBase,
            child: screen,
          );
  }

  /// While Home shows, answers to the group's events are heard live, so
  /// Up next's and Coming up's counts follow without a pull down, and so
  /// are costs and shares, so Balances does too, and the events' covers.
  static Widget _live(String? groupId, Widget child) => groupId == null
      ? child
      : WhileShown(
          listen: liveGroupAnswersProvider(groupId),
          child: WhileShown(
            listen: liveMoneyOverviewProvider,
            child: WhileShown(listen: liveEventCoversProvider, child: child),
          ),
        );

  /// Loads again what hasn't loaded, after a failed first load or one that
  /// gave up.
  void _retry(String? groupId, HomeLoad? load) {
    if (groupId == null || load == null) return;
    if (!load.group.hasValue) ref.invalidate(crewGroupProvider(groupId));
    if (!load.hasAnyEvent.hasValue) {
      ref.invalidate(hasAnyEventProvider(groupId));
    }
    if (!load.upcoming.hasValue) {
      ref.invalidate(upcomingEventsProvider(groupId));
    }
  }

  /// A pull down with Home on screen: loads the group, whether it has
  /// events and its upcoming events again, throwing when any fails, so the
  /// toast says so. The bell's count, Balances, the covers and the last
  /// event read again beside them;
  /// each keeps what it shows if that fails.
  Future<void> _refresh(String? groupId) async {
    ref.invalidate(inboxNewCountProvider);
    ref.invalidate(moneyOverviewProvider);
    ref.invalidate(eventCoversProvider);
    if (groupId == null) return;
    ref.invalidate(pastEventsProvider(groupId));
    refreshEventPhotoCounts(ref, groupId);
    await Future.wait([
      ref.refresh(crewGroupProvider(groupId).future),
      ref.refresh(hasAnyEventProvider(groupId).future),
      ref.refresh(upcomingEventsProvider(groupId).future),
    ]);
  }
}
