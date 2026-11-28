import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/limits_providers.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'join_choice_card.dart';
import 'join_or_start_controller.dart';
import 'join_or_start_form.dart';

/// The "Start a new group" card: the group name field (MvpGroupNew), which
/// stops at `app_config`'s group name limit, and under it why a name
/// didn't start a group. Its keyboard key starts, through [onSubmit].
///
/// While the limit loads, or if it couldn't be read, the field has no
/// maximum and the server has the last word.
class StartGroupCard extends ConsumerWidget {
  const StartGroupCard({super.key, required this.onSubmit});

  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final problem = ref.watch(
      joinOrStartProvider.select((f) => f.groupNameProblem),
    );
    final tries = ref.watch(
      joinOrStartProvider.select((f) => f.groupNameTries),
    );
    final max = ref.watch(nameLimitsProvider).value?.groupName;
    return JoinChoiceCard(
      title: strings.joinStartTitle,
      note: strings.joinStartNote,
      field: AppTextField(
        label: strings.joinGroupNameLabel,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        maxLength: max,
        errorText: problem == null ? null : _say(strings, problem, max),
        errorCount: tries,
        onChanged: ref.read(joinOrStartProvider.notifier).groupNameChanged,
        onSubmitted: (_) => onSubmit(),
      ),
    );
  }

  static String _say(
    AppLocalizations strings,
    GroupNameProblem problem,
    int? max,
  ) => switch (problem) {
    // Too long is only found when the limit is known.
    GroupNameProblem.tooLong when max != null => strings.joinGroupNameTooLong(
      max,
    ),
    GroupNameProblem.tooLong ||
    GroupNameProblem.refused => strings.joinGroupNameRefused,
    GroupNameProblem.alreadyInGroup => strings.joinStartAlreadyInGroup,
    GroupNameProblem.noProfile => strings.joinNoProfile,
  };
}
