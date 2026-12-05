import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';

/// Keeps [child] in the light theme whatever the phone's setting (the
/// build notes' dark mode pass, Sprint 14): the launch and Welcome
/// screens, and the QR code tile, as the boards wrap them in
/// `data-theme="light"`.
///
/// The light theme's tokens replace the dark ones; the rest of the
/// surrounding theme (its page transitions) carries on.
class KeepLight extends StatelessWidget {
  const KeepLight({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final around = Theme.of(context);
    return Theme(
      data: AppTheme.light.copyWith(
        pageTransitionsTheme: around.pageTransitionsTheme,
      ),
      child: child,
    );
  }
}
