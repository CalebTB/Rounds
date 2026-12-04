import 'package:material_ui/material_ui.dart';

import '../../core/links/invite_links.dart';
import '../../l10n/generated/app_localizations.dart';
import 'invite_code_row.dart';
import 'invite_value_row.dart';

/// Invite to group's Link row (MvpCrewInvite; Sprint 13), under the Code
/// row: "Link", the link's end as the board draws it ("…/join/7Q2X"), and
/// Copy (Motion 12), which copies the whole link (`InviteLinks.build`).
/// With no [code] yet, its skeleton; how it waits and wraps is
/// `InviteValueRow`'s. It waits and wraps by the Code row's codes.
class InviteLinkRow extends StatelessWidget {
  const InviteLinkRow({super.key, required this.code});

  final String? code;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final value = code;
    String shown(String code) =>
        strings.crewInviteLinkShown(InviteLinks.joinSegment, code);
    return InviteValueRow(
      label: strings.crewInviteLinkLabel,
      shown: value == null ? null : shown(value),
      copied: value == null ? null : InviteLinks.build(value).toString(),
      copyLabel: strings.crewInviteLinkCopyLabel,
      usual: shown(InviteCodeRow.usualCode),
      widest: shown(InviteCodeRow.widestCode),
    );
  }
}
