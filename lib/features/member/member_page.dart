import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../birthday/plan/member_birthday_plan.dart';
import '../crew/crew_group.dart';
import '../crew/next_birthday.dart';
import 'member_blocked_banner.dart';
import 'member_header.dart';

/// A member's profile in one scroll (MvpMember): their header, `space-3`
/// under the top bar and `space-1` in from the screen's margins; the
/// Blocked banner while you have blocked them (MvpMemberBlocked); and
/// their birthday, each `space-4` under what is above it, with Open the
/// birthday plan in its card while one is open for them
/// (`MemberBirthdayPlanCard`, V2BdayMember); then, on someone
/// else's profile, their pay links and "Between you two" ([money],
/// `MemberMoney`), blocked or not, as MvpMemberBlocked draws them.
///
/// The banner opens under the header as the block lands and folds away as
/// the unblock does (`Unfold`); with Reduce Motion on it crossfades.
class MemberPage extends StatelessWidget {
  const MemberPage({
    super.key,
    required this.member,
    required this.groupName,
    required this.next,
    required this.today,
    required this.blocked,
    required this.unblocking,
    required this.onUnblock,
    this.money,
  });

  final CrewMember member;
  final String groupName;

  /// Their next birthday; null while they have none yet (Sprint 18), and
  /// then no birthday card shows.
  final NextBirthday? next;
  final CalendarDay today;
  final bool blocked;
  final bool unblocking;
  final VoidCallback onUnblock;

  /// Their pay links and your balance with them; null on your own.
  final Widget? money;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space1,
                  AppSpacing.space3,
                  AppSpacing.space1,
                  0,
                ),
                child: MemberHeader(member: member, groupName: groupName),
              ),
              Unfold(
                open: blocked,
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.space4),
                  child: MemberBlockedBanner(
                    name: member.firstName,
                    unblocking: unblocking,
                    onUnblock: onUnblock,
                  ),
                ),
              ),
              if (next case final next?)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.space4),
                  child: MemberBirthdayPlanCard(
                    personId: member.id,
                    firstName: member.firstName,
                    next: next,
                    today: today,
                  ),
                ),
              ?money,
            ],
          ),
        ),
      ],
    );
  }
}
