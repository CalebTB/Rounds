import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'card_open_picture.dart';
import 'dim.dart';
import 'edge_swipe_back.dart';
import 'keeps_motion_length.dart';
import 'reduce_motion.dart';

/// Motion 14 · Card to event page, a container transform: the card's box
/// grows from where the card is to fill the screen on `easeGlide` in
/// `durationBase`, its corners and its `surface` ground going to the
/// page's square `bg`; the card's words fade out in `durationFast` as it
/// grows, and the page's fade in, at full size, revealed by the box rather
/// than scaled with it, so nothing travels and text never stretches; the
/// screen behind sinks back to 94% and dims. Back plays it in reverse,
/// shrinking the page into its card. The page's own title and details rise
/// in, in order, as the page does that part (`EventScreen.opening`).
///
/// With a picture on the card and on the page (Motion 61 · Card with a
/// cover; `CardOpenPicture`), the picture itself moves and grows from the
/// one to the other, its corners with it, above everything else in the
/// box, and all of it runs on `easeSettle`. The page's own takes over as
/// it lands. Back takes it home the same way.
///
/// On iPhone a swipe in from the left edge takes it back, following the
/// finger; Android's back gesture pops it as any screen. With Reduce Motion
/// on the page crossfades in `durationFast` and nothing grows or sinks.
///
/// Push it with `CardOpener`, which holds the card, hides it once the box
/// has drawn over it, and shows it again when Back has shrunk the page
/// home. Back shrinks into the card as it is then, so an answer given on
/// the page shows on the card that the page shrinks into; and where the
/// card is then, after the list moved. When the card has gone, as when the
/// event left the list, the page fades out where it is instead.
///
/// Like the animations package's `OpenContainer`, which the board names,
/// it is a route of its own on the tab's navigator; that one scales the
/// card's and the page's words with the box and runs on its own curve and
/// scrim, which the board and the motion rules rule out. Tapping the tab
/// again closes it (`AppShell`).
class CardOpenRoute<T> extends PageRoute<T> with KeepsMotionLength<T> {
  CardOpenRoute({
    required this.card,
    required this.closed,
    required this.builder,
    this.radius = AppRadii.radiusMd,
    this.onCovered,
    CardPictureSlot? cardPicture,
    super.settings,
  }) : _cardPicture = cardPicture ?? CardPictureSlot();

  /// The card on screen, measured when the page opens and closes.
  final GlobalKey card;

  /// The card as it is drawn now, untappable, whose words fade out as it
  /// grows and back in as Back shrinks it; null once the card has gone.
  final Widget? Function() closed;

  /// The page.
  final WidgetBuilder builder;

  /// The card's corners, which the box's start from: `radius-md` for an
  /// event card, `radius-lg` for Home's Up next.
  final double radius;

  /// Called once the box has first been drawn over the card, so the card
  /// can hide without a frame of neither.
  final VoidCallback? onCovered;

  /// The card's picture, the copy's and the page's, when they have one.
  final CardPictureSlot _cardPicture;
  final _copyPicture = CardPictureSlot();
  final _pagePicture = CardPictureSlot();

  /// The picture on its way between them, or null while there isn't one
  /// at both ends.
  final _move = ValueNotifier<CardPictureMove?>(null);

  /// What says when the copy's and the page's own picture hide.
  late final Listenable _moves = Listenable.merge([animation, _move]);

  /// Whether this open or this Back has a picture to move, which runs it
  /// on `easeSettle`. Read as it starts, so the curve never changes under
  /// way.
  bool _settles = false;

  /// Where the card is in the navigator, at its full size, or null when
  /// there is no card to grow from or shrink into.
  Rect? _from;

  /// The card's copy as last read: at the open, then after each frame of
  /// Back.
  Widget? _copy;

  bool _covered = false;
  bool _following = false;
  bool _gone = false;

  /// The screen behind, inside its sink, where the card is measured
  /// without it.
  final GlobalKey _unsunk = GlobalKey();

  late final CurvedAnimation _glide = CurvedAnimation(
    parent: animation!,
    curve: AppEasing.easeGlide,
    reverseCurve: AppEasing.easeGlide.flipped,
  );
  late final CurvedAnimation _settle = CurvedAnimation(
    parent: animation!,
    curve: AppEasing.easeSettle,
    reverseCurve: AppEasing.easeSettle.flipped,
  );

