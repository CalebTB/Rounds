import 'package:flutter/foundation.dart' show precisionErrorTolerance;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// The thread's scroll, newest at the bottom: the thread scrolls in
/// reverse, so it opens on the newest message, and the keyboard coming up
/// keeps the newest in view.
///
/// The thread is anchored (`ChatThreadView`): older rows come in above
/// the anchor and rows that come while you read further up come in below
/// it, so neither moves what shows. While the newest is in view, the view
/// stays on it as the newest end moves ("keep the scroll at the bottom
/// only if it was already there").
///
/// A thread opened on an old message (search-1 Part C) doesn't open on
/// the newest ([opensOnNewest]): it opens with the anchor at the bottom of
/// the view, which the thread puts under that message. And while it shows
/// a stretch of the past its last row is not the newest ([holdsNewest]):
/// the view never follows that end as more is read under it, and never
/// counts as being at the newest.
class ChatScrollController extends ScrollController {
  ChatScrollController({this.opensOnNewest = true});

  /// Whether the thread opens on its newest row.
  final bool opensOnNewest;

  /// Whether the thread's last row is the chat's newest message.
  bool holdsNewest = true;

  bool _heading = false;

  /// Whether the newest message is in view, or the thread is on its way
  /// there ([toNewest]).
  bool get atNewest => _heading || restsAtNewest;

  /// Whether the newest message is in view and the thread isn't moving
  /// there, or nothing shows yet.
  bool get restsAtNewest =>
      holdsNewest &&
      (!hasClients ||
          (!_heading &&
              position.pixels <= position.minScrollExtent + AppSpacing.space1));

  /// Back to the newest message, as when you send one: in `durationBase`
  /// on Settle, or at once with Reduce Motion on. A row that comes in under
  /// the newest on the way, as your message does, is gone on to after.
  Future<void> toNewest(BuildContext context) async {
    if (!hasClients || position.pixels <= position.minScrollExtent) return;
    final still = ReduceMotion.isOn(context);
    _heading = true;
    try {
      for (var leg = 0; leg < _mostLegs && _aboveNewest; leg++) {
        if (still) {
          jumpTo(position.minScrollExtent);
        } else {
          await animateTo(
            position.minScrollExtent,
            duration: AppDurations.durationBase,
            curve: AppEasing.easeSettle,
          );
        }
      }
    } finally {
      _heading = false;
    }
  }

  /// How many times [toNewest] goes on to rows that came in on the way.
  static const _mostLegs = 3;

  bool get _aboveNewest =>
      hasClients &&
      position.pixels > position.minScrollExtent + precisionErrorTolerance;

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _ChatScrollPosition(
    physics: physics,
    context: context,
    oldPosition: oldPosition,
    opensOnNewest: opensOnNewest,
    holdsNewest: () => holdsNewest,
  );
}

/// Opens on the newest, and stays on it while it was there.
class _ChatScrollPosition extends ScrollPositionWithSingleContext {
  _ChatScrollPosition({
    required super.physics,
    required super.context,
    super.oldPosition,
    required this.opensOnNewest,
    required this.holdsNewest,
  });

  final bool opensOnNewest;
  final bool Function() holdsNewest;

  @override
  bool applyContentDimensions(double minScrollExtent, double maxScrollExtent) {
    // The first layout, or the newest end moved while it was in view.
    final follow =
        hasPixels &&
        holdsNewest() &&
        (hasContentDimensions
            ? minScrollExtent != this.minScrollExtent &&
                  pixels <= this.minScrollExtent + AppSpacing.space1
            : opensOnNewest);
    final moved = follow && pixels != minScrollExtent;
    if (moved) correctPixels(minScrollExtent);
    final settled = super.applyContentDimensions(
      minScrollExtent,
      maxScrollExtent,
    );
    // Lay out again where it is now.
    return settled && !moved;
  }
}
