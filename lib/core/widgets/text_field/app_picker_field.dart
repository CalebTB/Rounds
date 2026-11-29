import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'field_box.dart';
import 'field_feedback.dart';

/// A field that picks instead of being typed in: the text field's look,
/// label inside and the value under it, and a tap opens the list to pick
/// from (decision 5). The ring is `plum` while the list is [open].
///
/// Errors shake and drop in as a text field's do (Motion 15). A screen
/// reader hears it as a button with its label and value.
class AppPickerField extends StatelessWidget {
  const AppPickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.open = false,
    this.errorText,
    this.errorCount = 0,
    this.errorRing = false,
    this.helperText,
    this.enabled = true,
  });

  /// A noun ("Month").
  final String label;

  /// What is picked, as words, or null for nothing yet.
  final String? value;
  final VoidCallback onTap;
  final bool open;
  final String? errorText;

  /// How many tries have failed: a new count shakes it again.
  final int errorCount;

  /// The `danger` ring with no line of its own, for a field in a group
  /// whose error line sits under the whole group. An [errorText] still
  /// shows its line.
  final bool errorRing;
  final String? helperText;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final picked = value;
    return FieldFeedback(
      errorText: errorText,
      errorCount: errorCount,
      helperText: helperText,
      box: Semantics(
        button: true,
        enabled: enabled,
        label: label,
        value: picked,
        excludeSemantics: true,
        onTap: enabled ? onTap : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? onTap : null,
          child: FieldBox(
            label: label,
            // A picked value is a word or two on one line. At the largest
            // text a word wider than the field ("September" on the
            // smallest phone) shrinks to fit rather than break.
            value: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                picked ?? '',
                maxLines: 1,
                softWrap: false,
                style: AppTextStyles.bodyStrong.copyWith(
                  color: enabled ? c.text : c.textSubtle,
                ),
              ),
            ),
            floated: open || picked != null,
            focused: open,
            hasError: errorText != null || errorRing,
            enabled: enabled,
          ),
        ),
      ),
    );
  }
}
