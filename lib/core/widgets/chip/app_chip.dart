import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../layout/tap_slop.dart';
import '../motion/kept_tween.dart';
import '../motion/pressable.dart';
import '../motion/reduce_motion.dart';

/// What a chip reports. The word carries the meaning; the colour backs it
/// up (Chip README, Status).
enum AppChipTone {
  /// Going, Paid, Done: `mint-tint` with `mint-ink`.
  positive,

  /// Maybe, Pending: `sunny-tint` with `sunny-ink`.
  pending,

  /// Reply, You owe: `coral-tint` with `coral-ink`.
  needsYou,

  /// Can't go, Past: `fill` with `text-muted`.
  neutral,
}

/// A word or two of status on a tinted pill. Chips report; they are not
/// buttons, except on an event card on Home, where your answer's chip
/// opens the RSVP choices again (set 2's build notes, "tapping the chip
/// reopens the choices"; MvpHome and Motion 5 draw it as a button). The
/// Chip README's one tappable chip, Reply, is the same case.
///
/// Standard chips are at least `chip-md` tall in `label`; [compact] ones
/// `chip-sm` in `caption-strong`. Your own Going (and Paid) adds a check, so
/// it differs by shape too. Chips never wrap or truncate: keep the words
/// short.
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.tone = AppChipTone.neutral,
    this.compact = false,
    this.showCheck = false,
    this.onTap,
    this.landing,
    this.easesTone = false,
  }) : tag = false;

  /// A tag that names an event's type above its title: compact, `micro`,
  /// uppercase.
  const AppChip.tag({
    super.key,
    required this.label,
    this.tone = AppChipTone.neutral,
  }) : tag = true,
       compact = true,
       showCheck = false,
       onTap = null,
       landing = null,
       easesTone = false;

  final String label;
  final AppChipTone tone;
  final bool compact;
  final bool showCheck;
  final bool tag;

  /// Only a chip on an event card may be tapped, to open the RSVP
  /// choices. It takes taps from a `tap-min` square around it, but lays
  /// out at its own size (`TapSlop`), so it never makes its card taller.
  final VoidCallback? onTap;

  /// How far the chip has landed, 0 to 1, as Home's answer chip does when
  /// you first answer (Motion 5, "chip lands"): its pill grows from
  /// nothing on `easePop` while its words fade in, never scaled, since
  /// text never changes size in a motion. Null for a chip that is there.
  final Animation<double>? landing;

  /// Whether a change of [tone] eases the ground and ink over
  /// `durationFast` (on `easeSettle`, the token nearest the board's
  /// `ease`) rather than snapping, as Home's answer chip recolours when
  /// you change your answer (Motion 5's Home card).
  final bool easesTone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tone = switch (this.tone) {
      AppChipTone.positive => (c.mintTint, c.mintInk),
      AppChipTone.pending => (c.sunnyTint, c.sunnyInk),
      AppChipTone.needsYou => (c.coralTint, c.coralInk),
      AppChipTone.neutral => (c.fill, c.textMuted),
    };
    final Widget chip;
    if (easesTone) {
      final ease = ReduceMotion.plan(
        context,
        duration: AppDurations.durationFast,
        curve: AppEasing.easeSettle,
      );
      chip = KeptTween<(Color, Color)>(
        tween: _ToneTween(end: tone),
        duration: ease.duration,
        curve: ease.curve,
        builder: (context, tone, _) => _face(tone.$1, tone.$2),
      );
    } else {
      chip = _face(tone.$1, tone.$2);
    }
    if (onTap == null) return chip;
    // A `tap-min` target that adds no height: the chip lays out at its
    // own size and takes taps from the square around it.
    return TapSlop(
      child: Pressable(onTap: onTap, child: chip),
    );
  }

  /// How wide a chip saying [label] lays out here, at the phone's text
  /// size and Bold Text: its words on one line, its side padding and its
  /// check. Chips never wrap or truncate (Chip README), so a row with too
  /// little room moves the chip, never squeezes it; this says when
  /// (Sprint 16.7). Not for tags.
  static double widthOf(
    BuildContext context,
    String label, {
    bool compact = false,
    bool showCheck = false,
  }) {
    var style = DefaultTextStyle.of(
      context,
    ).style.merge(_styleOf(tag: false, compact: compact));
    if (MediaQuery.boldTextOf(context)) {
      style = style.withBoldText;
    }
    final painter = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final words = painter.width;
    painter.dispose();
    final side = compact ? AppSpacing.space2 : AppSpacing.space3;
    final check = showCheck ? AppSizes.iconSm + AppSpacing.space1 : 0.0;
    return words + 2 * side + check;
  }

  static TextStyle _styleOf({required bool tag, required bool compact}) => tag
      ? AppTextStyles.micro
      : compact
      ? AppTextStyles.captionStrong
      : AppTextStyles.label;

  /// The pill on [ground] with its words in [ink]; while [landing], the
  /// pill grows from nothing and the words fade in at full size.
  Widget _face(Color ground, Color ink) {
    final style = _styleOf(tag: tag, compact: compact);
    final pill = BoxDecoration(
      color: ground,
      borderRadius: BorderRadius.circular(AppRadii.radiusPill),
    );
    final words = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: compact ? AppSizes.chipSm : AppSizes.chipMd,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? AppSpacing.space2 : AppSpacing.space3,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.space1,
          children: [
            if (showCheck)
              AppIcon(AppIcons.check, color: ink, size: AppSizes.iconSm),
            Text(
              tag ? label.toUpperCase() : label,
              maxLines: 1,
              softWrap: false,
              style: style.copyWith(color: ink),
            ),
          ],
        ),
      ),
    );
    final landing = this.landing;
    if (landing == null) return DecoratedBox(decoration: pill, child: words);
    return AnimatedBuilder(
      animation: landing,
      child: words,
      builder: (context, words) {
        final t = AppEasing.easePop.transform(landing.value);
        return Stack(
          children: [
            Positioned.fill(
              child: Transform.scale(
                scale: t,
                child: DecoratedBox(decoration: pill),
              ),
            ),
            Opacity(opacity: t.clamp(0.0, 1.0), child: words),
          ],
        );
      },
    );
  }
}

/// A chip's ground and ink, eased together.
class _ToneTween extends Tween<(Color, Color)> {
  _ToneTween({super.end});

  @override
  (Color, Color) lerp(double t) =>
      (Color.lerp(begin!.$1, end!.$1, t)!, Color.lerp(begin!.$2, end!.$2, t)!);
}
