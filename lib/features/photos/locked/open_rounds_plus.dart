import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/navigation/under_the_form.dart';
import '../../../core/setup/setup_gate.dart';

/// Where "See Rounds+" and "Renew" lead, for the group [groupId].
///
/// That is the Buy screen, which `plus-1` builds. Until it exists they
/// open the group's Group settings, where the pass will live (photos
/// plan, Decided 12): the selected group's as the Crew tab opens it, and
/// another group's over this page, in the tab it is in, as Your groups
/// opens it. When the Buy screen is there, only this changes.
void openRoundsPlus(BuildContext context, WidgetRef ref, String groupId) {
  if (groupId == ref.read(currentGroupIdProvider)) {
    context.go(AppRoutes.crewManage);
    return;
  }
  final tab = UnderTheForm.tabRoot(GoRouter.of(context));
  unawaited(context.push(AppRoutes.youGroupManageOn(tab, groupId)));
}
