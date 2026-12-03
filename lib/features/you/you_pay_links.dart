import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/pay_link_row.dart';
import '../money/pay_links.dart';

/// "How friends pay you" on Your profile (MvpYou): Venmo, Cash App and
/// Zelle, always all three, each with its handle as friends see it, or
/// "Not added" and Add, which opens Edit profile ([onAdd]).
class YouPayLinks extends StatelessWidget {
  const YouPayLinks({super.key, required this.links, required this.onAdd});

  final PayLinks links;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    Widget row(String mark, String title, String? handle) => PayLinkRow(
      mark: mark,
      title: title,
      handle: handle ?? strings.youPayNotAdded,
      action: handle == null ? strings.youPayAdd : null,
      onTap: handle == null ? onAdd : null,
    );
    return AppListGroup(
      label: strings.youPayHeading,
      children: [
        row(
          strings.settlePayVenmoMark,
          strings.settlePayVenmo,
          links.venmoShown,
        ),
        row(
          strings.settlePayCashAppMark,
          strings.settlePayCashApp,
          links.cashAppShown,
        ),
        row(strings.settlePayZelleMark, strings.settlePayZelle, links.zelle),
      ],
    );
  }
}
