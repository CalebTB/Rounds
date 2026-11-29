import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';

/// The group card's words and its action, such as Crew's Invite: side by
/// side while both fit on their lines, and the action `space-2` under the
/// words, at their start, when they don't (`OverflowBar`).
///
/// Asked how narrow it can be, it answers with the wider of the two, as
/// they are once stacked; `OverflowBar` answers with both side by side. So
/// `GroupCard` puts the tile over them only once one of them can't fit
/// beside it. Asked how tall it is at a width, it answers as it lays them
/// out there, which `OverflowBar` doesn't.
class GroupCardWords extends StatelessWidget {
  const GroupCardWords({super.key, required this.words, required this.action});

  final Widget words;
  final Widget action;

  /// Between the two, side by side and stacked.
  static const double _beside = AppSpacing.space4;
  static const double _under = AppSpacing.space2;

  @override
  Widget build(BuildContext context) {
    return _AsStacked(
      child: OverflowBar(
        alignment: MainAxisAlignment.spaceBetween,
        spacing: _beside,
        overflowSpacing: _under,
        overflowAlignment: OverflowBarAlignment.start,
        children: [words, action],
      ),
    );
  }
}

class _AsStacked extends SingleChildRenderObjectWidget {
  const _AsStacked({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderAsStacked();
}

class _RenderAsStacked extends RenderProxyBox {
  List<RenderBox> get _parts {
    final parts = <RenderBox>[];
    child?.visitChildren((part) => parts.add(part as RenderBox));
    return parts;
  }

  @override
  double computeMinIntrinsicWidth(double height) => _parts.fold(
    0,
    (widest, part) =>
        math.max(widest, part.getMinIntrinsicWidth(double.infinity)),
  );

  @override
  double computeMinIntrinsicHeight(double width) =>
      _heightAt(width, (part, w) => part.getMinIntrinsicHeight(w));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _heightAt(width, (part, w) => part.getMaxIntrinsicHeight(w));

  /// As `OverflowBar` lays the parts out at [width]: each at its own width,
  /// side by side while those and the space between fit, or else each at
  /// [width], one under the other.
  double _heightAt(double width, double Function(RenderBox, double) height) {
    final parts = _parts;
    if (parts.isEmpty) return 0;
    final own = [
      for (final part in parts)
        math.min(part.getMaxIntrinsicWidth(double.infinity), width),
    ];
    final sideBySide =
        own.reduce((a, b) => a + b) +
            GroupCardWords._beside * (parts.length - 1) <=
        width;
    if (sideBySide) {
      var tallest = 0.0;
      for (var i = 0; i < parts.length; i++) {
        tallest = math.max(tallest, height(parts[i], own[i]));
      }
      return tallest;
    }
    return parts.fold<double>(0, (sum, part) => sum + height(part, width)) +
        GroupCardWords._under * (parts.length - 1);
  }
}
