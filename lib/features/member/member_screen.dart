import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../crew/crew_providers.dart';
import '../crew/next_birthday.dart';
import 'member_block_controller.dart';
import 'member_block_flow.dart';
import 'member_menu.dart';
import 'member_page.dart';
import 'member_providers.dart';
import 'member_report_flow.dart';
import 'member_skeleton.dart';

/// A member's profile (MvpMember): their name, their part in the group and
/// their next birthday with its weekday and countdown, never a year or an
/// age. Pushed inside the Crew tab, keeping the tab bar, with back to Crew.
///
/// More (MvpMemberMenu) has Block and Report. Block asks first
/// (MvpMemberBlock), then the Blocked banner shows with Unblock
/// (MvpMemberBlocked); while they are blocked More has Report only.
/// Report asks first in the Block sheet's shape, then a toast thanks you.
/// A block, unblock or report that fails says so in a problem toast with
/// Retry. Your own profile, which a link can still open, has no More.
///
/// Its first load, the group and whether you've blocked them, shows the
/// skeleton after the quiet wait, and a failed one, or one still running
/// after 10 seconds, the error state with Try again (`LoadView`). Someone
/// who has left the group or been removed since says so. Pull down to
/// refresh: what shows stays while it does, and when that fails a toast
/// says so.
class MemberScreen extends ConsumerWidget {
  const MemberScreen({super.key, required this.personId});

  /// Whose profile it is.
  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final groupId = ref.watch(currentGroupIdProvider);
    final me = ref.watch(currentPersonProvider)?.id;
    final crew = groupId == null ? null : ref.watch(crewGroupProvider(groupId));
    final group = crew?.value;
    final member = group?.member(personId);
    // Nobody blocks or reports themselves.
    final MemberPair? pair = me == null || me == personId
        ? null
        : (blockerId: me, personId: personId);
    final blockRead = pair == null ? null : ref.watch(isBlockedProvider(pair));
    final block = pair == null ? null : ref.watch(memberBlockProvider(pair));
    final blocked = block?.saved ?? blockRead?.value ?? false;
    final gone = group != null && member == null;

    final crewFailed = crew != null && crew.hasError && !crew.hasValue;
    // Whether they are blocked doesn't matter once they've gone.
    final blockFailed =
        !gone && blockRead != null && blockRead.hasError && !blockRead.hasValue;
    final failed = crewFailed || blockFailed;
    final hasContent =
        group != null && me != null && (gone || (blockRead?.hasValue ?? true));

    return AppScreen(
      topBar: AppTopBar.pushed(
        parentTitle: strings.tabCrew,
        onBack: () => _back(context),
        actions: [
          if (hasContent && member != null && pair != null)
            AppIconButton(
              icon: AppIcons.more,
              semanticLabel: strings.memberMoreLabel(member.firstName),
              onPressed: () => _openMenu(
                context,
                pair: pair,
                member: member,
                group: group,
                blocked: blocked,
              ),
            ),
        ],
      ),
      body: LoadView(
        hasContent: hasContent,
        failed: failed,
        // Once something failed, only its own retry counts as working.
        working: failed
            ? (crewFailed && crew.isLoading) ||
                  (blockFailed && blockRead.isLoading)
            : (crew?.isLoading ?? true) || (blockRead?.isLoading ?? false),
        onRefresh: groupId == null ? null : () => _refresh(ref, groupId, pair),
        content: (context) {
          if (member == null) {
            return AppCenteredBody(
              child: EmptyState(
                title: strings.memberGoneTitle,
                message: strings.memberGoneMessage,
              ),
            );
          }
          final zone = ref.read(phoneTimeZoneProvider);
          final today = PhoneToday.of(ref.read(clockProvider), zone).day;
          return MemberPage(
            member: member,
            groupName: group!.name,
            next: NextBirthday.of(
              month: member.birthMonth,
              day: member.birthDay,
              today: today,
            ),
            today: today,
            blocked: blocked,
            unblocking: block?.sending ?? false,
            onUnblock: () => unawaited(
              unblockMember(
                context,
                pair: pair!,
                name: member.firstName,
                toasts: ToastHost.maybeOf(context),
              ),
            ),
          );
        },
        loading: (context) => const MemberSkeleton(),
        failure: (context, {required onRetry, required retrying}) =>
            AppCenteredBody(
              child: ErrorState(
                title: strings.memberLoadFailedTitle,
                message: strings.memberLoadFailedMessage,
                retrying: retrying,
                onRetry: onRetry,
              ),
            ),
        // Whatever isn't here yet: what failed, or what ran too long.
        onRetry: () {
          if (groupId != null && !(crew?.hasValue ?? false)) {
            ref.invalidate(crewGroupProvider(groupId));
          }
          if (pair != null && !(blockRead?.hasValue ?? false)) {
            ref.invalidate(isBlockedProvider(pair));
          }
        },
      ),
    );
  }

  /// A pull down: the group and the block again, throwing when either
  /// fails, so the toast says so and what shows stays.
  static Future<void> _refresh(
    WidgetRef ref,
    String groupId,
    MemberPair? pair,
  ) async {
    await Future.wait([
      ref.refresh(crewGroupProvider(groupId).future),
      if (pair != null) ref.refresh(isBlockedProvider(pair).future),
    ]);
  }

  /// Back to Crew: the screen under this one, or the Crew tab when nothing
  /// is under it.
  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.crew);
    }
  }

  /// The More menu: Block, unless they are [blocked], and Report, each
  /// asking first.
  static void _openMenu(
    BuildContext context, {
    required MemberPair pair,
    required CrewMember member,
    required CrewGroup group,
    required bool blocked,
  }) {
    final toasts = ToastHost.maybeOf(context);
    final name = member.firstName;
    unawaited(
      showMemberMenu(
        context,
        name: name,
        blocked: blocked,
        onBlock: () => unawaited(
          askAndBlockMember(
            context,
            pair: pair,
            name: name,
            groupName: group.name,
            toasts: toasts,
          ),
        ),
        onReport: () => unawaited(
          askAndReportMember(context, pair: pair, name: name, toasts: toasts),
        ),
      ),
    );
  }
}
