import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import 'invite_code_text.dart';
import 'invite_value_row.dart';

/// Invite to group's Code row (MvpCrewInvite): "Code", the code, and Copy
/// (Motion 12), which copies it. An eight-character code shows as two
/// groups of four and copies plain (`InviteCodeText`). With no [code] yet, its skeleton; how it
/// waits and wraps is `InviteValueRow`'s.
class InviteCodeRow extends StatelessWidget {
  const InviteCodeRow({super.key, required this.code});

  final String? code;

  /// The widest a code can be: eight characters (Sprint 16; six before,
  /// decision 4), each the widest letter. The row wraps by this, as it is
  /// shown. Laid out, never shown.
  static const widestCode = 'WWWWWWWW';

  /// Gives the skeleton line a usual code's width: eight characters made
  /// of the two a code never uses, so it is never taken for one. Laid out,
  /// never shown.
  static const usualCode = 'O0O0O0O0';

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final value = code;
    return InviteValueRow(
      label: strings.inviteCodeLabel,
      shown: value == null ? null : InviteCodeText.shown(value),
      copied: value,
      copyLabel: strings.inviteCopyCodeLabel,
      usual: InviteCodeText.shown(usualCode),
      widest: InviteCodeText.shown(widestCode),
    );
  }
}
