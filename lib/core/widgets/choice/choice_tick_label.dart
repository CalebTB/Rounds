import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../layout/text_and_end.dart';
import '../motion/tick_in.dart';

/// An option's words with a check before them once it is [picked], as
/// Secret Santa's "Are you in?" draws its answer (MvpSantaIn, MvpSantaEvent
/// and MvpSantaInEdit): a `ComponentAmounts.choiceTickIcon` check in
/// [color], `space-1` before [label], the two centred together. Unpicked,
/// the words are alone and centred.
///
/// The check arrives as Motion 5's counts do (`TickIn`): it rises
/// `space-1` into place as it fades in, on `easeSettle` in `durationFast`,
/// while the plum pops or slides under it, and goes at once. With Reduce
/// Motion on nothing rises: it fades in and out in `durationFast`. The
/// words never change size; they move aside for it.
///
/// Once the widest word wouldn't fit beside the check, at the largest text
/// on a small phone, the check sits over the words, `space-1` above them,
/// rather than a word breaking (`TextAndEnd`).
///
/// Unpicked, it still counts the check's room in its widest width, so the
/// choice, which measures its options to lay them side by side or stacked,
/// lays them out the same whichever is picked.
class ChoiceTickLabel extends StatelessWidget {
  const ChoiceTickLabel({
    super.key,
    required this.label,
    required this.picked,
    required this.color,
  });

  final Widget label;
  final bool picked;
  final Color? color;

  /// The check and the gap after it.
  static const double _room = ComponentAmounts.choiceTickIcon + _gap;
  static const double _gap = AppSpacing.space1;

  @override
  Widget build(BuildContext context) {
    return _KeepsRoom(
      room: picked ? 0 : _room,
      child: TextAndEnd(
        text: label,
        end: TickIn(
          value: picked,
          child: picked
              ? AppIcon(
                  AppIcons.check,
                  size: ComponentAmounts.choiceTickIcon,
                  color: color,
                )
              : const SizedBox.shrink(),
        ),
        endLeads: true,
        endMaxShare: null,
        hugs: true,
        beside: picked ? _gap : 0,
        underGap: _gap,
      ),
    );
  }
}

/// Adds [room] to its child's widest width, and nothing to its layout.
class _KeepsRoom extends SingleChildRenderObjectWidget {
  const _KeepsRoom({required this.room, required super.child});

  final double room;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderKeepsRoom(room);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderKeepsRoom).room = room;
  }
}

class _RenderKeepsRoom extends RenderProxyBox {
  _RenderKeepsRoom(this._room);

  double _room;
  set room(double value) {
    if (value == _room) return;
    _room = value;
    markNeedsLayout();
  }

  @override
  double computeMaxIntrinsicWidth(double height) =>
      super.computeMaxIntrinsicWidth(height) + _room;
}
