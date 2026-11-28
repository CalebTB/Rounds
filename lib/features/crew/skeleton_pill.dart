import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'held_place.dart';

/// A small button on its way (Loading README, Skeleton: "draw its shape"):
/// [button] is held at its real size, tap target included, and a `fill`
/// pill, `button-sm` tall, is drawn in its place.
///
/// It shows at once; put it under a `QuietStart`, as the rest of the
/// skeleton is.
class SkeletonPill extends StatelessWidget {
  const SkeletonPill({super.key, required this.button});

  /// The button that will be here, laid out but never shown.
  final Widget button;

  @override
  Widget build(BuildContext context) {
    return HeldPlace(
      over: const Center(
        child: SkeletonBlock(
          height: AppSizes.buttonSm,
          radius: AppRadii.radiusPill,
        ),
      ),
      child: button,
    );
  }
}
