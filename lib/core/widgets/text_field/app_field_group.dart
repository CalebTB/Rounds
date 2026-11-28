import 'package:material_ui/material_ui.dart';

import 'field_feedback.dart';

/// Fields that say what is wrong once, under them all (TextField README),
/// such as the birthday's Month, Day and Year on MvpProfile. Give each
/// field in [fields] its `errorRing`, and this group the one line.
///
/// The fields shake together as one entry when an error appears where
/// none was, and again on each raised [errorCount] (Motion 15). When one
/// of the group's problems is fixed and the line moves on to the next,
/// nothing shakes: that came from a fix, not a failed try. With Reduce
/// Motion on nothing shakes and the line only crossfades.
class AppFieldGroup extends StatelessWidget {
  const AppFieldGroup({
    super.key,
    required this.fields,
    this.errorText,
    this.errorCount = 0,
    this.helperText,
  });

  /// The fields, laid out as the screen needs.
  final Widget fields;

  /// What is wrong and how to fix it. Shown in place of [helperText].
  final String? errorText;

  /// How many tries have failed. Raise it on each one and the fields shake
  /// again, even with the same [errorText].
  final int errorCount;

  /// One line under the fields.
  final String? helperText;

  @override
  Widget build(BuildContext context) => FieldFeedback(
    box: fields,
    errorText: errorText,
    errorCount: errorCount,
    helperText: helperText,
    shakeOnChange: false,
  );
}
