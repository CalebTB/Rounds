import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';

/// The `footnote` line under a text field, `space-1` below it and lined up
/// with the label: helper text in `text-muted`, or the error in `danger`
/// with its icon, saying what is wrong and how to fix it.
class FieldNote extends StatelessWidget {
  const FieldNote.helper(this.text, {super.key}) : isError = false;

  const FieldNote.error(this.text, {super.key}) : isError = true;

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ink = isError ? c.danger : c.textMuted;
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.space4,
        end: AppSpacing.space4,
        top: AppSpacing.space1,
      ),
      child: Semantics(
        liveRegion: isError,
        child: Row(
          spacing: AppSpacing.space1,
          children: [
            if (isError)
              AppIcon(AppIcons.alert, color: ink, size: AppSizes.iconSm),
            Expanded(
              child: Text(
                text,
                style: AppTextStyles.footnote.copyWith(color: ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
