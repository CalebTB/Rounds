import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../app_icon/app_icon_art.dart';
import '../../app_icon/app_icon_choice.dart';
import '../manage/pass_days.dart';
import '../pass/group_pass.dart';

/// Who the group's Rounds+ is on, on the pass page (V2PlusPass): their
/// face at `avatar-md`, "Rounds+ is on Sam" in `headline`, and since when
/// in `footnote`. The buyer is thanked while it renews.
///
/// Once the buyer has left it says so, and until when it is paid
/// (V2PlusPassLeft). Once their account is gone there is no name: the
/// Rounds mark and "Rounds+ is on" (Decided 17).
class PassBuyerCard extends StatelessWidget {
  const PassBuyerCard({super.key, required this.pass, required this.days});

  final GroupPass pass;
  final PassDays days;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final id = pass.buyerId;
    final name = pass.buyerName;
    final known = id != null && name != null;
    final detail = _detail(strings);
    return AppCard(
      kind: AppCardKind.hero,
      child: MergeSemantics(
        child: Row(
          spacing: AppSpacing.space3,
          children: [
            if (known)
              ExcludeSemantics(
                child: AppAvatar(
                  name: name,
                  color: AvatarColor.forPerson(id),
                  personId: id,
                  size: AvatarSize.md,
                ),
              )
            else
              const AppIconArt(AppIconChoice.standard, size: AppSizes.avatarMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  WidestWordFits(
                    child: Text(
                      pass.isBuyer
                          ? strings.plusPassIsOnYou
                          : known
                          ? strings.plusPassIsOnName(name)
                          : strings.plusPassIsOnNobody,
                      style: AppTextStyles.headline.copyWith(color: c.text),
                    ),
                  ),
                  if (detail != null)
                    Text(
                      detail,
                      style: AppTextStyles.footnote.copyWith(
                        color: c.textMuted,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _detail(AppLocalizations strings) {
    final until = pass.until;
    if (!pass.isBuyer && !pass.buyerInGroup && until != null) {
      final name = pass.buyerName;
      final day = days.short(until);
      return name == null
          ? strings.plusPassPaidUntil(day)
          : strings.plusPassLeft(name, day);
    }
    final since = pass.since;
    if (since == null) return null;
    final day = days.full(since);
    final thanks =
        pass.isBuyer && pass.state == PassState.active && pass.renews;
    return thanks
        ? strings.plusPassSinceThanks(day)
        : strings.plusPassSince(day);
  }
}
