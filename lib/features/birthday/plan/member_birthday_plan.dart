import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/calendar_day.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/setup/setup_gate.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../crew/next_birthday.dart';
import '../../member/member_birthday_card.dart';
import '../birthday_models.dart';
import '../birthday_providers.dart';

/// A friend's birthday on their profile (MvpMember), and while a plan is
/// open for them, through its 7 days after (V2BdayMember, Builds 6): the
/// date tile turns the birthday's, and under the date, in the same card,
/// Open the birthday plan, a medium `primary` button with the gift, the
/// card's width, over "Priya can't see the plan." in `footnote` and
/// `text-muted`, centred, `space-3` apart. The button pushes the plan over
/// the profile inside Crew (Motion 10), its back naming them.
///
/// With no open plan, or while plans are read, it is their birthday card
/// as before.
class MemberBirthdayPlanCard extends ConsumerWidget {
  const MemberBirthdayPlanCard({
    super.key,
    required this.personId,
    required this.firstName,
    required this.next,
    required this.today,
  });

  final String personId;
  final String firstName;
  final NextBirthday next;
  final CalendarDay today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupId = ref.watch(currentGroupIdProvider);
    final plans = groupId == null
        ? const <BirthdayPlan>[]
        : ref.watch(openBirthdayPlansProvider(groupId)).value ??
              const <BirthdayPlan>[];
    final plan = plans.where((plan) => plan.personId == personId).firstOrNull;
    if (plan == null) return MemberBirthdayCard(next: next, today: today);
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return MemberBirthdayCard(
      next: next,
      today: today,
      planned: true,
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space3,
        children: [
          AppButton(
            label: strings.birthdayOpenPlan,
            icon: AppIcons.gift,
            size: AppButtonSize.medium,
            onPressed: () => unawaited(
              context.push(
                AppRoutes.birthdayPlan(AppRoutes.crewMember(personId), plan.id),
              ),
            ),
          ),
          Text(
            strings.birthdayCantSeePlan(firstName),
            textAlign: TextAlign.center,
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
        ],
      ),
    );
  }
}
