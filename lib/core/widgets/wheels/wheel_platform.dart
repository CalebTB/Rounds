import 'package:material_ui/material_ui.dart';

/// Whether dates and times are picked on iPhone's wheels here (Sprint 1,
/// decision 31). Read from the theme's platform, as `AppMonthField` does,
/// so a test can set it. Android keeps its own pickers.
bool usesWheels(BuildContext context) => switch (Theme.of(context).platform) {
  TargetPlatform.iOS || TargetPlatform.macOS => true,
  TargetPlatform.android ||
  TargetPlatform.fuchsia ||
  TargetPlatform.linux ||
  TargetPlatform.windows => false,
};
