import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';

/// Keeps [child] in the dark theme whatever the phone's setting: an open
/// photo is on the dark ground in both (the Photos canvas's defaults,
/// approved Dec 25, 2026; V2PhotoOpen wraps itself in `data-theme="dark"`),
/// its sheets and toasts with it. The status bar's clock and icons go
/// light over it while it shows.
///
/// The dark theme's tokens replace the ones around; the rest of the
/// surrounding theme (its page transitions) carries on, as `KeepLight`
/// does for the light one.
class KeepDark extends StatelessWidget {
  const KeepDark({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final around = Theme.of(context);
    return Theme(
      data: AppTheme.dark.copyWith(
        pageTransitionsTheme: around.pageTransitionsTheme,
      ),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemBars.onDark,
        child: child,
      ),
    );
  }
}
