import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/group_limits_providers.dart';
import '../../../core/config/group_shows_plus.dart';
import '../../../core/config/plus_buy_open.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/state/while_shown.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../pass/group_pass.dart';
import '../pass/pass_providers.dart';
import 'pass_days.dart';
import 'plus_ended_line.dart';
import 'plus_on_chip.dart';
import 'plus_row.dart';
import 'plus_row_words.dart';
import 'test_pass_slot.dart';

/// Rounds+ on top of Group settings, over the first list, for every member
/// (plus-1 Part C), with `space-3` under it:
///
/// - a group without it: the Rounds mark and the word, nothing else, and
///   it opens the Buy screen (V2PlusManageFree). It is the one place a free
///   group reads the word (`hidden-plan.md`);
/// - a group that has it: On, and who it is on and until when, opening the
///   pass page (V2PlusManageOn, V2PlusManageMember);
/// - once it has ended: the yellow line, whose Renew opens the Buy screen
///   (V2PlusManageLapsed).
///
/// Whether it is on is `groupShowsPlusProvider`'s to say, so it waits for
/// the Buy screen to close. Then, on the phone that bought it, On pops in
/// and its second line opens on `easeGlide` (Motion 68). Everything else
/// is just there: on everyone else's phone, and when it ends.
class ManagePlusRow extends ConsumerStatefulWidget {
  const ManagePlusRow({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<ManagePlusRow> createState() => _ManagePlusRowState();
}

class _ManagePlusRowState extends ConsumerState<ManagePlusRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _on = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationFast,
  );

  /// Whether On came from this phone's own Buy screen, so its line opens.
  bool _bought = false;

  /// Whether that line may open: a frame after it is there, closed.
  bool _opens = false;

  @override
  void dispose() {
    _on.dispose();
    super.dispose();
  }

  /// The Buy screen is all the way down, and Rounds+ turned on while it
  /// was up: Motion 68.
  void _turnOn() {
    setState(() {
      _bought = true;
      _opens = false;
    });
    _on.forward(from: 0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _opens = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final groupId = widget.groupId;
    ref.listen(plusBuyOpenProvider, (up, now) {
      final closed = up != null && up.groupId == groupId && now == null;
      if (!closed || up.hadPlus) return;
      if (ref.read(groupHasPlusProvider(groupId)).value ?? false) _turnOn();
    });
    return WhileShown(
      listen: liveGroupPassProvider(groupId),
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.space3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _now(context),
            TestPassSlot(groupId: groupId),
          ],
        ),
      ),
    );
  }

  Widget _now(BuildContext context) {
    final groupId = widget.groupId;
    final hasPlus = ref.watch(groupHasPlusProvider(groupId)).value ?? false;
    final shows = ref.watch(groupShowsPlusProvider(groupId)).value ?? false;
    final pass = ref.watch(groupPassProvider(groupId)).value;
    void buy() => unawaited(context.push(AppRoutes.plusBuy(groupId)));
    if (shows) {
      return PlusRow(
        onTap: () => unawaited(
          context.push(
            AppRoutes.passOver(GoRouterState.of(context).matchedLocation),
          ),
        ),
        chip: PlusOnChip(landing: _bought ? _on : null),
        line: _line(context, pass),
      );
    }
    // Bought, and the Buy screen is still up: the plain row waits under it,
    // whatever the pass was before.
    if (pass?.state == PassState.lapsed && !hasPlus) {
      return PlusEndedLine(endedAt: pass?.until, onRenew: buy);
    }
    return PlusRow(onTap: buy);
  }

  /// The second line, opening while Motion 68 plays. The pass can be read
  /// a moment after the group is known to have Rounds+: until then the row
  /// has the chip alone.
  Widget? _line(BuildContext context, GroupPass? pass) {
    final words = pass == null
        ? null
        : plusRowLine(
            AppLocalizations.of(context),
            pass,
            PassDays.of(context, ref),
          );
    final line = words == null ? null : PlusRowLine(words);
    if (!_bought) return line;
    return Unfold(
      open: _opens && line != null,
      heightCurve: AppEasing.easeGlide,
      child: line ?? const SizedBox.shrink(),
    );
  }
}
