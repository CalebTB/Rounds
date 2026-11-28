import 'package:material_ui/material_ui.dart';

import 'app_picker_field.dart';
import 'month_menu.dart';
import 'month_names.dart';
import 'month_wheel.dart';

/// The birthday's month (decision 5): a field like the others, showing the
/// month's name in the phone's language, that opens a list of the twelve
/// months. On iPhone it is the wheel in a popup from the bottom; on
/// Android, the Material menu.
class AppMonthField extends StatefulWidget {
  const AppMonthField({
    super.key,
    required this.label,
    required this.month,
    required this.onChanged,
    this.errorText,
    this.errorCount = 0,
    this.errorRing = false,
    this.helperText,
    this.enabled = true,
  });

  final String label;

  /// 1 to 12, or null for none yet.
  final int? month;
  final ValueChanged<int> onChanged;
  final String? errorText;

  /// How many tries have failed: a new count shakes it again.
  final int errorCount;

  /// The `danger` ring with no line of its own (see [AppPickerField]).
  final bool errorRing;
  final String? helperText;
  final bool enabled;

  @override
  State<AppMonthField> createState() => AppMonthFieldState();
}

/// Reach it with a `GlobalKey<AppMonthFieldState>` to [open] the list from
/// the keyboard's next key on the field before it.
class AppMonthFieldState extends State<AppMonthField> {
  bool _open = false;

  /// Opens the list of months, as a tap does. Completes once it has
  /// closed, with the month picked, if any, already passed to `onChanged`.
  Future<void> open() async {
    if (!widget.enabled || _open) return;
    await _pick();
  }

  Future<void> _pick() async {
    final names = monthNames(context);
    final platform = Theme.of(context).platform;
    setState(() => _open = true);
    switch (platform) {
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        await showMonthWheel(
          context,
          names: names,
          month: widget.month,
          onChanged: _changed,
        );
      case TargetPlatform.android:
      case TargetPlatform.fuchsia:
      case TargetPlatform.linux:
      case TargetPlatform.windows:
        final picked = await showMonthMenu(
          context,
          names: names,
          month: widget.month,
        );
        if (picked != null) _changed(picked);
    }
    if (mounted) setState(() => _open = false);
  }

  void _changed(int month) {
    if (month != widget.month) widget.onChanged(month);
  }

  @override
  Widget build(BuildContext context) {
    final month = widget.month;
    return AppPickerField(
      label: widget.label,
      value: month == null ? null : monthNames(context)[month - 1],
      open: _open,
      errorText: widget.errorText,
      errorCount: widget.errorCount,
      errorRing: widget.errorRing,
      helperText: widget.helperText,
      enabled: widget.enabled,
      onTap: _pick,
    );
  }
}
