import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'held_place.dart';
import 'invite_code_layout.dart';
import 'skeleton_pill.dart';

/// Invite to group's Code row (MvpCrewInvite): "Code" in `body` and
/// `text-muted`, the code in `body-strong`, and Copy (Motion 12), which
/// copies it. Laid out like a list row; put it in an `AppListGroup`.
///
/// With no [code] yet, once the wait passes the quiet start, the code's
/// place shows a skeleton line and Copy's its pill; Copy waits for the
/// code. Copy's place is held at its real size, and the row wraps by the
/// widest a code can be, not by the code, so it is as tall while it waits
/// as once the code lands, at every text size: Share below never moves.
///
/// When the row doesn't fit on one line, at large text sizes or on a small
/// phone, the code and Copy go under the word, and then Copy under the
/// code. The code itself never breaks.
class InviteCodeRow extends StatelessWidget {
  const InviteCodeRow({super.key, required this.code});

  final String? code;

  /// The widest a code can be: six characters (decision 4), each the widest
  /// letter. The row wraps by this. Laid out, never shown.
  static const _widestCode = 'WWWWWW';

  /// Gives the skeleton line a usual code's width: six characters made of
  /// the two a code never uses, so it is never taken for one. Laid out,
  /// never shown.
  static const _usualCode = 'O0O0O0';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final value = code;
    final codeStyle = AppTextStyles.bodyStrong.copyWith(color: c.text);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space4,
          vertical: AppSpacing.space2,
        ),
        child: InviteCodeLayout(
          label: Text(
            strings.inviteCodeLabel,
            style: AppTextStyles.body.copyWith(color: c.textMuted),
          ),
          code: value == null
              ? HeldPlace(
                  over: const _CodeOnItsWay(),
                  child: Text(_usualCode, style: codeStyle),
                )
              : Text(value, style: codeStyle),
          copy: value == null
              ? const QuietStart(
                  child: SkeletonPill(button: CopyButton(text: _usualCode)),
                )
              : CopyButton(
                  text: value,
                  semanticLabel: strings.inviteCopyCodeLabel,
                ),
          room: HeldPlace(child: Text(_widestCode, style: codeStyle)),
        ),
      ),
    );
  }
}

/// The code's skeleton line, in the code's own place. Screen readers hear
/// "Loading" once.
class _CodeOnItsWay extends StatelessWidget {
  const _CodeOnItsWay();

  @override
  Widget build(BuildContext context) {
    return QuietStart(
      child: Semantics(
        container: true,
        liveRegion: true,
        label: AppLocalizations.of(context).loadingLabel,
        child: const SkeletonText(
          style: AppTextStyles.bodyStrong,
          widthFactor: 1,
        ),
      ),
    );
  }
}
