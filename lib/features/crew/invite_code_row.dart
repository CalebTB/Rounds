import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import 'invite_value_row.dart';

/// Invite to group's Code row (MvpCrewInvite): "Code", the code, and Copy
/// (Motion 12), which copies it. With no [code] yet, its skeleton; how it
/// waits and wraps is `InviteValueRow`'s.
class InviteCodeRow extends StatelessWidget {
  const InviteCodeRow({super.key, required this.code});

  final String? code;

  /// The widest a code can be: six characters (decision 4), each the widest
  /// letter. The row wraps by this. Laid out, never shown.
  static const widestCode = 'WWWWWW';

  /// Gives the skeleton line a usual code's width: six characters made of
  /// the two a code never uses, so it is never taken for one. Laid out,
  /// never shown.
  static const usualCode = 'O0O0O0';

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return InviteValueRow(
      label: strings.inviteCodeLabel,
      shown: code,
      copied: code,
      copyLabel: strings.inviteCopyCodeLabel,
      usual: usualCode,
      widest: widestCode,
    );
  }
}
