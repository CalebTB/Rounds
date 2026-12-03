import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'pay_link_actions.dart';
import 'pay_link_row.dart';
import 'pay_links.dart';

/// One person's pay links (MvpSettle's "Pay Jordan with"): Venmo and Cash
/// App each with Open, Zelle with Copy, only the ones they gave, in a list
/// group under [label]. With none, one line says so in their place
/// (MvpMemberNoPay: "No pay links yet").
///
/// Open opens the link, with [amountCents] and [note] filled in when there
/// is an amount (`openPayLink`, `PayLinkTargets`); Copy copies the Zelle
/// handle and says so in a toast (`copyZelle`).
///
/// With [enabled] false, as while offline, Open and Copy show their
/// disabled look and can't be tapped.
class PayLinksCard extends ConsumerWidget {
  const PayLinksCard({
    super.key,
    required this.name,
    required this.links,
    this.label,
    this.amountCents,
    this.note = '',
    this.enabled = true,
  });

  /// Their first name.
  final String name;
  final PayLinks links;

  /// The heading over the group, such as "Pay Jordan with".
  final String? label;

  /// What is owed, for the links and the Copy toast; null for none.
  final int? amountCents;

  /// What it is for, sent with Venmo's link.
  final String note;

  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    if (links.isEmpty) {
      return AppListGroup(
        label: label,
        children: [_NoLinksRow(name: name)],
      );
    }
    final venmo = links.venmoShown;
    final cashApp = links.cashAppShown;
    final zelle = links.zelle;
    return AppListGroup(
      label: label,
      children: [
        if (venmo != null)
          PayLinkRow(
            mark: strings.settlePayVenmoMark,
            title: strings.settlePayVenmo,
            handle: venmo,
            action: strings.settlePayOpen,
            onTap: enabled
                ? () => openPayLink(
                    context,
                    ref,
                    strings.settlePayVenmo,
                    links.venmoOpenLink(amountCents, note),
                  )
                : null,
          ),
        if (cashApp != null)
          PayLinkRow(
            mark: strings.settlePayCashAppMark,
            title: strings.settlePayCashApp,
            handle: cashApp,
            action: strings.settlePayOpen,
            onTap: enabled
                ? () => openPayLink(
                    context,
                    ref,
                    strings.settlePayCashApp,
                    links.cashAppOpenLink(amountCents),
                  )
                : null,
          ),
        if (zelle != null)
          PayLinkRow(
            mark: strings.settlePayZelleMark,
            title: strings.settlePayZelle,
            handle: zelle,
            action: strings.settlePayCopy,
            onTap: enabled
                ? () => unawaited(
                    copyZelle(
                      context,
                      name: name,
                      handle: zelle,
                      amountCents: amountCents,
                    ),
                  )
                : null,
          ),
      ],
    );
  }
}

/// The one line in place of the rows when they gave no pay links
/// (MvpMemberNoPay): the link icon on its tile, "No pay links yet" in
/// `body` and `text-muted`, and who can add them in `footnote`.
class _NoLinksRow extends StatelessWidget {
  const _NoLinksRow({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space4,
          vertical: AppSpacing.space2,
        ),
        child: Row(
          spacing: AppSpacing.space3,
          children: [
            const AppRowIcon(AppIcons.link),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    strings.settleNoPayLinks,
                    style: AppTextStyles.body.copyWith(color: c.textMuted),
                  ),
                  Text(
                    strings.settleNoPayLinksDetail(name),
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
