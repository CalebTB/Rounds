import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'join_or_start_controller.dart';
import 'join_try.dart';

/// The main button, following what is typed, as the three boards draw it:
/// Continue and disabled with nothing typed (MvpGroup), "Join group" with a
/// code (MvpGroupBadCode), "Create The Usuals" with a group name
/// (MvpGroupNew). With both, the field edited last wins.
///
/// While the try waits on the server it shows the button's loading state,
/// "Joining" or "Creating The Usuals", and ignores taps. Those words are
/// held from the moment there is something to send, so the button is
/// already the size it keeps while it works, at every text size.
class JoinOrStartButton extends ConsumerWidget {
  const JoinOrStartButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final working = ref.watch(joinOrStartProvider.select((f) => f.working));
    final next = ref.watch(joinOrStartProvider.select((f) => f.next));
    final shown = working ?? next;
    return AppButton(
      label: shown == null ? strings.joinContinue : _label(strings, shown),
      loading: working != null,
      loadingLabel: shown == null ? null : _working(strings, shown),
      onPressed: shown == null ? null : onPressed,
    );
  }

  static String _label(AppLocalizations strings, JoinTry attempt) {
    final name = attempt.groupName;
    return name == null ? strings.joinJoinGroup : strings.joinCreateGroup(name);
  }

  static String _working(AppLocalizations strings, JoinTry attempt) {
    final name = attempt.groupName;
    return name == null ? strings.joinJoining : strings.joinCreating(name);
  }
}
