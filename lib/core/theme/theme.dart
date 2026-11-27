/// Everything a widget may take a value from. Import this, not the files
/// under generated/.
library;

import 'package:material_ui/material_ui.dart';

import 'generated/app_colors.dart';
import 'generated/app_shadows.dart';

export 'app_theme.dart';
export 'generated/app_colors.dart';
export 'generated/app_motion.dart';
export 'generated/app_radii.dart';
export 'generated/app_shadows.dart';
export 'generated/app_sizes.dart';
export 'generated/app_spacing.dart';
export 'generated/app_text_styles.dart';

/// `context.colors.plum`, `context.shadows.shadowFloat`.
extension ThemeTokens on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
  AppShadows get shadows => Theme.of(this).extension<AppShadows>()!;
}
