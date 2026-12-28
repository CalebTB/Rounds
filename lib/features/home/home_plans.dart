import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../birthday/home/home_birthday_slot.dart';
import '../birthday/home/planned_birthdays.dart';
import '../crew/crew_group.dart';
import '../crew/next_birthday.dart';
import '../events/event_card_opener.dart';
import '../events/event_navigation.dart';
import '../events/event_order.dart';
import '../events/event_summary.dart';
import '../events/going_members.dart';
import '../events/no_plans_state.dart';
import '../money/balance.dart';
import '../pass_split/pass_split_asks_slot.dart';
import '../split/split_offers_slot.dart';
import 'coming_up.dart';
import 'coming_up_section.dart';
import 'home_balances.dart';
import 'home_load.dart';
import 'last_event_section.dart';
import 'new_group_home.dart';
import 'new_group_progress.dart';
import 'up_next_card.dart';

/// Home under its large title, in the [shape] its reads landed in:
///
/// - a group with no event yet: the group card and the two Get started
///   steps (`NewGroupHome`), until the first event exists;
/// - then the soonest upcoming event that isn't cancelled as Up next
///   (MvpHome; `upNextOf`), and the next events under Coming up
///   (`comingUpOf`), date polls still picking a day first, with the
///   group's next birthday, yours included, among them by its day when it
///   is within 30 days (`birthdaysSoon`, Caleb, Dec 2). With
///   only polls there is no Up next, and Coming up holds them (Sprint 7,
///   decision 2). Then Balances, while anything is owed either way
///   (`HomeBalances`, Sprint 10). The host's split offers sit above
///   Coming up (`SplitOffersSlot`, money-1), and the birthday cards
///   under them (`HomeBirthdaySlot`, bday-1), then the group's last event
///   for a week after it (`LastEventSection`, photos-2);
/// - and once every event is over, the Events tab's "No plans yet" with
///   Start an event (Sprint 2, decision 9), centred under the title, the
///   host's split offers and the birthday cards above it; with
///   something still owed from a past event, Balances under it, and the
///   screen starts under the title instead.
///
/// On the first arrival and at a cold start ([arriving]) every block
/// rises in after [wait] (Motions 23 and 25; `ArrivalSchedule`). A new
/// block goes in a `RiseIn` too, or it stands there while the rest rise.
class HomePlans extends ConsumerWidget {
  const HomePlans({
    super.key,
    required this.shape,
    required this.group,
    required this.personId,
    required this.upcoming,
    required this.arriving,
    this.wait = Duration.zero,
    this.savedMoney,
  });

  final HomeShape shape;
  final CrewGroup group;
  final String personId;

  /// In the order they happen; the first not cancelled is Up next.
  final List<EventSummary> upcoming;
  final bool arriving;
  final Duration wait;

  /// The money overview saved with Home's plans, for Balances while its
  /// own read has nothing (Sprint 15, MvpHomeOffline).
  final MoneyOverview? savedMoney;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    switch (shape) {
      case HomeShape.newGroup:
        return NewGroupHome(
          progress: NewGroupProgress.of(group, personId),
          arriving: arriving,
          wait: wait,
        );
      case HomeShape.upNext:
        final soonest = upNextOf(upcoming);
        final zone = ref.watch(phoneTimeZoneProvider);
        // Read here: the card is built again outside this build, for the
        // copy that fades as it grows into its page.
        final today = PhoneToday.of(ref.watch(clockProvider), zone).day;
        final comingUp = comingUpOf(upcoming, soonest);
        // Only a birthday within the month shows (`birthdaySoonDays`), and
        // not one with a birthday card above (bday-1, Builds 7).
        final planned = ref.watch(plannedBirthdayPeopleProvider(group.id));
        final birthday = birthdaysSoon(
          group.members,
          today: today,
        ).where((soon) => !planned.contains(soon.member.id)).firstOrNull;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (soonest != null)
              RiseIn(
                after: wait,
                play: arriving,
                child: EventCardOpener(
                  tabRoot: AppRoutes.home,
                  eventId: soonest.event.id,
                  radius: AppRadii.radiusLg,
                  card: (context, open) => UpNextCard(
                    summary: soonest,
                    going: goingMembers(soonest, group),
                    goingCount: goingHeadcount(soonest, group),
                    today: today,
                    zone: zone,
                    onOpen: open,
                  ),
                ),
              ),
            // These three read on their own, so whether they have cards isn't
            // known yet as the turns are set: they rise with Coming up.
            RiseIn(
              order: soonest == null ? 0 : 1,
              after: wait,
              play: arriving,
              child: SplitOffersSlot(
                groupId: group.id,
                padding: EdgeInsets.only(
                  top: soonest == null ? 0 : AppSpacing.space3,
                ),
              ),
            ),
            RiseIn(
              order: soonest == null ? 0 : 1,
              after: wait,
              play: arriving,
              child: PassSplitAsksSlot(
                groupId: group.id,
                padding: EdgeInsets.only(
                  top: soonest == null ? 0 : AppSpacing.space3,
                ),
              ),
            ),
            RiseIn(
              order: soonest == null ? 0 : 1,
              after: wait,
              play: arriving,
              child: HomeBirthdaySlot(
                groupId: group.id,
                padding: EdgeInsets.only(
                  top: soonest == null ? 0 : AppSpacing.space3,
                ),
              ),
            ),
            RiseIn(
              order: soonest == null ? 0 : 1,
              after: wait,
              play: arriving,
              child: LastEventSection(crew: group),
            ),
            if (comingUp.isNotEmpty || birthday != null)
              RiseIn(
                order: soonest == null ? 0 : 1,
                after: wait,
                play: arriving,
                child: ComingUpSection(
                  events: comingUp,
                  crew: group,
                  personId: personId,
                  today: today,
                  zone: zone,
                  birthday: birthday,
                ),
              ),
            RiseIn(
              order: soonest == null ? 1 : 2,
              after: wait,
              play: arriving,
              child: HomeBalances(crew: group, saved: savedMoney),
            ),
          ],
        );
      case HomeShape.allOver:
        return RiseIn(
          after: wait,
          play: arriving,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SplitOffersSlot(
                groupId: group.id,
                padding: const EdgeInsets.only(bottom: AppSpacing.space6),
              ),
              PassSplitAsksSlot(
                groupId: group.id,
                padding: const EdgeInsets.only(bottom: AppSpacing.space6),
              ),
              HomeBirthdaySlot(
                groupId: group.id,
                padding: const EdgeInsets.only(bottom: AppSpacing.space6),
              ),
              NoPlansState(
                groupName: group.name,
                onStart: () => openNewEvent(context),
              ),
              HomeBalances(crew: group, saved: savedMoney),
            ],
          ),
        );
    }
  }
}
