import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// A heading over a part of the Secret Santa screen: "YOUR WISH LIST",
/// "THEIR WISH LIST" (MvpSantaIn, MvpSantaMatch). `overline`, capitals,
/// `text-muted`, `space-5` above it, `space-2` below and `space-1` in from
/// the sides. A word too wide for the line, as "BARTHOLOMEW'S" is at the
/// largest text on a small phone, shrinks the heading to fit rather than
/// break (`OneWordFits`).
class SantaOverline extends StatelessWidget {
  const SantaOverline(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space1,
        AppSpacing.space5,
        AppSpacing.space1,
        AppSpacing.space2,
      ),
      child: Semantics(
        header: true,
        child: OneWordFits(
          text.toUpperCase(),
          style: AppTextStyles.overline.copyWith(
            color: context.colors.textMuted,
          ),
        ),
      ),
    );
  }
}
