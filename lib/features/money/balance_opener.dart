import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/connectivity/connectivity_providers.dart';
import '../../core/navigation/app_routes.dart';
import 'balance_side.dart';

/// What opens the balance with [personId] on [side], inside the tab it is
/// shown in ([tabRoot]), keeping the tab bar: Owed to you, where Nudge and
/// Mark as paid are, or Settle up. A balance's row, its Pay and its
/// "Nudged" all open it this way.
///
/// Null while the phone is offline (Caleb, Dec 1), which turns them off.
/// Still loading whether it is online counts as online. Call it from a
/// build: it watches the connection.
VoidCallback? balanceOpener(
  BuildContext context,
  WidgetRef ref, {
  required String tabRoot,
  required String personId,
  required BalanceSide side,
}) {
  final online = ref.watch(isOnlineProvider).value ?? true;
  if (!online) return null;
  return () => context.go(switch (side) {
    BalanceSide.owedToYou => AppRoutes.owedOn(tabRoot, personId),
    BalanceSide.youOwe => AppRoutes.settleOn(tabRoot, personId),
  });
}
