import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/group_limits_providers.dart';
import '../../core/state/while_shown.dart';
import '../../core/theme/theme.dart';
import '../crew/crew_providers.dart';
import 'pass_split_answers.dart';
import 'pass_split_ask.dart';
import 'pass_split_ask_slot.dart';
import 'pass_split_providers.dart';

/// Home's place for a renewal waiting to be split (V2PlusRenewAsk), beside
/// the split offers, for [groupId]: one card for each renewal the buyer
/// hasn't answered about (Decided 30). With cards, [padding] is around
/// them. For anyone else, in a group without Rounds+, and with nobody to
/// split with, it takes no room; a group without Rounds+ isn't even asked
/// about.
///
/// The cards come and go as the split offers beside them do
/// (`PassSplitAskSlot`). While a split screen is up nothing changes here;
/// once it is all the way down the card of what was split folds away
/// (Motion 71).
class PassSplitAsksSlot extends ConsumerWidget {
  const PassSplitAsksSlot({
    super.key,
    required this.groupId,
    this.padding = EdgeInsets.zero,
  });

  final String groupId;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasPlus = ref.watch(groupHasPlusProvider(groupId)).value ?? false;
    if (!hasPlus) return const SizedBox.shrink();
    return WhileShown(
      listen: livePassSplitAsksProvider,
      child: _Cards(key: ValueKey(groupId), groupId: groupId, padding: padding),
    );
  }
}

/// One card in the list, and how it is leaving, if it is.
class _Row {
  _Row(this.ask);

  PassSplitAsk ask;
  bool leaving = false;

  /// Null for one gone from the asks with no answer of this phone's.
  PassSplitAnswer? answer;

  /// Counts its leavings, so a card brought back (Not this time failed)
  /// isn't dropped by the leaving before.
  int run = 0;
}

class _Cards extends ConsumerStatefulWidget {
  const _Cards({super.key, required this.groupId, required this.padding});

  final String groupId;
  final EdgeInsets padding;

  @override
  ConsumerState<_Cards> createState() => _CardsState();
}

class _CardsState extends ConsumerState<_Cards> {
  /// The cards, those leaving kept where they were until their room has
  /// folded.
  var _rows = <_Row>[];
  final _timers = <Timer>[];

  @override
  void dispose() {
    for (final timer in _timers) {
      timer.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final answers = ref.watch(passSplitAnswersProvider);
    final asks = ref.watch(passSplitAsksProvider).value ?? const [];
    final people = ref.watch(crewGroupProvider(widget.groupId)).value?.members;
    final splitUp = ref.watch(passSplitUpProvider) != null;
    if (!splitUp) {
      _merge([
        if ((people?.length ?? 0) > 1)
          for (final ask in asks)
            if (ask.renewal &&
                ask.groupId == widget.groupId &&
                !answers.containsKey(ask.chargeId))
              ask,
      ], answers);
    }
    if (_rows.isEmpty) return const SizedBox.shrink();
    final padding = widget.padding;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, row) in _rows.indexed)
          PassSplitAskSlot(
            key: ValueKey(row.ask.chargeId),
            ask: row.ask,
            leaving: row.leaving,
            slidesOff: row.answer == PassSplitAnswer.notThisTime,
            // The gap above each card folds with it, and so does the
            // padding with the last one.
            padding: EdgeInsetsDirectional.only(
              start: padding.left,
              end: padding.right,
              top: i == 0 ? padding.top : AppSpacing.space2,
              bottom: i == _rows.length - 1 ? padding.bottom : 0,
            ),
          ),
      ],
    );
  }

  /// The cards now: one for each of [asks], in its order, and each gone
  /// from them kept where it was while it leaves.
  void _merge(List<PassSplitAsk> asks, Map<String, PassSplitAnswer> answers) {
    final was = {for (final row in _rows) row.ask.chargeId: row};
    final now = [
      for (final ask in asks)
        (was.remove(ask.chargeId) ?? _Row(ask))..ask = ask,
    ];
    for (final row in now) {
      if (row.leaving) row.run++;
      row
        ..leaving = false
        ..answer = null;
    }
    for (final (i, row) in _rows.indexed) {
      if (!was.containsKey(row.ask.chargeId)) continue;
      now.insert(math.min(i, now.length), row);
      if (row.leaving) continue;
      row
        ..leaving = true
        ..answer = answers[row.ask.chargeId];
      _dropLater(row);
    }
    _rows = now;
  }

  /// Drops [row] once its room has folded, unless it came back meanwhile.
  void _dropLater(_Row row) {
    final run = ++row.run;
    final slides = row.answer == PassSplitAnswer.notThisTime;
    final wait = slides ? AppDurations.durationFast : Duration.zero;
    _timers.add(
      Timer(wait + AppDurations.durationBase, () {
        if (!mounted || row.run != run || !row.leaving) return;
        setState(() => _rows = [..._rows]..remove(row));
      }),
    );
  }
}
