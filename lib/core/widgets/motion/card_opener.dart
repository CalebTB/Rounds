import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'card_open_picture.dart';
import 'card_open_route.dart';
import 'reduce_motion.dart';

/// A card that grows into its page when tapped (Motion 14 · Card to event
/// page, `CardOpenRoute`): only event cards, from Home and Events. Every
/// other screen uses the normal push (Motion 10).
///
/// [card] builds the card with its tap; [page] the page it opens, pushed
/// on the navigator the card is in, so a tab's page keeps the tab bar.
/// Once the box has been drawn over it, and until Back has shrunk the page
/// home, the card on screen is hidden in its place, so the box is the only
/// card seen; with Reduce Motion on, which only crossfades, it stays.
///
/// A card with a picture that its page has too (`CardOpenPicture` round
/// each) grows the one into the other (Motion 61).
///
/// Key it by what the card shows, such as the event's id, so that when the
/// list moves while the page is up, Back still finds this card.
class CardOpener extends StatefulWidget {
  const CardOpener({
    super.key,
    required this.card,
    required this.page,
    this.radius = AppRadii.radiusMd,
    this.settings,
  });

  final Widget Function(BuildContext context, VoidCallback open) card;
  final WidgetBuilder page;

  /// The card's corners: `radius-md` for an event card, `radius-lg` for a
  /// hero card such as Home's Up next.
  final double radius;

  /// The page's name, for the navigator.
  final RouteSettings? settings;

  @override
  State<CardOpener> createState() => _CardOpenerState();
}

class _CardOpenerState extends State<CardOpener> {
  final _card = GlobalKey();
  final _picture = CardPictureSlot();
  bool _hidden = false;

  void _open() {
    final still = ReduceMotion.isOn(context);
    final route = CardOpenRoute<void>(
      card: _card,
      cardPicture: _picture,
      // The card again, as it is drawn now, untappable, for its words to
      // fade as it grows and as Back shrinks it; none once it has gone.
      closed: () => mounted ? widget.card(context, () {}) : null,
      builder: widget.page,
      radius: widget.radius,
      onCovered: still
          ? null
          : () {
              if (mounted) setState(() => _hidden = true);
            },
      settings: widget.settings,
    );
    unawaited(Navigator.of(context).push(route));
    route.animation!.addStatusListener((status) {
      if (status == AnimationStatus.dismissed && mounted) {
        setState(() => _hidden = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Visibility(
      key: _card,
      visible: !_hidden,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: CardPictureScope(
        slot: _picture,
        child: Builder(builder: (context) => widget.card(context, _open)),
      ),
    );
  }
}
