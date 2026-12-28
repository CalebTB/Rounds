import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/collage_amounts.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'collage_layout.dart';

/// The three layouts under a collage, side by side, each a little picture
/// of itself over its name (V2CollageGrid): the picked one in `text` with
/// a `Hairlines.ring` edge, the others `text-subtle` with the `outline`
/// edge. A screen reader hears a radio group.
class CollageLayoutChoice extends StatelessWidget {
  const CollageLayoutChoice({
    super.key,
    required this.picked,
    required this.onPicked,
  });

  final CollageLayout picked;
  final ValueChanged<CollageLayout> onPicked;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return AppTileGrid(
      semanticLabel: strings.collageLayouts,
      exclusive: true,
      columns: CollageLayout.values.length,
      tiles: [
        for (final layout in CollageLayout.values)
          _LayoutTile(
            layout: layout,
            name: switch (layout) {
              CollageLayout.grid => strings.collageLayoutGrid,
              CollageLayout.big => strings.collageLayoutBig,
              CollageLayout.prints => strings.collageLayoutPrints,
            },
            picked: layout == picked,
            onTap: () {
              if (layout == picked) return;
              unawaited(HapticFeedback.lightImpact());
              onPicked(layout);
            },
          ),
      ],
    );
  }
}

class _LayoutTile extends StatelessWidget {
  const _LayoutTile({
    required this.layout,
    required this.name,
    required this.picked,
    required this.onTap,
  });

  final CollageLayout layout;
  final String name;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onTap,
      selected: picked,
      child: KeptTween<double>(
        tween: Tween(end: picked ? 1 : 0),
        duration: AppDurations.durationFast,
        curve: AppEasing.easeSettle,
        builder: (context, t, _) {
          final ink = Color.lerp(c.textSubtle, c.text, t)!;
          return DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(AppRadii.radiusMd),
              border: Border.all(
                color: Color.lerp(c.outline, c.text, t)!,
                width: lerpDouble(const BorderSide().width, Hairlines.ring, t)!,
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.rowMin + AppSpacing.space6,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.space2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.space1,
                  children: [
                    CollageLayoutMark(layout: layout, color: ink),
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.label.copyWith(color: ink),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A little picture of [layout] with four photos in it, taller than it is
/// wide, as the collage is: drawn from the same cells, its prints leaning
/// more so it shows at this size.
class CollageLayoutMark extends StatelessWidget {
  const CollageLayoutMark({
    super.key,
    required this.layout,
    required this.color,
  });

  final CollageLayout layout;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(CollageAmounts.markWidth, CollageAmounts.markHeight),
    painter: _MarkPainter(layout, color),
  );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.layout, this.color);

  final CollageLayout layout;
  final Color color;

  /// The photos a mark shows, as many as the board's.
  static const _photos = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final room = (Offset.zero & size).deflate(CollageAmounts.markMargin);
    final paint = Paint()..color = color;
    for (final cell in collageCells(layout, _photos)) {
      final box = Rect.fromLTWH(
        room.left + cell.left * room.width,
        room.top + cell.top * room.height,
        cell.wide * room.width,
        cell.tall * room.height,
      ).deflate(CollageAmounts.markGap / 2);
      canvas
        ..save()
        ..translate(box.center.dx, box.center.dy)
        ..rotate(cell.lean * CollageAmounts.markLean * math.pi / 180)
        ..drawRRect(
          RRect.fromRectAndRadius(
            box.shift(-box.center),
            const Radius.circular(CollageAmounts.markCorner),
          ),
          paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.layout != layout || old.color != color;
}
