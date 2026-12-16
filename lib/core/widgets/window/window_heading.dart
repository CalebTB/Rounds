import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../button/app_icon_button.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';

/// A window's heading, on the blur above it, not inside it: an optional
/// `overline` with its icon in `coral-ink`, a `title-1`, and the close
/// button on the right (Window README, "Heading"; V2WhatsNew).
///
/// The title is a header for screen readers, and the first thing they
/// reach when the window opens. At the largest text the overline wraps
/// beside its icon (V2WhatsNewLarge).
class WindowHeading extends StatelessWidget {
  const WindowHeading({
    super.key,
    required this.title,
    required this.closeLabel,
    required this.onClose,
    this.overline,
    this.overlineIcon,
  });

  final String title;

  /// Already in upper case, as the boards write it.
  final String? overline;
  final AppIcons? overlineIcon;
  final String closeLabel;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final over = overline;
    final icon = overlineIcon;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.space3,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.space1,
            children: [
              if (over != null)
                MergeSemantics(
                  child: Row(
                    spacing: AppSpacing.space1,
                    children: [
                      if (icon != null)
                        AppIcon(
                          icon,
                          size: WhatsNewAmounts.overlineIcon,
                          color: c.coralInk,
                        ),
                      Flexible(
                        child: Text(
                          over,
                          style: AppTextStyles.overline.copyWith(
                            color: c.coralInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Semantics(
                container: true,
                header: true,
                child: Text(
                  title,
                  style: AppTextStyles.title1.copyWith(color: c.text),
                ),
              ),
            ],
          ),
        ),
        AppIconButton(
          icon: AppIcons.close,
          semanticLabel: closeLabel,
          onPressed: onClose,
        ),
      ],
    );
  }
}
