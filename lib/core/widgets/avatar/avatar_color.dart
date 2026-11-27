import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';

/// A member's avatar ground, given in rotation when they join and kept for
/// good (Avatar README). It never means a status.
enum AvatarColor {
  plum,
  sunny,
  mint,
  coral,
  lavender;

  /// The colour for the member who joined in place [joinOrder] (from 0):
  /// plum, sunny, mint, coral, lavender, then round again.
  static AvatarColor forJoinOrder(int joinOrder) =>
      values[joinOrder % values.length];

  Color ground(AppColors c) => switch (this) {
    AvatarColor.plum => c.plum,
    AvatarColor.sunny => c.sunny,
    AvatarColor.mint => c.mint,
    AvatarColor.coral => c.coral,
    AvatarColor.lavender => c.lavender,
  };

  /// The initial's colour on [ground].
  Color ink(AppColors c) => switch (this) {
    AvatarColor.plum => c.onPlum,
    AvatarColor.sunny => c.onSunny,
    AvatarColor.mint => c.onMint,
    AvatarColor.coral => c.onCoral,
    AvatarColor.lavender => c.text,
  };
}
