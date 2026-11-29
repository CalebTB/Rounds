import 'package:flutter/rendering.dart' show OrdinalSortKey;
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'wheel_room.dart';

/// The text size inside a wheel: the phone's, up to
/// `ComponentAmounts.wheelTextScaleMax` (Sprint 1, decision 31).
TextScaler wheelTextScaler(BuildContext context) => MediaQuery.textScalerOf(
  context,
).clamp(maxScaleFactor: ComponentAmounts.wheelTextScaleMax);

/// A wheel's row: a tap target tall at the wheel's text size.
double wheelRowExtent(BuildContext context) =>
    wheelTextScaler(context).scale(AppSizes.tapMin);

/// The frame the date and time wheels share: `surface`, its top corners
/// `radius-xl`, the [bar] above and the [wheel] under it, inside the safe
/// area. It takes at most `ComponentAmounts.wheelMaxShare` of the screen's
/// height, as the keyboard it stands in for does, so the field it fills
/// has room above it: on a small phone at a large text size the wheel
/// shows fewer rows instead. It never reaches under the status bar.
///
/// It reports its height to the form's `WheelRoom`, if it has one.
///
/// The [wheel]'s text stops growing at `ComponentAmounts.wheelTextScaleMax`;
/// the bar's Done grows with the phone's text.
///
/// A screen reader starts on the wheel, at the column that has focus, then
/// the bar.
class WheelPopup extends StatelessWidget {
  const WheelPopup({super.key, required this.bar, required this.wheel});

  final Widget bar;
  final Widget wheel;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final frame = ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: media.size.height * ComponentAmounts.wheelMaxShare,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.surface,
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
                Semantics(
                  container: true,
                  sortKey: const OrdinalSortKey(1),
                  child: bar,
                ),
                Flexible(
                  child: Semantics(
                    container: true,
                    sortKey: const OrdinalSortKey(0),
                    child: MediaQuery(
                      data: media.copyWith(
                        textScaler: wheelTextScaler(context),
                      ),
                      child: wheel,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Padding(
      padding: EdgeInsets.only(top: media.padding.top),
      child: WheelHeight.report(context, frame),
    );
  }
}
