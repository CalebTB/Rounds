import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/links/invite_links.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Invite to group's QR (MvpCrewInvite; Sprint 13): the hero card, and in
/// it the QR on its own `surface` tile, `space-3` inside a `radius-md`
/// corner, drawn from the invite link (`InviteLinks.build`), so a phone's
/// camera opens the same place as the link; "Scan with a phone camera"
/// under it in `footnote` and `text-muted`.
///
/// The modules are `plum` on `surface`, as the board draws them: dark on
/// the light ground, so a camera reads them. The tile keeps the light
/// theme in both (`KeepLight`, the board's `data-theme="light"`), so in
/// dark it is still deep plum on white. The QR is square and as wide
/// as the card lets it be, up to the board's size; on a small phone it
/// shrinks with the card and never overflows it.
///
/// With no [code] yet, once the wait passes the quiet start, the QR's
/// place shows a skeleton square of the same size.
class InviteQrCard extends StatelessWidget {
  const InviteQrCard({super.key, required this.code, required this.groupName});

  final String? code;

  /// For what a screen reader hears: "QR code to join The Usuals".
  final String? groupName;

  /// The widest the QR is drawn: the board's `calc(var(--avatar-lg) * 2.5)`.
  static const _boardSide = AppSizes.avatarLg * 2.5;

  static String _link(String code) => InviteLinks.build(code).toString();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return AppCard(
      kind: AppCardKind.hero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space1,
        children: [
          KeepLight(child: Builder(builder: _tile)),
          Text(
            strings.crewInviteLinkQrHint,
            textAlign: TextAlign.center,
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
        ],
      ),
    );
  }

  /// The QR on its own tile, in the light theme's colours.
  Widget _tile(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final value = code;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.radiusMd),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space3),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _boardSide),
          child: AspectRatio(
            aspectRatio: 1,
            child: value == null
                ? QuietStart(
                    child: LayoutBuilder(
                      builder: (context, box) =>
                          SkeletonBlock(height: box.maxHeight),
                    ),
                  )
                : QrImageView(
                    // Keyed by its link, so a new link draws anew.
                    key: ValueKey(_link(value)),
                    data: _link(value),
                    padding: EdgeInsets.zero,
                    backgroundColor: c.surface,
                    eyeStyle: QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: c.plum,
                    ),
                    dataModuleStyle: QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: c.plum,
                    ),
                    semanticsLabel: groupName == null
                        ? strings.crewInviteLinkQrHint
                        : strings.crewInviteLinkQrLabel(groupName!),
                  ),
          ),
        ),
      ),
    );
  }
}
