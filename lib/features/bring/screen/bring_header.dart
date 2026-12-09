import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// The bring list's title in `title1`, and under it the line in `callout`
/// and `text-muted` (MvpBring: `space-2` `space-1` `space-1` round the
/// title, `space-4` under the line).
///
/// The line takes a new count in place (Motion 20, "the count line takes
/// the new total"): it settles up from `space-1` in `durationFast`, and
/// with Reduce Motion on it crossfades (`TickIn`).
///
/// The line keeps the tallest height it has had at this width, so a count
/// that needs one line fewer leaves the tiles below where they were
/// (Motion 20: "Tiles keep their places when you claim, so nothing
/// jumps").
class BringHeader extends StatelessWidget {
  const BringHeader({super.key, required this.title, required this.line});

  final String title;
  final String line;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space1,
        AppSpacing.space2,
        AppSpacing.space1,
        AppSpacing.space4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space1,
        children: [
          Semantics(
            header: true,
            child: OneWordFits(
              title,
              style: AppTextStyles.title1.copyWith(color: c.text),
            ),
          ),
          Semantics(
            liveRegion: true,
            child: _KeepsTallest(
              child: TickIn(
                value: line,
                child: Text(
                  line,
                  style: AppTextStyles.callout.copyWith(color: c.textMuted),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// [child], at least as tall as it has been since its width last changed.
class _KeepsTallest extends SingleChildRenderObjectWidget {
  const _KeepsTallest({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderTallest();
}

class _RenderTallest extends RenderProxyBox {
  double _tallest = 0;
  double? _width;

  @override
  void performLayout() {
    final kid = child;
    if (kid == null) {
      size = constraints.smallest;
      return;
    }
    if (_width != constraints.maxWidth) {
      _width = constraints.maxWidth;
      _tallest = 0;
    }
    kid.layout(constraints, parentUsesSize: true);
    _tallest = math.max(_tallest, kid.size.height);
    size = constraints.constrain(Size(kid.size.width, _tallest));
  }
}