  /// The share of `durationBase` a `durationFast` fade takes.
  static final double _fastShare =
      AppDurations.durationFast.inMicroseconds /
      AppDurations.durationBase.inMicroseconds;

  /// The page coming in and the card's words going: at the start of the
  /// open, and at the start of Back.
  late final CurvedAnimation _fade = CurvedAnimation(
    parent: animation!,
    curve: Interval(0, _fastShare, curve: AppEasing.easeSettle),
    reverseCurve: Interval(1 - _fastShare, 1, curve: AppEasing.easeSettle),
  );

  /// How much of the moving picture shows: all of it until it is about to
  /// land, then it gives way to the page's own, already under it, so what
  /// lies on that one comes in rather than appearing.
  double get _moving =>
      ((1 - animation!.value) / (_fastShare / 2)).clamp(0.0, 1.0);

  @override
  Duration get transitionDuration => AppDurations.durationBase;

  @override
  Duration get reverseTransitionDuration => AppDurations.durationBase;

  @override
  bool get maintainState => true;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  TickerFuture didPush() {
    _settles = _cardPicture.hasPicture;
    _follow();
    // The page is laid out after its first frame.
    _followAfterFrame();
    return super.didPush();
  }

  @override
  bool didPop(T? result) {
    if (!popGestureInProgress) _settles = _pagePicture.hasPicture;
    _follow();
    return super.didPop(result);
  }

  /// Into the card as it is now, where it is now: the list may have moved,
  /// and the answer changed, while the page was up. The screen behind only
  /// catches up once it shows again, as Back or a swipe back starts, so
  /// this is read again after each frame of either, once that frame's tree
  /// has settled. Once the card has gone the page fades out where it is.
  void _follow() {
    _copy = closed();
    if (_copy == null) {
      _from = null;
      _move.value = null;
      return;
    }
    _from = _measure(card.currentContext?.findRenderObject()) ?? _from;
    _move.value = _findMove();
  }

  /// The picture's two ends as they are now, or null without both.
  CardPictureMove? _findMove() {
    final from = _measure(_cardPicture.box);
    final landing = _pagePicture.box;
    final area = navigator?.context.findRenderObject();
    final picture = _pagePicture.picture;
    if (from == null || landing == null || picture == null) return null;
    if (area is! RenderBox) return null;
    return CardPictureMove(
      from: from,
      to: MatrixUtils.transformRect(
        landing.getTransformTo(area),
        Offset.zero & landing.size,
      ),
      fromCorners: _cardPicture.corners,
      toCorners: _pagePicture.corners,
      picture: picture,
    );
  }

