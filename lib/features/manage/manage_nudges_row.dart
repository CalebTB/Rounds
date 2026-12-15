import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../groups/my_groups.dart';

/// Nudges (V2NudgeDown), for the owner and a member alike, under Mute this
/// group: "Nudges" in `body`, "Asks to answer, pay or bring something.
/// Event reminders still come." under it in `footnote`, and the switch at
/// its end, on while nudges come. Off turns them down for this group: no
/// asks from it, by hand or automatic (nudges-1, Build 7). The host is
/// never told.
///
/// The switch moves at once (`MyGroups.setNudgesOff`). When the change
/// doesn't get through it moves back and a problem toast says so, its
/// Retry trying again. Until the person's groups are in, the switch is on
/// and still.
class ManageNudgesRow extends ConsumerWidget {
  const ManageNudgesRow({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final groups = ref.watch(myGroupsProvider).value;
    final off = groups
        ?.where((group) => group.groupId == groupId)
        .firstOrNull
        ?.nudgesOff;
    return AppListRow(
      title: strings.manageNudgesTitle,
      subtitle: strings.manageNudgesDetail,
      kind: AppListRowKind.setting,
      trailing: AppSwitch(
        value: !(off ?? false),
        semanticLabel: strings.manageNudgesTitle,
        onChanged: off == null ? null : (on) => _turn(context, ref, off: !on),
      ),
    );
  }

  Future<void> _turn(
    BuildContext context,
    WidgetRef ref, {
    required bool off,
  }) async {
    // Read before the wait, as the screen may have gone by then.
    final toasts = ToastHost.maybeOf(context);
    final strings = AppLocalizations.of(context);
    final groups = ref.read(myGroupsProvider.notifier);
    Future<void> send() async {
      try {
        await groups.setNudgesOff(groupId, off);
      } catch (_) {
        toasts?.show(
          AppToastMessage.problem(strings.manageNudgesFailed, onRetry: send),
        );
      }
    }

    await send();
  }
}
