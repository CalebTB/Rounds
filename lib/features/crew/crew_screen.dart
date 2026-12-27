import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/account_button.dart';
import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/freshness.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/tab_scroll.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../chat/chat_providers.dart';
import '../chat/chat_room.dart';
import '../circles/circle_counts.dart';
import '../circles/circles_providers.dart';
import 'crew_list.dart';
import 'crew_providers.dart';
import 'crew_skeleton.dart';
import 'group_left_check.dart';
import '../groups/my_groups.dart';
import '../groups/selector/group_selector.dart';
import '../photos/data/photo_reads.dart';

/// The Crew tab (MvpCrew, MvpCrewSolo): "Crew" pinned in the top bar with
/// the Group settings button and your avatar, then the group, the next
/// birthdays and everyone in it (`CrewList`). Group settings opens inside
/// the tab, as a friend's card or row opens their profile.
///
/// The first load shows the skeleton, after the quiet start; a failed one
/// shows the error state with Try again (`LoadView`). Pull down to refresh
/// (Motion 13): the list stays while it refreshes, and when that fails or
/// gives up a toast says so (decision 12); on the error state a pull down
/// tries again, as on Home. The birthdays count down from today on this
/// phone, and move on when its day turns (`freshnessProvider`). A read
/// refused because you are no longer in the group checks whether you were
/// removed (`checkGroupLeftOnRefusal`).
///
/// The circles you're in come with the group (Sprint 16.5): the list waits
/// for both, a pull down refreshes both, and Try again reads whichever
/// failed. The skeleton holds as many circle tiles as the tab last showed
/// for the group (`circleCountsProvider`, Sprint 16.7).
class CrewScreen extends ConsumerWidget {
  const CrewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final groupId = ref.watch(currentGroupIdProvider);
    return AppScreen(
      topBar: AppTopBar.tabRoot(
        title: strings.tabCrew,
        actions: [
          if (groupId != null)
            AppIconButton(
              icon: AppIcons.settings,
              semanticLabel: strings.manageOpenLabel,
              onPressed: () => context.go(AppRoutes.crewManage),
            ),
          const AccountButton(),
        ],
        selector: groupSelectorOf(ref),
      ),
      body: groupId == null
          ? const CrewSkeleton()
          : _CrewBody(key: ValueKey(groupId), groupId: groupId),
    );
  }
}

class _CrewBody extends ConsumerWidget {
  const _CrewBody({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final crew = ref.watch(crewGroupProvider(groupId));
    final circles = ref.watch(groupCirclesProvider(groupId));
    final personId = ref.watch(currentPersonProvider)?.id;
    final scroll = ref.watch(tabScrollProvider(AppRoutes.crew));
    // Read again when the phone's day turns, so the countdowns move on.
    ref.watch(freshnessProvider);
    final today = PhoneToday.of(
      ref.watch(clockProvider),
      ref.watch(phoneTimeZoneProvider),
    ).day;
    checkGroupLeftOnRefusal(ref, groupId);
    // Remembered for the skeleton, the next time this group loads.
    ref.listen(groupCirclesProvider(groupId), (_, next) {
      final shown = next.value;
      if (shown == null) return;
      ref.read(circleCountsProvider.notifier).saw(groupId, shown.length);
    });
    final heldCircles = ref.watch(
      circleCountsProvider.select((counts) => counts[groupId] ?? 0),
    );
    return LoadView(
      hasContent: crew.hasValue && circles.hasValue,
      failed: crew.hasError || circles.hasError,
      working: crew.isLoading || circles.isLoading,
      onRefresh: () {
        // The album's card reads again too, keeping what it shows
        // meanwhile; its failure never fails the tab's refresh (photos-1).
        ref.invalidate(photoAlbumProvider(groupId));
        return Future.wait([
          ref.refresh(crewGroupProvider(groupId).future),
          ref.refresh(groupCirclesProvider(groupId).future),
          // The crew chat's card reads again too; its failure keeps what
          // showed and never fails the tab's refresh.
          ref
              .refresh(chatSummaryProvider(ChatRoom.group(groupId)).future)
              .then<void>((_) {}, onError: (Object _) {}),
        ]);
      },
      content: (context) => CrewList(
        group: crew.requireValue,
        circles: circles.requireValue,
        personId: personId,
        today: today,
        controller: scroll,
        onInvite: () => context.go(AppRoutes.crewInvite),
        onOpenMember: (id) => context.go(AppRoutes.crewMember(id)),
        onOpenYou: () => context.go(AppRoutes.youOn(AppRoutes.crew)),
        onOpenCircle: (id) => context.go(AppRoutes.crewCircle(id)),
        onNewCircle: () => unawaited(context.push(AppRoutes.newCircle)),
      ),
      loading: (context) =>
          CrewSkeleton(circles: heldCircles, groupName: _nameOf(ref, groupId)),
      failure: (context, {required onRetry, required retrying}) =>
          AppCenteredBody(
            child: ErrorState(
              title: strings.crewLoadFailedTitle,
              message: strings.crewLoadFailedMessage,
              retrying: retrying,
              onRetry: onRetry,
            ),
          ),
      onRetry: () {
        if (crew.hasError || !crew.hasValue) {
          ref.invalidate(crewGroupProvider(groupId));
        }
        if (circles.hasError || !circles.hasValue) {
          ref.invalidate(groupCirclesProvider(groupId));
        }
      },
    );
  }
}

/// The group's name as the group selector's list has it, or null while it
/// isn't read.
String? _nameOf(WidgetRef ref, String groupId) {
  for (final group in ref.watch(myGroupsProvider).value ?? const []) {
    if (group.groupId == groupId) return group.name;
  }
  return null;
}
