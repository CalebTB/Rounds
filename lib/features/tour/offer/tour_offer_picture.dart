import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/theme/tour_offer_picture_amounts.dart';
import '../../../core/widgets/icons/app_icon.dart';
import '../../../core/widgets/icons/app_icons.dart';

/// The offer's small drawing of a tip (V2TourOffer): Home's top bar, the
/// selector on one side and the bell, New and a face on the other, with
/// New ringed in coral; a tip under it pointing up at New, with two lines,
/// three dots and a Next; and a card under that.
///
/// A 16:9 panel of `bg`, `radius-lg`, with the 1px `outline` edge, padded
/// `space-3` top and bottom and `space-4` at the sides, as What's new's
/// pictures are. The drawing has no words, keeps its drawn size at every
/// text size, and is laid out at least as wide as on the boards' phone,
/// shrinking whole in a narrower window. A screen reader hears it as one
/// image, named by the window around it.
class TourOfferPicture extends StatelessWidget {
  const TourOfferPicture({super.key});

  static const _corners = BorderRadius.all(Radius.circular(AppRadii.radiusLg));

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: WhatsNewAmounts.pictureAspect,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.bg,
            borderRadius: _corners,
            border: Border.all(color: c.outline),
          ),
          child: ClipRRect(
            borderRadius: _corners,
            child: LayoutBuilder(
              builder: (context, space) {
                final drawn = math.max(
                  space.maxWidth,
                  TourOfferPictureAmounts.drawnWidth,
                );
                return FittedBox(
                  fit: BoxFit.fitWidth,
                  alignment: Alignment.topCenter,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: drawn,
                    height: drawn / WhatsNewAmounts.pictureAspect,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: AppSpacing.space3,
                        horizontal: AppSpacing.space4,
                      ),
                      child: OverflowBox(
                        minHeight: 0,
                        maxHeight: double.infinity,
                        alignment: Alignment.topCenter,
                        child: _Drawing(),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The top bar, the tip and the card, `space-3` apart.
class _Drawing extends StatelessWidget {
  const _Drawing();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space3,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const _Selector(),
            Row(
              spacing: TourOfferPictureAmounts.gap,
              children: [
                const _Control(icon: AppIcons.bell),
                const _Control(icon: AppIcons.plus, ringed: true),
                _Dot(size: TourOfferPictureAmounts.control, color: c.mint),
              ],
            ),
          ],
        ),
        const Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Padding(
            padding: EdgeInsetsDirectional.only(
              end: TourOfferPictureAmounts.tipEnd,
            ),
            child: _Tip(),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppRadii.radiusSm),
            border: Border.all(color: c.outline),
          ),
          child: const SizedBox(height: TourOfferPictureAmounts.control),
        ),
      ],
    );
  }
}

/// The drawn group selector: a `fill` pill with the group's `lavender`
/// tile and its name as a line.
class _Selector extends StatelessWidget {
  const _Selector();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.fill,
        borderRadius: BorderRadius.circular(AppRadii.radiusPill),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: TourOfferPictureAmounts.selectorRoom,
          top: TourOfferPictureAmounts.selectorRoom,
          bottom: TourOfferPictureAmounts.selectorRoom,
          end: TourOfferPictureAmounts.selectorEnd,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: TourOfferPictureAmounts.gap,
          children: [
            _Dot(size: TourOfferPictureAmounts.selectorTile, color: c.lavender),
            _Bar(width: TourOfferPictureAmounts.nameBar, color: c.textSubtle),
          ],
        ),
      ),
    );
  }
}

/// A drawn round control on `fill`, its icon in `text`; New's carries the
/// coral ring and its `coral-tint` halo.
class _Control extends StatelessWidget {
  const _Control({required this.icon, this.ringed = false});

  final AppIcons icon;
  final bool ringed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.fill,
        shape: BoxShape.circle,
        boxShadow: ringed
            ? [
                BoxShadow(
                  color: c.coralTint,
                  spreadRadius: TourOfferPictureAmounts.ringHalo,
                ),
                BoxShadow(
                  color: c.coral,
                  spreadRadius: TourOfferPictureAmounts.ringWidth,
                ),
              ]
            : null,
      ),
      child: SizedBox(
        width: TourOfferPictureAmounts.control,
        height: TourOfferPictureAmounts.control,
        child: Center(
          child: AppIcon(
            icon,
            size: TourOfferPictureAmounts.controlIcon,
            color: c.text,
          ),
        ),
      ),
    );
  }
}

/// The drawn tip: a `raised` bubble with `shadow-control` and the
/// `outline` edge, its pointer up at New, its title and line as lines,
/// then its dots and its Next.
class _Tip extends StatelessWidget {
  const _Tip();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const pointer = TourOfferPictureAmounts.pointerSize;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: c.raised,
            borderRadius: BorderRadius.circular(AppRadii.radiusSm),
            border: Border.all(color: c.outline),
            boxShadow: context.shadows.shadowControl,
          ),
          child: SizedBox(
            width: TourOfferPictureAmounts.tipWidth,
            child: Padding(
              padding: const EdgeInsets.all(TourOfferPictureAmounts.tipPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: TourOfferPictureAmounts.gap,
                children: [
                  _Bar(width: TourOfferPictureAmounts.titleBar, color: c.text),
                  _Bar(
                    width: TourOfferPictureAmounts.lineBar,
                    color: c.textSubtle,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(
                      top: TourOfferPictureAmounts.footGap,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          spacing: TourOfferPictureAmounts.dotGap,
                          children: [
                            _Bar(
                              width: TourOfferPictureAmounts.dotCurrentWidth,
                              height: TourOfferPictureAmounts.dot,
                              color: c.plum,
                            ),
                            for (var i = 0; i < 2; i++)
                              _Dot(
                                size: TourOfferPictureAmounts.dot,
                                color: c.textSubtle,
                              ),
                          ],
                        ),
                        _Bar(
                          width: TourOfferPictureAmounts.buttonWidth,
                          height: TourOfferPictureAmounts.buttonHeight,
                          color: c.plum,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        PositionedDirectional(
          top: -TourOfferPictureAmounts.pointerOut,
          end: TourOfferPictureAmounts.pointerEnd,
          child: Transform.rotate(
            angle: math.pi / 4,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.raised,
                borderRadius: BorderRadius.circular(
                  TourOfferPictureAmounts.pointerRadius,
                ),
              ),
              child: const SizedBox(width: pointer, height: pointer),
            ),
          ),
        ),
      ],
    );
  }
}

/// A drawn line, pill-ended: words, a dot pill or a button.
class _Bar extends StatelessWidget {
  const _Bar({
    required this.width,
    required this.color,
    this.height = TourOfferPictureAmounts.bar,
  });

  final double width;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(AppRadii.radiusPill),
    ),
    child: SizedBox(width: width, height: height),
  );
}

/// A drawn round: a tile, a face or a dot.
class _Dot extends StatelessWidget {
  const _Dot({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: SizedBox(width: size, height: size),
  );
}
