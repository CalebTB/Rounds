import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// Scrolls [child] into view as it comes up, where the screen scrolls: what
/// came of a tap is never left below the fold. It moves nothing that shows
/// already. With [comes] false it stays where it is.
class BuyComesIntoView extends StatefulWidget {
  const BuyComesIntoView({super.key, required this.child, this.comes = true});

  final Widget child;
  final bool comes;

  @override
  State<BuyComesIntoView> createState() => _BuyComesIntoViewState();
}

class _BuyComesIntoViewState extends State<BuyComesIntoView> {
  @override
  void initState() {
    super.initState();
    if (!widget.comes) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        Scrollable.ensureVisible(
          context,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          duration: ReduceMotion.isOn(context)
              ? Duration.zero
              : AppDurations.durationBase,
          curve: AppEasing.easeGlide,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
