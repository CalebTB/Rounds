import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/theme/whats_new_picture_amounts.dart';
import '../../../core/widgets/avatar/avatar_circle.dart';
import '../../../core/widgets/avatar/avatar_color.dart';
import '../../../core/widgets/icons/app_icon.dart';
import '../../../core/widgets/icons/app_icons.dart';

/// The ground every What's new card picture is drawn on (V2WhatsNew): a
/// 16:9 panel of `bg`, `radius-lg`, with the 1px `outline` edge, padded
/// `space-4`, its drawing laid out as a column.
///
/// Drawn the way the board draws it: the drawing keeps its own height, and
/// what doesn't fit the panel is cut off at its edge, evenly top and bottom
/// when [centered], at the bottom otherwise. It is laid out at least as
/// wide as on the boards' phone and, in a narrower window, shrinks as one
/// image (Builds 8: the picture keeps its drawn size). Text inside keeps its drawn
/// size at every text size (whats-new-1, Decided 13), and the drawing is
/// one image to a screen reader: the deck gives it the card's label.
class WhatsNewPicture extends StatelessWidget {
  const WhatsNewPicture({
    super.key,
    required this.children,
    this.centered = true,
    this.crossAxisAlignment = CrossAxisAlignment.stretch,
    this.spacing = AppSpacing.space2,
  });

  final List<Widget> children;

  /// True when the drawing sits in the middle of the panel
  /// (`justify-content: center`), false when it starts at the top.
  final bool centered;

  final CrossAxisAlignment crossAxisAlignment;
  final double spacing;

  static const _corners = BorderRadius.all(Radius.circular(AppRadii.radiusLg));

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Its own text ground, so the drawing's words take the theme's look
    // wherever the deck puts it.
    return ExcludeSemantics(
      child: MediaQuery.withNoTextScaling(
        child: Material(
          type: MaterialType.transparency,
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
                    // Drawn at least as wide as on the boards' phone, and
                    // shrunk as one image to fit a narrower window.
                    final drawn = math.max(
                      space.maxWidth,
                      WhatsNewPictureAmounts.drawnWidth,
                    );
                    return FittedBox(
                      fit: BoxFit.fitWidth,
                      alignment: centered
                          ? Alignment.center
                          : Alignment.topCenter,
                      clipBehavior: Clip.hardEdge,
                      child: SizedBox(
                        width: drawn,
                        height: drawn / WhatsNewAmounts.pictureAspect,
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.space4),
                          child: OverflowBox(
                            minHeight: 0,
                            maxHeight: double.infinity,
                            alignment: centered
                                ? Alignment.center
                                : Alignment.topCenter,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: crossAxisAlignment,
                              spacing: spacing,
                              children: children,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The coral ring round the new thing in a picture, the only pointing a
/// card does (V2WhatsNew: `box-shadow: 0 0 0 2px var(--coral), 0 0 0 6px
/// var(--coral-tint)`), following [corners].
class PictureRing extends StatelessWidget {
  const PictureRing({super.key, required this.corners, required this.child});

  final BorderRadius corners;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: corners,
        boxShadow: [
          BoxShadow(color: c.coralTint, spreadRadius: WhatsNewAmounts.ringHalo),
          BoxShadow(color: c.coral, spreadRadius: WhatsNewAmounts.ringWidth),
        ],
      ),
      child: child,
    );
  }
}

/// A drawn person: an `avatar-xs` circle with the first letter of [name]
/// in `caption-strong` on [color].
class PictureFace extends StatelessWidget {
  const PictureFace({super.key, required this.name, required this.color});

  final String name;
  final AvatarColor color;

  @override
  Widget build(BuildContext context) => AvatarCircle(
    initial: name.characters.first,
    color: color,
    box: AppSizes.avatarXs,
    initialStyle: AppTextStyles.captionStrong,
  );
}

/// A drawn chat bubble in `footnote`: a friend's on `surface` with the
/// `outline` edge, its tail corner at the bottom start, or your own on
/// `plum`, its tail corner at the bottom end.
class PictureBubble extends StatelessWidget {
  const PictureBubble({super.key, required this.words, this.mine = false});

  final String words;
  final bool mine;

  static const _round = Radius.circular(AppRadii.radiusLg);
  static const _tail = Radius.circular(AppRadii.radiusXs);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: mine ? c.plum : c.surface,
        borderRadius: BorderRadiusDirectional.only(
          topStart: _round,
          topEnd: _round,
          bottomStart: mine ? _round : _tail,
          bottomEnd: mine ? _tail : _round,
        ).resolve(Directionality.of(context)),
        border: mine ? null : Border.all(color: c.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.space2,
          horizontal: AppSpacing.space3,
        ),
        child: Text(
          words,
          style: AppTextStyles.footnote.copyWith(
            color: mine ? c.onPlum : c.text,
          ),
        ),
      ),
    );
  }
}

/// A friend's message as drawn: their face, then their bubble, bottoms
/// lined up.
class PictureFriendMessage extends StatelessWidget {
  const PictureFriendMessage({
    super.key,
    required this.name,
    required this.color,
    required this.words,
  });

  final String name;
  final AvatarColor color;
  final String words;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.end,
    spacing: AppSpacing.space2,
    children: [
      PictureFace(name: name, color: color),
      Flexible(child: PictureBubble(words: words)),
    ],
  );
}

/// A drawn pill button in `label`, at least `button-sm` tall, with an
/// optional icon before its words: Add to bring list, Not now, Sign the card.
class PicturePill extends StatelessWidget {
  const PicturePill({
    super.key,
    required this.words,
    required this.ground,
    required this.ink,
    this.icon,
    this.padding = const EdgeInsetsDirectional.symmetric(
      horizontal: AppSpacing.space3,
    ),
  });

  final String words;
  final Color ground;
  final Color ink;
  final AppIcons? icon;
  final EdgeInsetsDirectional padding;

  static const corners = BorderRadius.all(Radius.circular(AppRadii.radiusPill));

  @override
  Widget build(BuildContext context) {
    final mark = icon;
    return DecoratedBox(
      decoration: BoxDecoration(color: ground, borderRadius: corners),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.buttonSm),
        child: Padding(
          padding: padding,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.space1,
            children: [
              if (mark != null)
                AppIcon(
                  mark,
                  size: WhatsNewPictureAmounts.actionIcon,
                  color: ink,
                ),
              Text(words, style: AppTextStyles.label.copyWith(color: ink)),
            ],
          ),
        ),
      ),
    );
  }
}
