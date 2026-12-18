import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/clock_provider.dart';
import '../../../core/clock/phone_today.dart';
import '../../../core/clock/time_zone_provider.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../birthday_models.dart';
import '../plan/birthday_plan_words.dart';
import 'home_birthday_card_frame.dart';

/// Home's card for a friend's open plan (V2BdayHome, Builds 7), from the
/// plan's opening until the day: the gift in `coral-ink` on `coral-tint`,
/// "Tue, Dec 15 · in 2 weeks" in `text-muted`, "Priya's birthday", its
/// line, and Open the birthday plan, which pushes the plan inside Home
/// (Motion 10).
///
/// Its line is the board's from `bday-2` on: "Sign the card, look at the
/// wishlist or chip in on a gift. Priya can't see any of it." (`bday-3`'s
/// Decided 7 keeps the chip-in in it), and once you have signed, "You
/// signed the card. Priya can't see any of it."
class HomeHeadsUpCard extends ConsumerWidget {
  const HomeHeadsUpCard({super.key, required this.birthday});

  final HeadsUp birthday;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final plan = birthday.plan;
    final today = PhoneToday.of(
      ref.watch(clockProvider),
      ref.watch(phoneTimeZoneProvider),
    ).day;
    final day = plan.birthday.toDateTime();
    return HomeBirthdayCardFrame(
      icon: AppIcons.gift,
      tint: c.coralTint,
      ink: c.coralInk,
      eyebrow: strings.birthdayHomeHeadsUpEyebrow(
        day,
        strings.birthdayWhen(today.daysUntil(plan.birthday)),
      ),
      eyebrowInk: c.textMuted,
      title: strings.birthdayPlanTitle(plan.personName),
      detail: Text(
        plan.youSigned
            ? strings.birthdayHomeHeadsUpSignedLine(plan.personName)
            : strings.birthdayHomeHeadsUpLine(plan.personName),
        style: AppTextStyles.callout.copyWith(color: c.textMuted),
      ),
      action: strings.birthdayOpenPlan,
      onAction: () => unawaited(
        context.push(AppRoutes.birthdayPlan(AppRoutes.home, plan.id)),
      ),
    );
  }
}
