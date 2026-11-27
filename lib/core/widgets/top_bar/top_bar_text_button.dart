import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/pressable.dart';

/// A word in the form top bar: Cancel on the left in `callout` and
/// `text-muted`, or the confirming action on the right in `callout-strong`,
/// `text-subtle` until the form can be saved (TopBar README).
class TopBarTextButton extends StatelessWidget {
  const TopBarTextButton.cancel({
    super.key,
    required this.label,
    required this.onTap,
  }) : confirms = false;

  const TopBarTextButton.confirm({
    super.key,
    required this.label,
    required this.onTap,
  }) : confirms = true;

  final String label;

  /// Null while the form can't be saved yet.
  final VoidCallback? onTap;
  final bool confirms;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = confirms
        ? AppTextStyles.calloutStrong.copyWith(
            color: onTap == null ? c.textSubtle : c.text,
          )
        : AppTextStyles.callout.copyWith(color: c.textMuted);
    return Pressable(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSizes.tapMin,
          minHeight: AppSizes.tapMin,
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(label, style: style, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
