import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../groups/my_groups.dart';

/// Mute this group (V2ManageMute), for the owner and a member alike: "Mute
/// this group" in `body`, what still reaches you under it in `footnote`
/// (`manageMuteDetail`: mentions, and changes to plans you're going to;
/// notify-1), and the switch at its end, laid out as an `AppListRow`
/// setting with a switch is.
///
/// The switch moves at once (`MyGroups.setMuted`). When the change doesn't
/// get through it moves back and a problem toast says so, its Retry trying
/// again. Until the person's groups are in, the switch is off and still.
class ManageMuteRow extends ConsumerWidget {
  const ManageMuteRow({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  final String groupId;
  final String groupName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final groups = ref.watch(myGroupsProvider).value;
    final muted = groups
        ?.where((group) => group.groupId == groupId)
        .firstOrNull
        ?.muted;
    return AppListRow(
      title: strings.manageMuteTitle,
      subtitle: strings.manageMuteDetail(groupName),
      kind: AppListRowKind.setting,
      trailing: AppSwitch(
        value: muted ?? false,
        semanticLabel: strings.manageMuteTitle,
        onChanged: muted == null ? null : (value) => _mute(context, ref, value),
      ),
    );
  }

  Future<void> _mute(BuildContext context, WidgetRef ref, bool muted) async {
    // Read before the wait, as the screen may have gone by then.
    final toasts = ToastHost.maybeOf(context);
    final strings = AppLocalizations.of(context);
    final groups = ref.read(myGroupsProvider.notifier);
    Future<void> send() async {
      try {
        await groups.setMuted(groupId, muted);
      } catch (_) {
        toasts?.show(
          AppToastMessage.problem(strings.manageMuteFailed, onRetry: send),
        );
      }
    }

    await send();
  }
}
