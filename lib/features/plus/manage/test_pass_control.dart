import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../pass/group_pass.dart';
import '../pass/pass_failure.dart';
import '../pass/pass_providers.dart';
import 'read_pass_again.dart';

/// Test pass, for walking Rounds+ in a debug build with no purchase: off,
/// active, grace or lapsed, set on the server (`set_test_plus`), which
/// takes it only where its test switch is on, never live. The group's pass
/// is read again after it. No board draws it; `TestPassSlot` places it.
class TestPassControl extends ConsumerStatefulWidget {
  const TestPassControl({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<TestPassControl> createState() => _TestPassControlState();
}

class _TestPassControlState extends ConsumerState<TestPassControl> {
  /// What was tapped, until the server has answered.
  PassState? _asked;

  Future<void> _set(PassState state) async {
    if (_asked != null) return;
    final toasts = ToastHost.maybeOf(context);
    final failed = AppLocalizations.of(context).plusPassTestFailed;
    setState(() => _asked = state);
    try {
      await ref.read(passRepositoryProvider).setTestPass(widget.groupId, state);
      if (mounted) await readPassAgain(ref, widget.groupId);
    } on PassFailure {
      toasts?.show(
        AppToastMessage.problem(
          failed,
          onRetry: () {
            if (mounted) unawaited(_set(state));
          },
        ),
      );
    } finally {
      if (mounted) setState(() => _asked = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final pass = ref.watch(groupPassProvider(widget.groupId)).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space1,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
          child: Text(
            strings.plusPassTest,
            style: AppTextStyles.footnote.copyWith(
              color: context.colors.textMuted,
            ),
          ),
        ),
        AppChoice<PassState>(
          semanticLabel: strings.plusPassTest,
          options: [
            AppChoiceOption(
              value: PassState.none,
              label: strings.plusPassTestOff,
            ),
            AppChoiceOption(
              value: PassState.active,
              label: strings.plusPassTestActive,
            ),
            AppChoiceOption(
              value: PassState.grace,
              label: strings.plusPassTestGrace,
            ),
            AppChoiceOption(
              value: PassState.lapsed,
              label: strings.plusPassTestLapsed,
            ),
          ],
          picked: _asked ?? pass?.state,
          onPicked: (state) => unawaited(_set(state)),
        ),
      ],
    );
  }
}