  /// [_follow] once the frame being built is done.
  void _followAfterFrame() {
    if (_following) return;
    _following = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _following = false;
      // A route being popped isn't active, but is drawn until it goes.
      if (!_gone) _follow();
    });
  }

  @override
  void dispose() {
    _gone = true;
    _glide.dispose();
    _settle.dispose();
    _move.dispose();
    _fade.dispose();
    super.dispose();
  }

  /// The box of the card, or of its picture, in the navigator at its full
  /// size, or null once it has gone.
  ///
  /// While the screen behind is sunk it is measured inside the sink, which
  /// fills the navigator from its top left: so it is the same whether the
  /// sink is running on its curve or following a finger.
  Rect? _measure(RenderObject? box) {
    final area = navigator?.context.findRenderObject();
    if (box is! RenderBox || area is! RenderBox) return null;
    if (!box.attached || !box.hasSize || !area.hasSize) return null;
    final inside = _unsunk.currentContext?.findRenderObject();
    final from = inside is RenderBox && inside.attached ? inside : area;
    RenderObject? up = box;
    while (up != null && up != from) {
      up = up.parent;
    }
    if (up == null) return null;
    return MatrixUtils.transformRect(
      box.getTransformTo(from),
      Offset.zero & box.size,
    );
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => Semantics(
    scopesRoute: true,
    explicitChildNodes: true,
    child: builder(context),
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final c = context.colors;
    final still = ReduceMotion.isOn(context);
    return EdgeSwipeBack(
      route: this,
      child: LayoutBuilder(
        builder: (context, area) {
          final whole = Offset.zero & area.biggest;
          return AnimatedBuilder(
            animation: _moves,
            // The page keeps one place in the tree all the way, so it
            // keeps its state when the box has filled the screen.
            child: FadeTransition(
              opacity: _fade,
              child: CardPictureScope(
                slot: _pagePicture,
                moves: _moves,
                hidden: () => !still && _move.value != null && _moving >= 1,
                child: child,
              ),
            ),
            builder: (context, page) {
              // Going back, on its own or following a finger.
              if (animation.status == AnimationStatus.reverse ||
                  popGestureInProgress) {
                _followAfterFrame();
              }
              // With Reduce Motion on, or no card, the page only fades,
              // filling the screen from the start.
              final from = still ? null : _from;
              final grown = from == null
                  ? 1.0
                  : popGestureInProgress
                  ? animation.value
                  : (_settles ? _settle : _glide).value;
              final box = Rect.lerp(from ?? whole, whole, grown)!;
              final corners = BorderRadius.circular(
                lerpDouble(radius, 0, grown)!,
              );
              final card = _copy;
              final move = from == null || _moving <= 0 ? null : _move.value;
              if (from != null) _announceCovered();
              // A Material, for the card's words: on a navigator over the
              // tab bar (the crew chat's) nothing above gives them the
              // app's text style, and Flutter would underline them.
              return Material(
                type: MaterialType.transparency,
                child: Stack(
                  children: [
                    Positioned.fromRect(
                      rect: box,
                      child: ClipRRect(
                        borderRadius: corners,
                        child: DecoratedBox(
                          position: DecorationPosition.foreground,
                          decoration: BoxDecoration(
                            borderRadius: corners,
                            border: Border.all(
                              color: c.outline.withValues(alpha: 1 - grown),
                            ),
                          ),
                          child: ColoredBox(
                            color: from == null
                                ? Colors.transparent
                                : Color.lerp(c.surface, c.bg, grown)!,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                // The page at its full size, where it will
                                // be: the box reveals it.
                                Positioned(
                                  left: -box.left,
                                  top: -box.top,
                                  width: whole.width,
                                  height: whole.height,
                                  child: page!,
                                ),
                                // The card's words, at their own size, going.
                                if (from != null && card != null)
                                  Positioned(
                                    left: 0,
                                    top: 0,
                                    width: from.width,
                                    height: from.height,
                                    child: IgnorePointer(
                                      child: ExcludeSemantics(
                                        child: FadeTransition(
                                          opacity: ReverseAnimation(_fade),
                                          child: CardPictureScope(
                                            slot: _copyPicture,
                                            moves: _moves,
                                            hidden: () => _move.value != null,
                                            child: card,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                if (move != null)
                                  Positioned.fromRect(
                                    rect: move.at(grown).shift(-box.topLeft),
                                    child: IgnorePointer(
                                      child: ExcludeSemantics(
                                        child: Opacity(
                                          opacity: _moving,
                                          child: ClipRRect(
                                            borderRadius: move.cornersAt(grown),
                                            child: move.picture,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  /// Tells the card, after the first frame the box is drawn on screen,
  /// that it is covered.
  void _announceCovered() {
    if (_covered || offstage) return;
    _covered = true;
    final covered = onCovered;
    if (covered == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => covered());
  }

  /// The screen behind sinks back and dims as the box grows, in step with
  /// it, and comes back on Back (`listScale`, `listDim`). It replaces that
  /// screen's own push-under drift while this page is over it.
  @override
  DelegatedTransitionBuilder? get delegatedTransition => _sink;

  Widget? _sink(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    bool allowSnapshotting,
    Widget? child,
  ) {
    if (child == null) return null;
    if (ReduceMotion.isOn(context)) return child;
    final followsFinger =
        Navigator.maybeOf(context)?.userGestureInProgress ?? false;
    Animation<double> along(double end) => secondaryAnimation.drive(
      followsFinger
          ? Tween<double>(begin: 1, end: end)
          : Tween<double>(begin: 1, end: end).chain(
              CurveTween(
                curve: _settles ? AppEasing.easeSettle : AppEasing.easeGlide,
              ),
            ),
    );
    return ScaleTransition(
      scale: along(MotionAmounts.cardOpenSinkScale),
      child: DimTransition(
        brightness: along(MotionAmounts.cardOpenSinkBrightness),
        child: KeyedSubtree(key: _unsunk, child: child),
      ),
    );
  }
}
