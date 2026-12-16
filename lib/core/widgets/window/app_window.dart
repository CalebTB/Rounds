import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';

/// The Window component's panel (design/system/components/Window): a
/// `surface` panel with `radius-xl`, `shadow-float` and the 1px `outline`
/// edge, padded `space-4`, floating over the blurred app.
///
/// It takes the size it is given: in a deck every window is as tall as the
/// tallest one (`WindowDeck`).
class AppWindow extends StatelessWidget {
  const AppWindow({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.radiusXl),
        border: Border.all(color: c.outline),
        boxShadow: context.shadows.shadowFloat,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space4),
        child: child,
      ),
    );
  }
}
