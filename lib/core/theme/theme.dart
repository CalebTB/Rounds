/// Everything a widget may take a value from. Import this, not the files
/// under generated/.
library;

import 'package:material_ui/material_ui.dart';

import 'generated/app_colors.dart';
import 'generated/app_shadows.dart';
import 'system_bars.dart';

export 'app_theme.dart';
export 'bold_text.dart';
// Hand-written: amounts the boards draw that no token names.
export 'app_icon_amounts.dart';
export 'birthday_amounts.dart';
export 'birthday_plan_amounts.dart';
export 'chat_card_amounts.dart';
export 'chat_reaction_amounts.dart';
export 'chat_reply_amounts.dart';
export 'component_amounts.dart';
export 'crew_chat_amounts.dart';
export 'gesture_amounts.dart';
export 'group_theme_amounts.dart';
export 'hairlines.dart';
export 'live_card_amounts.dart';
export 'menu_amounts.dart';
export 'motion_amounts.dart';
export 'nudge_amounts.dart';
export 'nudge_voice_amounts.dart';
export 'one_off_amounts.dart';
export 'pass_split_amounts.dart';
export 'photo_amounts.dart';
export 'search_amounts.dart';
export 'selector_amounts.dart';
export 'split_amounts.dart';
export 'system_bars.dart';
export 'timing.dart';
export 'tour_amounts.dart';
export 'whats_new_amounts.dart';
// Generated from design/tokens.json, and the themes a group can wear from
// design/system/themes/themes.json.
export 'generated/app_angles.dart';
export 'generated/app_colors.dart';
export 'generated/app_motion.dart';
export 'generated/app_radii.dart';
export 'generated/app_shadows.dart';
export 'generated/app_sizes.dart';
export 'generated/app_spacing.dart';
export 'generated/app_text_styles.dart';
export 'generated/group_theme.dart';
export 'generated/group_theme_colors.dart';
export 'generated/group_theme_shadows.dart';

/// `context.colors.plum`, `context.shadows.shadowFloat`,
/// `context.systemLook.bars`.
extension ThemeTokens on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
  AppShadows get shadows => Theme.of(this).extension<AppShadows>()!;
  SystemLook get systemLook => Theme.of(this).extension<SystemLook>()!;
}
