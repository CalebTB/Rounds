import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPickerDefaultSelectionOverlay;
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'wheel_popup.dart';

/// An iPhone wheel's columns side by side and centred, on one band across
/// the wheel that marks the row each has picked, as iPhone's own wheels
/// draw it. The band is `fill`, the quiet control ground, so it follows
/// the theme. Up to `ComponentAmounts.wheelRows` rows show, fewer when there
/// is no room for them.
///
/// Each column is as wide as its widest word. If they couldn't all fit,
/// which the wheels' text cap keeps from happening in English, they would
/// shrink together rather than cut a word short.
class WheelColumns extends StatelessWidget {
  const WheelColumns({super.key, required this.columns});

  /// `WheelColumn`s, or builders of one, in the order the phone's region
  /// reads them.
  final List<Widget> columns;

  @override
  Widget build(BuildContext context) {
    final row = wheelRowExtent(context);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: row * ComponentAmounts.wheelRows),
      child: LayoutBuilder(
        builder: (context, room) => FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            height: room.maxHeight,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: room.maxWidth),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints.tightFor(height: row),
                        child: CupertinoPickerDefaultSelectionOverlay(
                          background: context.colors.fill,
                        ),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: columns,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
