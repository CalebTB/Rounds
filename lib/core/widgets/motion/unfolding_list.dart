import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../theme/theme.dart';
import '../list_row/list_group_position.dart';
import 'reduce_motion.dart';
import 'unfold.dart';

/// Rows of a list group that land and leave in place (Motion 15 · Add to
/// a list; Motion 16, "Who owes you lands under Owed to you" and "The cost
/// lands in Activity"; Motion 6, "the paid row folds away"): a row that
/// wasn't there opens under the one above it, pushing the rest down, and
/// one that has gone folds away, as `Unfold` opens and folds. Rows landing
/// together open one `durationStagger` after another.
///
/// Each child needs a key of its own, which says which row it is. On the
/// first build every row is simply there: only a change moves anything.
/// A row that goes keeps its last look while it folds.
///
/// Put it in an `AppListGroup` as its one child: it tells each row whether
/// it is the group's first, so only the rows under it draw the hairline.
///
/// With Reduce Motion on nothing grows and nothing waits its turn: every
/// row landing together crossfades in at once, `Unfold`'s fast crossfade.
class UnfoldingList extends StatefulWidget {
  const UnfoldingList({super.key, required this.children});

  /// The rows, in order, each keyed.
  final List<Widget> children;

  @override
  State<UnfoldingList> createState() => _UnfoldingListState();
}

class _Row {
  _Row(this.key, this.child, {required this.open});

  final Key key;
  Widget child;
  bool open;
}

class _UnfoldingListState extends State<UnfoldingList> {
  late List<_Row> _rows = [
    for (final child in widget.children) _Row(child.key!, child, open: true),
  ];
  final _timers = <Timer>[];

  @override
  void didUpdateWidget(UnfoldingList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final was = {for (final row in _rows) row.key: row};
    final now = <_Row>[];
    var landing = 0;
    // With Reduce Motion on, no stagger: the fast crossfade only.
    final stagger = ReduceMotion.isOn(context)
        ? Duration.zero
        : AppDurations.durationStagger;
    for (final child in widget.children) {
      final row = was[child.key!];
      if (row != null) {
        row
          ..child = child
          ..open = true;
        now.add(row);
      } else {
        final fresh = _Row(child.key!, child, open: false);
        now.add(fresh);
        _later(stagger * landing++, () {
          fresh.open = true;
        });
      }
    }
    final kept = {for (final row in now) row.key};
    // A row that has gone stays where it was, after the row that was above
    // it, while it folds away.
    for (var i = 0; i < _rows.length; i++) {
      final row = _rows[i];
      if (kept.contains(row.key)) continue;
      final above = i == 0 ? -1 : now.indexOf(_rows[i - 1]);
      now.insert(above + 1, row);
      if (!row.open) continue;
      row.open = false;
      _later(AppDurations.durationBase, () {
        if (!row.open) _rows.remove(row);
      });
    }
    _rows = now;
  }

  void _later(Duration wait, VoidCallback change) {
    _timers.add(
      Timer(wait, () {
        if (mounted) setState(change);
      }),
    );
  }

  @override
  void dispose() {
    for (final timer in _timers) {
      timer.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final groupFirst = ListGroupPosition.isFirstOf(context);
    final firstOpen = _rows.indexWhere((row) => row.open);
    final first = firstOpen < 0 ? 0 : firstOpen;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < _rows.length; i++)
          KeyedSubtree(
            key: _rows[i].key,
            child: ListGroupPosition(
              isFirst: groupFirst && i == first,
              child: Unfold(open: _rows[i].open, child: _rows[i].child),
            ),
          ),
      ],
    );
  }
}
