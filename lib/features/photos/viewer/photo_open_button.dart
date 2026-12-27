import 'package:material_ui/material_ui.dart';

import '../../../core/theme/photo_open_amounts.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// One of the two buttons under the open photo, Save and Share
/// (V2PhotoOpen): `fill` with `text`, `radius-md`, at least `button-md`
/// tall, its [icon] `space-2` before its [label] in `callout-strong`. It
/// takes the width it is given, so the two share the row evenly.
///
/// When [icon] changes, as Save's does to a check once the photo is saved
/// (V2PhotoSaved), the new one pops in from `checkPopFrom` on `easePop` in
/// `durationFast` (Motion 55, "Save becomes a check"); the label changes
/// with it and never changes size. With Reduce Motion on the icon fades.
///
/// A null [onPressed] turns the press off and keeps the look, for Save
/// once it has saved.
class PhotoOpenButton extends StatelessWidget {
  const PhotoOpenButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.keepsLook = false,
  });

  final AppIcons icon;
  final String label;
  final VoidCallback? onPressed;

  /// Whether it looks ready with no [onPressed], as "Saved" does: it has
  /// nothing left to do, which isn't the same as not being able to.
  final bool keepsLook;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ink = onPressed == null && !keepsLook ? c.textSubtle : c.text;
    final pops = !ReduceMotion.isOn(context);
    return Pressable(
      onTap: onPressed,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.fill,
          borderRadius: BorderRadius.circular(AppRadii.radiusMd),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.buttonMd),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space3,
              vertical: AppSpacing.space2,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppSpacing.space2,
              children: [
                KeptSwitcher(
                  duration: AppDurations.durationFast,
                  switchInCurve: pops
                      ? AppEasing.easePop
                      : AppEasing.easeSettle,
                  switchOutCurve: AppEasing.easeSettle,
                  transitionBuilder: (child, run) => FadeTransition(
                    opacity: run,
                    child: pops
                        ? ScaleTransition(
                            scale: run.drive(
                              Tween(
                                begin: PhotoOpenAmounts.checkPopFrom,
                                end: 1,
                              ),
                            ),
                            child: child,
                          )
                        : child,
                  ),
                  child: AppIcon(
                    icon,
                    key: ValueKey(icon),
                    size: AppSizes.iconSm,
                    color: ink,
                  ),
                ),
                Flexible(
                  child: WidestWordFits(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.calloutStrong.copyWith(color: ink),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
