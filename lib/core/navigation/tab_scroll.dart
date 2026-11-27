import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// Each tab root's scroll position, by the tab's path. The tab root's list
/// uses it, so tapping the current tab can take that list back to the top
/// (TabBar README).
final tabScrollProvider = Provider.family<ScrollController, String>((
  ref,
  path,
) {
  final controller = ScrollController();
  ref.onDispose(controller.dispose);
  return controller;
});

/// Takes a tab's list back to the top: a glide in `durationBase`, or a
/// jump with Reduce Motion on.
void scrollTabToTop(ScrollController controller, {required bool reduceMotion}) {
  if (!controller.hasClients) return;
  if (reduceMotion) {
    controller.jumpTo(0);
    return;
  }
  controller.animateTo(
    0,
    duration: AppDurations.durationBase,
    curve: AppEasing.easeSettle,
  );
}
