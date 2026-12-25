import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/phone_time_zone.dart';
import '../../../core/clock/time_zone_provider.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../event/event_when_words.dart';
import '../birthday_models.dart';
import 'home_birthday_card_frame.dart';

/// Home's card on a friend's birthday (V2BdayHomeToday, Builds 18): the
/// cake in `sunny-ink` on `sunny-tint`, "Today" in `sunny-ink`, "Priya's
/// birthday", then whether the card went out and when it was opened, on
/// this phone's clock: "The card went out with 7 messages. Priya opened it
/// at 9:14 AM." (before she opens it, only the first sentence; with no
/// card, no line). Say happy birthday opens the group's crew chat over
/// Home, as the crew chat card does; Open the birthday plan pushes the
/// plan inside Home (Motion 10).
class HomeFriendTodayCard extends ConsumerWidget {
  const HomeFriendTodayCard({super.key, required this.birthday});

  final FriendToday birthday;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final plan = birthday.plan;
    final line = friendTodayLine(
      strings,
      plan,
      zone: ref.watch(phoneTimeZoneProvider),
      twentyFourHour: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return HomeBirthdayCardFrame(
      icon: AppIcons.cake,
      tint: c.sunnyTint,
      ink: c.sunnyInk,
      eyebrow: strings.birthdayHomeTodayEyebrow,
      eyebrowInk: c.sunnyInk,
      title: strings.birthdayPlanTitle(plan.personName),
      detail: line == null
          ? null
          : Text(
              line,
              style: AppTextStyles.callout.copyWith(color: c.textMuted),
            ),
      action: strings.birthdayHomeSayHappy,
      actionIcon: AppIcons.chatSay,
      onAction: () => unawaited(
        context.push(AppRoutes.crewChatOn(AppRoutes.home, plan.groupId)),
      ),
      quiet: strings.birthdayOpenPlan,
      onQuiet: () => unawaited(
        context.push(AppRoutes.birthdayPlan(AppRoutes.home, plan.id)),
      ),
    );
  }
}

/// The line on a friend's birthday (Builds 18): null with no card.
String? friendTodayLine(
  AppLocalizations strings,
  BirthdayPlan plan, {
  required PhoneTimeZone zone,
  required bool twentyFourHour,
}) {
  if (!plan.sent) return null;
  final sent = strings.birthdayHomeTodaySent(plan.signedCount);
  final opened = plan.openedAt;
  if (opened == null) return sent;
  return strings.birthdayHomeTodayOpened(
    sent,
    plan.personName,
    strings.eventClockTime(
      zone.wallClock(opened),
      twentyFourHour: twentyFourHour,
    ),
  );
}
