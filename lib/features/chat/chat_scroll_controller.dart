import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// The thread's scroll, newest at the bottom: the thread scrolls in
/// reverse, so it opens on the newest message, a new one at the bottom
/// pushes the rest up while you are there, and the keyboard coming up
/// keeps the newest in view.
///
/// Reading further up, [keepPlace] keeps what shows where it is while
/// rows come in under it ("keep the scroll at the bottom only if it was
/// already there").
class ChatScrollController extends ScrollController {
  bool _keepPlace = false;
  bool _heading = false;

  /// Whether the newest message is in view, or the thread is on its way
  /// there ([toNewest]).
  bool get atNewest =>
      _heading ||
      !hasClients ||
      position.pixels <= position.minScrollExtent + AppSpacing.space1;

  /// For this frame: if the thread grows, the view moves with it, so what
  /// shows stays where it is.
  void keepPlace() {
    _keepPlace = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _keepPlace = false);
  }

  /// Back to the newest message, as when you send one: in `durationBase`
  /// on Settle, or at once with Reduce Motion on.
  Future<void> toNewest(BuildContext context) async {
    if (!hasClients || position.pixels <= position.minScrollExtent) return;
    _heading = true;
    try {
      if (ReduceMotion.isOn(context)) {
        jumpTo(position.minScrollExtent);
      } else {
        await animateTo(
          position.minScrollExtent,
          duration: AppDurations.durationBase,
          curve: AppEasing.easeSettle,
        );
      }
    } finally {
      _heading = false;
    }
  }

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _ChatScrollPosition(
    owner: this,
    physics: physics,
    context: context,
    oldPosition: oldPosition,
  );
}

class _ChatScrollPosition extends ScrollPositionWithSingleContext {
  _ChatScrollPosition({
    required this.owner,
    required super.physics,
    required super.context,
    super.oldPosition,
  });

  final ChatScrollController owner;

  @override
  bool applyContentDimensions(double minScrollExtent, double maxScrollExtent) {
    if (owner._keepPlace && hasContentDimensions && hasPixels) {
      // New rows sit at the bottom, where the reversed scroll starts: the
      // view moves up by as much as the thread grew.
      final grew = maxScrollExtent - this.maxScrollExtent;
      if (grew != 0 && pixels > this.minScrollExtent) {
        correctPixels(pixels + grew);
      }
    }
    return super.applyContentDimensions(minScrollExtent, maxScrollExtent);
  }
}
