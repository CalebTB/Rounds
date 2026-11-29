import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPicker, FixedExtentScrollController, showCupertinoModalPopup;
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../top_bar/top_bar_text_button.dart';

/// iPhone: the month wheel in a popup from the bottom, as the phone's own
/// pickers are, with Done. The month changes as the wheel turns; Done also
/// keeps the month showing when the wheel wasn't turned.
Future<void> showMonthWheel(
  BuildContext context, {
  required List<String> names,
  required int? month,
  required ValueChanged<int> onChanged,
}) {
  return showCupertinoModalPopup<void>(
    context: context,
    builder: (context) =>
        _MonthWheel(names: names, month: month, onChanged: onChanged),
  );
}

class _MonthWheel extends StatefulWidget {
  const _MonthWheel({
    required this.names,
    required this.month,
    required this.onChanged,
  });

  final List<String> names;
  final int? month;
  final ValueChanged<int> onChanged;

  @override
  State<_MonthWheel> createState() => _MonthWheelState();
}

class _MonthWheelState extends State<_MonthWheel> {
  late int _showing = widget.month ?? 1;
  late final FixedExtentScrollController _wheel = FixedExtentScrollController(
    initialItem: _showing - 1,
  );

  @override
  void dispose() {
    _wheel.dispose();
    super.dispose();
  }

  void _done() {
    widget.onChanged(_showing);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    // Each row is a tap target tall, and grows with the text size.
    final row = MediaQuery.textScalerOf(context).scale(AppSizes.tapMin);
    // The popup never reaches under the status bar. On a small phone at a
    // large text size the wheel shows fewer rows rather than run off.
    return Padding(
      padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadii.radiusXl),
          ),
        ),
        // The popup has no Material above it, so without one its words
        // would take the app's fallback style: a yellow double underline.
        child: Material(
          type: MaterialType.transparency,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.space4,
                    vertical: AppSpacing.space1,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TopBarTextButton.confirm(
                      label: strings.monthPickerDone,
                      onTap: _done,
                    ),
                  ),
                ),
                Flexible(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: row * ComponentAmounts.wheelRows,
                    ),
                    child: CupertinoPicker(
                      scrollController: _wheel,
                      itemExtent: row,
                      backgroundColor: c.surface,
                      onSelectedItemChanged: (index) {
                        _showing = index + 1;
                        widget.onChanged(_showing);
                      },
                      children: [
                        for (final name in widget.names)
                          Center(
                            child: Text(
                              name,
                              style: AppTextStyles.body.copyWith(color: c.text),
                            ),
                          ),
                      ],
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
