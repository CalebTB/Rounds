import 'package:flutter/widgets.dart';

/// The picture a card grows its page's picture from (Motion 61 · Card with
/// a cover, `CardOpenRoute`): put one round the card's picture and one
/// round the page's, each filling its own box. As the card opens, the one
/// picture moves and grows from the first to the second, over both.
///
/// Outside a card that opens, such as on a page opened from a link, it is
/// just [child].
class CardOpenPicture extends StatefulWidget {
  const CardOpenPicture({
    super.key,
    this.corners = BorderRadius.zero,
    required this.child,
  });

  /// How its box is rounded where it sits.
  final BorderRadius corners;

  /// The picture. It is drawn once more while it moves, so it must be
  /// ready at once where it has been shown before.
  final Widget child;

  @override
  State<CardOpenPicture> createState() => _CardOpenPictureState();
}

class _CardOpenPictureState extends State<CardOpenPicture> {
  CardPictureScope? _scope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = context
        .dependOnInheritedWidgetOfExactType<CardPictureScope>();
    if (scope?.slot != _scope?.slot) {
      _scope?.slot._all.remove(this);
      scope?.slot._all.add(this);
    }
    _scope = scope;
  }

  @override
  void dispose() {
    _scope?.slot._all.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final moves = _scope?.moves;
    if (moves == null) return widget.child;
    return AnimatedBuilder(
      animation: moves,
      builder: (context, child) =>
          Opacity(opacity: _scope!.hidden!() ? 0 : 1, child: child),
      child: widget.child,
    );
  }
}

/// Where a card's or a page's [CardOpenPicture] is, for the route that
/// moves it.
class CardPictureSlot {
  final _all = <_CardOpenPictureState>[];

  /// The newest one, as a page's own takes over from its skeleton's.
  _CardOpenPictureState? get _now {
    for (final one in _all.reversed) {
      if (one.mounted) return one;
    }
    return null;
  }

  bool get hasPicture => _now != null;

  /// Its box, laid out, or null with none.
  RenderBox? get box {
    final box = _now?.context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box;
  }

  BorderRadius get corners => _now?.widget.corners ?? BorderRadius.zero;
  Widget? get picture => _now?.widget.child;
}

/// Tells the [CardOpenPicture] under it which [slot] is theirs, and hides
/// it, in its place, while [hidden] says the route draws it instead; it
/// asks again each time [moves] does.
class CardPictureScope extends InheritedWidget {
  const CardPictureScope({
    super.key,
    required this.slot,
    this.moves,
    this.hidden,
    required super.child,
  }) : assert((moves == null) == (hidden == null));

  final CardPictureSlot slot;
  final Listenable? moves;
  final bool Function()? hidden;

  @override
  bool updateShouldNotify(CardPictureScope old) =>
      slot != old.slot || moves != old.moves;
}

/// One picture on its way between a card and its page: where it leaves,
/// where it lands, how each is rounded, and what to draw.
@immutable
class CardPictureMove {
  const CardPictureMove({
    required this.from,
    required this.to,
    required this.fromCorners,
    required this.toCorners,
    required this.picture,
  });

  final Rect from;
  final Rect to;
  final BorderRadius fromCorners;
  final BorderRadius toCorners;
  final Widget picture;

  /// The picture's box [grown] of the way.
  Rect at(double grown) => Rect.lerp(from, to, grown)!;
  BorderRadius cornersAt(double grown) =>
      BorderRadius.lerp(fromCorners, toCorners, grown)!;

  @override
  bool operator ==(Object other) =>
      other is CardPictureMove &&
      other.from == from &&
      other.to == to &&
      other.fromCorners == fromCorners &&
      other.toCorners == toCorners &&
      other.picture == picture;

  @override
  int get hashCode => Object.hash(from, to, fromCorners, toCorners, picture);
}
