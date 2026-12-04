import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'invite_code_layout.dart';

/// One of Invite to group's rows (MvpCrewInvite), the Code row or the Link
/// row: [label] in `body` and `text-muted`, the [shown] value in
/// `body-strong`, and Copy (Motion 12), which copies [copied]. Laid out
/// like a list row, with its hairline above unless it is the first; put it
/// in an `AppListGroup`.
///
/// With no value yet, once the wait passes the quiet start, the value's
/// place shows a skeleton line as wide as [usual] and Copy's its pill;
/// Copy waits for the value. Copy's place is held at its real size, and
/// the row wraps by [widest], the widest the value can be, not by the
/// value, so it is as tall while it waits as once the value lands, at
/// every text size: what is below never moves.
///
/// When the row doesn't fit on one line, at large text sizes or on a small
/// phone, the value and Copy go under the word, and then Copy under the
/// value. The value itself never breaks: a link wider than the whole row,
/// as at the largest text sizes, shrinks to fit (`OneWordFits`), and its
/// line stays a whole line tall, so a shrunk link is as tall as its
/// skeleton, however wide each is.
class InviteValueRow extends StatelessWidget {
  const InviteValueRow({
    super.key,
    required this.label,
    required this.shown,
    required this.copied,
    required this.copyLabel,
    required this.usual,
    required this.widest,
  });

  final String label;

  /// The value as the row shows it, or null while it comes.
  final String? shown;

  /// What Copy puts on the clipboard; null while the value comes.
  final String? copied;

  /// What a screen reader hears for Copy, such as "Copy the code".
  final String copyLabel;

  /// Laid out, never shown: gives the skeleton line a usual value's width.
  final String usual;

  /// Laid out, never shown: the widest the value can be. The row wraps by
  /// it.
  final String widest;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final value = shown;
    final copy = copied;
    final valueStyle = AppTextStyles.bodyStrong.copyWith(color: c.text);
    return RowHairline(
      hasLeading: false,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space4,
            vertical: AppSpacing.space2,
          ),
          child: InviteCodeLayout(
            label: Text(
              label,
              style: AppTextStyles.body.copyWith(color: c.textMuted),
            ),
            code: _FullLine(
              probe: usual.substring(0, 1),
              style: valueStyle,
              child: value == null
                  ? HeldPlace(
                      over: const _ValueOnItsWay(),
                      child: OneWordFits(usual, style: valueStyle),
                    )
                  : OneWordFits(value, style: valueStyle),
            ),
            copy: copy == null
                ? QuietStart(
                    child: SkeletonPill(button: CopyButton(text: usual)),
                  )
                : CopyButton(text: copy, semanticLabel: copyLabel),
            room: HeldPlace(child: OneWordFits(widest, style: valueStyle)),
          ),
        ),
      ),
    );
  }
}

/// [child] on a line held a whole line of [style] tall, by a [probe]
/// character laid out but never shown, so a value shrunk to fit doesn't
/// make the row shorter.
class _FullLine extends StatelessWidget {
  const _FullLine({
    required this.probe,
    required this.style,
    required this.child,
  });

  final String probe;
  final TextStyle style;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: AlignmentDirectional.centerStart,
      children: [
        HeldPlace(child: Text(probe, style: style)),
        child,
      ],
    );
  }
}

/// The value's skeleton line, in the value's own place. Screen readers
/// hear "Loading" once.
class _ValueOnItsWay extends StatelessWidget {
  const _ValueOnItsWay();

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
