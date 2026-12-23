import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import 'plan_landings.dart';

/// Whether a card the reader has just made can land in the chat (Motion
/// 51, after Motion 10): false while the form it is made in covers the
/// chat, and until that form has slid away. Its card may reach the chat
/// before then, and waits (`ChatArrival.startsWhen`).
///
/// The chat owns one, and tells it whether it is covered ([covered], from
/// its route) as that changes.
class CardLandingClear extends ChangeNotifier implements ValueListenable<bool> {
  bool _covered = false;
  bool _clear = true;
  Timer? _away;

  @override
  bool get value => _clear;

  /// The chat is covered by another page, or isn't any more. A form takes
  /// `durationBase` to slide away, or with Reduce Motion on ([still])
  /// `durationFast` to fade.
  void covered({required bool covered, required bool still}) {
    if (covered == _covered) return;
    _covered = covered;
    _away?.cancel();
    if (covered) {
      _clear = false;
      return;
    }
    _away = Timer(
      still ? AppDurations.durationFast : AppDurations.durationBase,
      () {
        _clear = true;
        notifyListeners();
      },
    );
  }

  @override
  void dispose() {
    _away?.cancel();
    super.dispose();
  }
}

/// The card's part of Motion 45 · A plan lands in the chat, on the phone
/// that made it ([own]): the card itself rises into its room as any new
/// row does (`ChatArrival`), and the message it came from ([sourceId])
/// glows (`PlanLandGlow`), so here it only takes the landing. Without
/// that, the grey line under a card that is later gone from the reader
/// would land again (`MadeLineLand`).
class CardLanding extends ConsumerStatefulWidget {
  const CardLanding({
    super.key,
    required this.sourceId,
    required this.own,
    required this.child,
  });

  final String? sourceId;
  final bool own;
  final Widget child;

  @override
  ConsumerState<CardLanding> createState() => _CardLandingState();
}

class _CardLandingState extends ConsumerState<CardLanding> {
  late final PlanLandings _landings = ref.read(planLandingsProvider);

  @override
  void initState() {
    super.initState();
    _landings.addListener(_heard);
    _heard();
  }

  @override
  void dispose() {
    _landings.removeListener(_heard);
    super.dispose();
  }

  void _heard() {
    final sourceId = widget.sourceId;
    if (widget.own && sourceId != null) _landings.takeLine(sourceId);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
