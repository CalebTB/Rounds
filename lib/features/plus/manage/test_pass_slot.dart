import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import 'test_pass_control.dart';

/// Whether this build offers Test pass: a debug build does. A test puts
/// its own answer here.
final testPassOfferedProvider = Provider<bool>((ref) => kDebugMode);

/// Where Test pass goes, `space-3` under what is above it: under the
/// Rounds+ row in Group settings, and at the foot of the pass page. It
/// takes no room in any build but a debug one, and
/// `scripts/check_release_guards.py` keeps the control out of a release
/// build, as it does the stand-in store.
class TestPassSlot extends ConsumerWidget {
  const TestPassSlot({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final testPass = !kReleaseMode && ref.watch(testPassOfferedProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (testPass)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space3),
            child: TestPassControl(groupId: groupId),
          ),
      ],
    );
  }
}
