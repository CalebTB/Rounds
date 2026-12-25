import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/clock_provider.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../event/event_tab.dart';
import '../birthday_models.dart';

/// The birthday plan's Group card row (V2BdayPlan, V2BdayPlanAfter,
/// Builds 8 and 20): a `surface` section with the `outline` edge
/// (`radius-md`, `space-4` inside), the pencil on a `bg` `avatar-sm`
/// square with `radius-xs` corners, `space-3` before "Group card" in
/// `headline` over its line in `footnote` and `text-muted`, and the
/// chevron in `text-subtle` at the end.
///
/// Before the card goes out its line says how many have signed and
/// whether you have: "4 of 7 have signed. You haven't yet."; once it has,
/// "Sent with 7 messages · Priya opened it"; after a day nobody signed,
/// that no card went out. It opens signing (`AppRoutes.birthdaySign`,
/// Part C) inside the tab the plan is in (Motion 10), which shows your
/// note, and after the card goes out what it held.
class GroupCardRow extends ConsumerWidget {
  const GroupCardRow({super.key, required this.plan});

  final BirthdayPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final now = ref.watch(clockProvider).now();
    final line = groupCardLine(strings, plan, now: now);
    final tab = EventTab.of(context);
    return AppCard(
      kind: AppCardKind.section,
      onTap: () => unawaited(
        context.push(AppRoutes.birthdaySign(tab.root, plan.id)),
      ),
      semanticLabel: '${strings.birthdayGroupCardTitle}. $line',
      child: ExcludeSemantics(
        child: Row(
          spacing: AppSpacing.space3,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: c.bg,
                borderRadius: BorderRadius.circular(AppRadii.radiusXs),
              ),
              child: SizedBox(
                width: AppSizes.avatarSm,
                height: AppSizes.avatarSm,
                child: Center(
                  child: AppIcon(
                    AppIcons.edit,
                    size: AppSizes.iconSm,
                    color: c.text,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.birthdayGroupCardTitle,
                    style: AppTextStyles.headline.copyWith(color: c.text),
                  ),
                  Text(
                    line,
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),
            AppIcon(
              AppIcons.chevronForward,
              size: AppSizes.iconSm,
              color: c.textSubtle,
            ),
          ],
        ),
      ),
    );
  }
}

/// The Group card row's line for [plan] at [now] (Builds 8 and 20).
String groupCardLine(
  AppLocalizations strings,
  BirthdayPlan plan, {
  required DateTime now,
}) {
  if (plan.sent) {
    return plan.opened
        ? strings.birthdayGroupCardSentOpened(
            plan.signedCount,
            plan.personName,
          )
        : strings.birthdayGroupCardSent(plan.signedCount);
  }
  // A day passed with nobody signed: the card never went (Builds 11).
  final dayOver = !now.isBefore(
    plan.sendsAt.add(const Duration(days: 1)),
  );
  if (dayOver) return strings.birthdayGroupCardNone;
  return plan.youSigned
      ? strings.birthdayGroupCardSigned(plan.signedCount, plan.groupSize)
      : strings.birthdayGroupCardNotSigned(plan.signedCount, plan.groupSize);
}
