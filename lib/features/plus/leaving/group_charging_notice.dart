import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/clock_provider.dart';
import '../../../core/clock/phone_time_zone.dart';
import '../../../core/clock/phone_today.dart';
import '../../../core/clock/time_zone_provider.dart';
import '../../../core/config/app_config.dart';
import '../../../core/state/while_shown.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../pass/group_pass.dart';
import '../pass/pass_providers.dart';
import 'apple_charging_line.dart';
import 'keeps_plus_until.dart';

/// "Apple keeps charging you" in "Leave The Usuals?" (V2PlusLeave) and
/// "Delete The Usuals?" (V2PlusDelete), for the one who pays for the
/// group's Rounds+ while it still renews, a test pass too (plus-1, Decided
/// 20). For anyone else, and while the pass isn't known, it is nothing.
///
/// It reads the pass as it is now and again when Rounds comes back to the
/// front, so turning renewal off with Apple folds the line away.
class GroupChargingNotice extends ConsumerWidget {
  /// Leaving: the group keeps Rounds+ to the end of what is paid for.
  const GroupChargingNotice.leave({
    super.key,
    required this.groupId,
    required this.groupName,
  }) : _leaves = true;

  /// Deleting: nothing is left to keep it.
  const GroupChargingNotice.delete({
    super.key,
    required this.groupId,
    required this.groupName,
  }) : _leaves = false;

  final String groupId;
  final String groupName;
  final bool _leaves;

  @override
  Widget build(BuildContext context, WidgetRef ref) => WhileShown(
    listen: liveGroupPassProvider(groupId),
    child: AppleChargingLine(
      detail: _detail(
        context,
        ref,
        ref.watch(groupPassProvider(groupId)).value,
      ),
    ),
  );

  String? _detail(BuildContext context, WidgetRef ref, GroupPass? pass) {
    if (pass == null || !pass.isBuyer || !pass.renews || !pass.state.isOn) {
      return null;
    }
    final strings = AppLocalizations.of(context);
    final until = pass.until;
    // In Apple's days of grace nothing more is paid for: they end the moment
    // the buyer leaves, so there is no day the group keeps it until.
    final keeps = _leaves && pass.state == PassState.active && until != null;
    if (!keeps) return strings.plusLeavingDetail(AppConfig.appName);
    final zone = ref.watch(phoneTimeZoneProvider);
    return strings.plusLeavingDetailKeeps(
      AppConfig.appName,
      groupName,
      keepsPlusUntil(
        zone.dayOf(until),
        today: PhoneToday.of(ref.watch(clockProvider), zone).day,
        locale: Localizations.localeOf(context).toString(),
      ),
    );
  }
}
