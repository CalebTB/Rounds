import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/navigation/under_the_form.dart';
import '../../../core/setup/setup_gate.dart';

/// Where what leads to Rounds+ goes, for the group [groupId]: today only
/// the crew chat's locked line, in a group whose Rounds+ has ended.
///
/// That is the Buy screen, which `plus-1` builds. Until it exists they
/// open the group's Group settings, where the pass will live (photos
/// plan, Decided 12): the selected group's as the Crew tab opens it, and
/// another group's over this page, in the tab it is in, as Your groups
/// opens it. When the Buy screen is there, only this changes.
///
/// From a screen that covers the tabs, as a crew chat does, another
/// group's settings can't be pushed over it: they are a page of the tab
/// underneath. There the app goes to them instead, as it does for the
/// selected group, and Back leads to Your groups.
void openRoundsPlus(BuildContext context, WidgetRef ref, String groupId) {
  if (groupId == ref.read(currentGroupIdProvider)) {
    context.go(AppRoutes.crewManage);
    return;
  }
  final tab = UnderTheForm.tabRoot(GoRouter.of(context));
  final settings = AppRoutes.youGroupManageOn(tab, groupId);
  final coversTabs =
      Navigator.of(context) == Navigator.of(context, rootNavigator: true);
  if (coversTabs) {
    context.go(settings);
    return;
  }
  unawaited(context.push(settings));
}
