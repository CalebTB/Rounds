import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// The form's main button, pinned at the bottom: "Send to The Usuals" or
/// "Save changes" (MvpCreate, MvpEdit). Until it can be pressed it has the
/// disabled look and, when given, the [hint] under it, `space-2` below, in
/// `caption` and `text-muted`, says what it needs (MvpCreateEmpty). While
/// it works it shows the loader and [workingLabel], and ignores taps, so a
/// double tap sends once.
class EventFormAction extends StatelessWidget {
  const EventFormAction({
    super.key,
    required this.label,
    required this.workingLabel,
    required this.working,
    required this.onPressed,
    this.hint,
  });

  final String label;
  final String workingLabel;
  final bool working;

  /// Null until the form can be saved.
  final VoidCallback? onPressed;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final why = hint;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space2,
      children: [
        AppButton(
          label: label,
          loadingLabel: workingLabel,
          loading: working,
          onPressed: onPressed,
        ),
        if (why != null)
          Text(
            why,
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(
              color: context.colors.textMuted,
            ),
          ),
      ],
    );
  }
}
