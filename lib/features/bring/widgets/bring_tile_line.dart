import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'bring_tile_look.dart';
import 'bring_tile_motion.dart';

/// The bottom line of a bring list tile, for its [look] (MvpBring,
/// MvpBringMine): Claim as the small `fill` button; "Still open"; a
/// friend's face and first name; or your face, "You" and Undo as the
/// small `surface` button, at either end of the line.
///
/// It is given the tile's width, and is at least as tall as a small
/// button's tap target (`tap-min`) whichever look it has, its parts
/// centred in it, so a row of tiles keeps its height when every Claim
/// turns to "Still open" (Motion 20: "Tiles keep their places when you
/// claim, so nothing jumps"). The words beside the buttons are left to
/// the tile's own label for a screen reader; the buttons say themselves.
/// Claim gives the success haptic and Undo a light one (Motion 20).
class BringTileLine extends StatelessWidget {
  const BringTileLine({
    super.key,
    required this.look,
    required this.face,
    required this.name,
    required this.onClaim,
    required this.onUndo,
    required this.popFace,
  });

  final BringTileLook look;
  final AvatarPerson? face;
  final String? name;
  final VoidCallback? onClaim;
  final VoidCallback? onUndo;

  /// Whether your face pops in, on the claim that made this tile yours.
  final bool popFace;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final Widget line = switch (look) {
      BringTileLook.claimable => Align(
        alignment: AlignmentDirectional.centerStart,
        child: AppButton(
          label: strings.bringClaim,
          size: AppButtonSize.small,
          tone: AppButtonTone.secondary,
          onPressed: _withHaptic(onClaim, HapticFeedback.successNotification),
        ),
      ),
      BringTileLook.stillOpen => ExcludeSemantics(
        child: _Muted(strings.bringStillOpen),
      ),
      BringTileLook.friends => ExcludeSemantics(
        child: _Who(face: face, name: name ?? '', popFace: false),
      ),
      // The line's whole width, so Undo can sit at its end.
      BringTileLook.yours => SizedBox(
        width: double.infinity,
        child: Wrap(
          // At either end of the line while they fit; Undo under your face
          // once they don't, at the largest text.
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.space2,
          runSpacing: AppSpacing.space2,
          children: [
            ExcludeSemantics(
              child: _Who(face: face, name: strings.bringYou, popFace: popFace),
            ),
            AppButton(
              label: strings.bringUndo,
              size: AppButtonSize.small,
              tone: AppButtonTone.surface,
              onPressed: _withHaptic(onUndo, HapticFeedback.lightImpact),
            ),
          ],
        ),
      ),
    };
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
      child: Align(alignment: AlignmentDirectional.centerStart, child: line),
    );
  }

  static VoidCallback? _withHaptic(
    VoidCallback? action,
    Future<void> Function() haptic,
  ) {
    if (action == null) return null;
    return () {
      unawaited(haptic());
      action();
    };
  }
}

/// A face at `avatar-xs` and a name in `footnote`, `space-2` apart.
class _Who extends StatelessWidget {
  const _Who({required this.face, required this.name, required this.popFace});

  final AvatarPerson? face;
  final String name;
  final bool popFace;

  @override
  Widget build(BuildContext context) {
    final person = face;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space2,
      children: [
        if (person != null)
          BringFacePop(
            pop: popFace,
            child: AppAvatar(
              name: person.name,
              color: person.color,
              photo: person.photo,
              personId: person.id,
              size: AvatarSize.xs,
            ),
          ),
        Flexible(child: _Muted(name)),
      ],
    );
  }
}

/// [text] in `footnote`, `text-muted`.
class _Muted extends StatelessWidget {
  const _Muted(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTextStyles.footnote.copyWith(color: context.colors.textMuted),
  );
}
