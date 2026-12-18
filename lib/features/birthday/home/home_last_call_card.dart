import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../birthday_models.dart';
import 'birthday_signer_faces.dart';
import 'home_birthday_card_frame.dart';

/// Home's card the day before, for someone who hasn't signed
/// (V2BdayHomeLast, Builds 7): the pencil in `coral-ink` on `coral-tint`,
/// "Tomorrow · Tue, Dec 15" in `coral-ink`, "Priya's card goes out
/// tomorrow", the signers' faces `space-2` before "5 of 7 have signed. You
/// haven't yet." in `footnote` and `text-muted`, then Sign the card
/// (`AppRoutes.birthdaySign`, Part C) and Open the birthday plan, each
/// pushed inside Home (Motion 10).
///
/// Once the faces and the line no longer fit side by side, as at the
/// largest text on a small phone, the line goes under the faces
/// (`TextAndEnd`).
class HomeLastCallCard extends StatelessWidget {
  const HomeLastCallCard({super.key, required this.birthday});

  final LastCall birthday;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final plan = birthday.plan;
    return HomeBirthdayCardFrame(
      icon: AppIcons.edit,
      tint: c.coralTint,
      ink: c.coralInk,
      eyebrow: strings.birthdayHomeLastEyebrow(plan.birthday.toDateTime()),
      eyebrowInk: c.coralInk,
      title: strings.birthdayHomeLastTitle(plan.personName),
      detail: TextAndEnd(
        endLeads: true,
        endMaxShare: null,
        beside: AppSpacing.space2,
        underGap: AppSpacing.space2,
        end: BirthdaySignerFaces(signers: birthday.signers),
        text: Text(
          strings.birthdayGroupCardNotSigned(
            plan.signedCount,
            plan.groupSize,
          ),
          style: AppTextStyles.footnote.copyWith(color: c.textMuted),
        ),
      ),
      action: strings.birthdaySignCard,
      onAction: () => unawaited(
        context.push(AppRoutes.birthdaySign(AppRoutes.home, plan.id)),
      ),
      quiet: strings.birthdayOpenPlan,
      onQuiet: () => unawaited(
        context.push(AppRoutes.birthdayPlan(AppRoutes.home, plan.id)),
      ),
    );
  }
}
