import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/group_plus_now.dart';
import '../money/pass_cost_words.dart';
import '../money/pay_links.dart';
import '../money/pay_links_card.dart';
import 'balance_header.dart';
import 'balance_items_card.dart';
import 'balance_view.dart';
import 'mark_paid_controller.dart';
import 'settle_words.dart';

/// Settle up in one scroll (MvpSettle): "You owe Jordan $18", the shares
/// you owe them `space-4` under it, "Pay Jordan with" and their pay links
/// `space-5` under those, Mark as paid `space-4` under them, and the line
/// under it `space-2` down and `space-4` in.
///
/// Venmo and Cash App open with the total and the shares' notes filled in;
/// Copy copies Zelle's handle (`PayLinksCard`). Mark as paid takes the
/// loader once it is slow (Motion 6). Offline, all of them are off.
///
/// With a Rounds+ pass's share among them, the line says they have Rounds+
/// either way (V2PlusSettle), while the group does.
class SettlePage extends StatelessWidget {
  const SettlePage({
    super.key,
    required this.view,
    required this.paid,
    required this.onMark,
  });

  final BalanceView view;
  final MarkPaidState paid;
  final VoidCallback onMark;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final links = view.links ?? const PayLinks.none();
    final cents = view.cents;
    final howToPay = strings.settleCaption(links, cents, view.name);
    Widget caption(String line) => Text(
      line,
      textAlign: TextAlign.center,
      style: AppTextStyles.caption.copyWith(color: c.textMuted),
    );
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BalanceHeader(
                personId: view.personId,
                name: view.name,
                color: view.color,
                line: strings.settleYouOwe(view.name),
                cents: cents,
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space4),
                child: BalanceItemsCard(
                  items: view.items,
                  groupName: view.groupName,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space5),
                child: PayLinksCard(
                  name: view.name,
                  links: links,
                  label: strings.settlePayWith(view.name),
                  amountCents: cents,
                  note: strings.payNote(view.items),
                  enabled: view.online,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space4),
                child: AppButton(
                  label: strings.settleMarkPaid,
                  loadingLabel: strings.settleMarkingPaid,
                  loading: paid.marking && paid.slow,
                  onPressed: view.online ? onMark : null,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space4,
                  AppSpacing.space2,
                  AppSpacing.space4,
                  0,
                ),
                child: view.hasPass
                    ? GroupPlusNow(
                        groupId: view.groupId,
                        builder: (context, hasPlus) => caption(
                          hasPlus ? strings.passCostEitherWay : howToPay,
                        ),
                      )
                    : caption(howToPay),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
