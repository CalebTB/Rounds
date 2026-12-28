import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';

/// The three colours of the mark: left circle, right circle, and the lens,
/// which is always the colour of the ground behind the mark.
@immutable
class MarkColors {
  const MarkColors({
    required this.left,
    required this.right,
    required this.lens,
  });

  /// Plum and coral on a neutral ground (`bg`, `surface` or `fill`).
  factory MarkColors.on(AppColors c, Color ground) =>
      MarkColors(left: c.plum, right: c.coral, lens: ground);

  /// On `plum` the left circle turns `on-plum` and the right one is the
  /// accent that reads there: coral, in the app's own look.
  factory MarkColors.onPlum(AppColors c) =>
      MarkColors(left: c.onPlum, right: c.accentOnPrimary, lens: c.plum);

  /// On `coral` the right circle turns `on-plum` (Loading and Button
  /// previews, `.r-mark.on-coral`).
  factory MarkColors.onCoral(AppColors c) =>
      MarkColors(left: c.plum, right: c.onPlum, lens: c.coral);

  /// The quiet mark of an empty state: `fill` and `lavender`.
  factory MarkColors.quiet(AppColors c, Color ground) =>
      MarkColors(left: c.fill, right: c.lavender, lens: ground);

  final Color left;
  final Color right;
  final Color lens;

  @override
  bool operator ==(Object other) =>
      other is MarkColors &&
      other.left == left &&
      other.right == right &&
      other.lens == lens;

  @override
  int get hashCode => Object.hash(left, right, lens);
}
