import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../button/app_button.dart';
import '../button/button_tone.dart';

/// A window's buttons, under it (Window README, "Under it"; V2TourOffer):
/// one `button-lg` primary button, and optionally a plain second button
/// under it, `space-2` away, such as Not now, which closes the window as
/// the close button does.
///
/// The second is a `button-md` in `callout-strong`, `text-muted` on no
/// ground (the `quiet` tone), across the full width so all of it takes
/// the tap. Both wrap at large text sizes and never cut a word.
class WindowButtons extends StatelessWidget {
  const WindowButtons({
    super.key,
    required this.label,
    required this.onPressed,
    this.secondLabel,
    this.onSecond,
  }) : assert(
         (secondLabel == null) == (onSecond == null),
         'A second button has both its words and what it does.',
       );

  final String label;
  final VoidCallback onPressed;

  /// The plain second button's words, or null for none.
  final String? secondLabel;
  final VoidCallback? onSecond;

  @override
  Widget build(BuildContext context) {
    final second = secondLabel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space2,
      children: [
        AppButton(label: label, onPressed: onPressed),
        if (second != null)
          SizedBox(
            width: double.infinity,
            child: AppButton(
              label: second,
              onPressed: onSecond,
              size: AppButtonSize.medium,
              tone: AppButtonTone.quiet,
            ),
          ),
      ],
    );
  }
}
