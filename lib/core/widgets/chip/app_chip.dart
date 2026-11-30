import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../motion/pressable.dart';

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
       onTap = null;

  final String label;
  final AppChipTone tone;
  final bool compact;
  final bool showCheck;
  final bool tag;

  /// Only a chip on an event card may be tapped, to open the RSVP
  /// choices. It gets a `tap-min` target.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (ground, ink) = switch (tone) {
      AppChipTone.positive => (c.mintTint, c.mintInk),
      AppChipTone.pending => (c.sunnyTint, c.sunnyInk),
      AppChipTone.needsYou => (c.coralTint, c.coralInk),
      AppChipTone.neutral => (c.fill, c.textMuted),
    };
    final style = tag
        ? AppTextStyles.micro
        : compact
        ? AppTextStyles.captionStrong
        : AppTextStyles.label;
    final chip = DecoratedBox(
      decoration: BoxDecoration(
        color: ground,
        borderRadius: BorderRadius.circular(AppRadii.radiusPill),
      ),
      child: ConstrainedBox(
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
      ),
    );
    if (onTap == null) return chip;
    return Pressable(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSizes.tapMin,
          minHeight: AppSizes.tapMin,
        ),
        child: Center(widthFactor: 1, heightFactor: 1, child: chip),
      ),
    );
  }
}
