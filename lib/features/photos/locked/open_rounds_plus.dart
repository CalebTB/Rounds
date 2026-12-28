import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/widgets/widgets.dart';

/// Where what leads to Rounds+ goes, for the group [groupId]: its Buy
/// screen (V2PlusBuy, or V2PlusBuyAgain once it has ended), rising over
/// whatever is open, with that still there once it closes. Today only the
/// crew chat's locked line leads there this way, in a group whose Rounds+
/// has ended.
///
/// The screen at [context] lends its toasts, for "Rounds+ is back on": a
/// crew chat covers the tabs, and theirs with them.
void openRoundsPlus(BuildContext context, String groupId) => unawaited(
  context.push(AppRoutes.plusBuy(groupId), extra: ToastHost.maybeOf(context)),
);
