import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/account_button.dart';
import '../../core/auth/auth_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/tab_scroll.dart';
import '../../core/setup/first_arrival.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import 'arrival_schedule.dart';
import 'arrival_welcome.dart';
import 'home_scroll_body.dart';
import 'home_skeleton.dart';
import 'new_group_home.dart';
import 'new_group_progress.dart';

/// The Home tab, for a new group (MvpHomeNew, MvpHomeNewJoined): the top
/// bar with the wordmark and your avatar, the large title, the group's
/// card and the two Get started steps. The bell and "+" wait (decision 8).
///
/// Its first load shows the skeleton after the quiet wait; a failed first
/// load, or one still running after 10 seconds, shows the error state with
/// Try again (`LoadView`, as on Crew). Pull down to refresh; a failed pull
/// down keeps what is on screen and says so in a toast (decision 12). On
/// the skeleton or the error state a pull down tries again.
///
/// The first Home after starting or joining a group plays Motion 23: the
/// top bar fades in and the title, the card and the steps rise in, block
/// by block, then "You're in" lands. Every later Home is the normal tab.
/// When the group's first read is slow, the card and steps rise as soon as
/// they land (`ArrivalSchedule`).
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  /// Taken once, so only this Home plays the arrival.
  late final bool _arriving;

  /// On the first arrival, how far Motion 23 has run since this Home
  /// opened, on the frame clock the motions run on.
  late final AnimationController _sinceOpened = AnimationController(
    vsync: this,
    duration: ArrivalSchedule.window,
  );

  /// When the content plays its part, fixed when it first shows.
  ArrivalSchedule? _schedule;

  @override
  void initState() {
    super.initState();
    _arriving = ref.read(firstArrivalProvider).take();
    if (_arriving) _sinceOpened.forward();
  }

  @override
  void dispose() {
    _sinceOpened.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    // The gate only opens the tabs once there is a group.
    final groupId = ref.watch(currentGroupIdProvider);
    final personId = ref.watch(currentPersonProvider)?.id;
    final load = groupId == null ? null : ref.watch(crewGroupProvider(groupId));
    final group = load?.value;
    final controller = ref.watch(tabScrollProvider(AppRoutes.home));

    // One scroll body for every state, so the tab's scroll position and
    // the pull down stay with it as the error state gives way to Home.
    Widget scrolling(Widget child, {bool centered = false}) => HomeScrollBody(
      controller: controller,
      centered: centered,
      title: RiseIn(
        order: 1,
        after: AppDurations.durationFast,
        play: _arriving,
        child: AppLargeTitle(strings.tabHome),
      ),
      child: child,
    );

    return AppScreen(
      topBar: RiseIn(
        order: 1,
        after: AppDurations.durationFast,
        rises: false,
        play: _arriving,
        child: AppTopBar.home(actions: const [AccountButton()]),
      ),
      body: LoadView(
        hasContent: group != null && personId != null,
        failed: group == null && load != null && load.hasError,
        working: load?.isLoading ?? false,
        onRetry: () => _retry(groupId),
        onRefresh: () => _refresh(groupId),
        content: (context) {
          final schedule = _schedule ??= ArrivalSchedule.after(
            ArrivalSchedule.window * _sinceOpened.value,
          );
          return scrolling(
            ArrivalWelcome(
              play: _arriving,
              groupName: group!.name,
              toastWait: schedule.toastWait,
              child: NewGroupHome(
                progress: NewGroupProgress.of(group, personId!),
                arriving: _arriving,
                wait: schedule.blocksWait,
              ),
            ),
          );
        },
        loading: (context) => scrolling(const HomeSkeleton()),
        failure: (context, {required onRetry, required retrying}) => scrolling(
          centered: true,
          ErrorState(
            title: strings.homeLoadFailedTitle,
            message: strings.homeLoadFailedMessage,
            retrying: retrying,
            onRetry: onRetry,
          ),
        ),
      ),
    );
  }

  /// Loads the group again, after a failed first load.
  void _retry(String? groupId) {
    if (groupId != null) ref.invalidate(crewGroupProvider(groupId));
  }

  /// A pull down with Home on screen: loads the group again, throwing when
  /// that fails, so the toast says so.
  Future<void> _refresh(String? groupId) async {
    if (groupId == null) return;
    final reloaded = ref.refresh(crewGroupProvider(groupId).future);
    await reloaded;
  }
}
