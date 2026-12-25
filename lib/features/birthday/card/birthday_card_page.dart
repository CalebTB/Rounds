import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../birthday_models.dart';
import 'card_hero.dart';
import 'card_sheet.dart';

/// Where the card stands in Motion 49, each step 0 to 1: the confetti, the
/// greeting, the notes sheet, and each note by its index, oldest first.
typedef CardSteps = ({
  double confetti,
  double greeting,
  double sheet,
  double Function(int index) note,
});

/// The birthday card, full screen on plum (V2BdayCardOpen,
/// V2BdayCardThanks): its top (`CardHero`) over its notes (`CardSheet`),
/// which scroll under it to the end line and Say thanks.
///
/// While the top takes at most `BirthdayAmounts.cardHeroMostShare` of the
/// screen it stays put; at the largest text sizes, where it would take
/// more, the top and the notes scroll together, so nothing is cut off.
///
/// The phone's status bar draws light over the plum (`SystemBars.onPlum`),
/// and as the theme has it over the notes, when they scroll up behind it.
class BirthdayCardPage extends StatefulWidget {
  const BirthdayCardPage({
    super.key,
    required this.card,
    required this.personName,
    required this.onClose,
    this.onThanks,
    this.steps,
  });

  final BirthdayCard card;
  final String? personName;
  final VoidCallback onClose;

  /// Say thanks, on a card that came today; null leaves it off.
  final VoidCallback? onThanks;

  /// Motion 49's steps, or null when everything is in place.
  final CardSteps? steps;

  @override
  State<BirthdayCardPage> createState() => _BirthdayCardPageState();
}

class _BirthdayCardPageState extends State<BirthdayCardPage> {
  bool _scrollsWhole = false;
  bool _measured = false;
  double _heroTall = 0;
  Size? _room;
  TextScaler? _scaler;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scaler = MediaQuery.textScalerOf(context);
    if (scaler != _scaler) {
      _scaler = scaler;
      _scrollsWhole = false;
    }
  }

  /// Runs during layout: keeps the height, and switches to scrolling whole
  /// only after the frame.
  void _heroHeight(double height, double room) {
    _heroTall = height;
    // At the share the top is cut off: from the next frame it scrolls.
    final whole = height > room * BirthdayAmounts.cardHeroMostShare;
    if (!whole || _scrollsWhole || _measured) return;
    _measured = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measured = false;
      if (mounted &&
          _heroTall > room * BirthdayAmounts.cardHeroMostShare &&
          !_scrollsWhole) {
        setState(() => _scrollsWhole = true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final steps = widget.steps;
    final hero = CardHero(
      card: widget.card,
      personName: widget.personName,
      onClose: widget.onClose,
      confetti: steps?.confetti ?? 1,
      greeting: steps?.greeting ?? 1,
    );
    Widget sheet({required bool scrolls}) =>
        AnnotatedRegion<SystemUiOverlayStyle>(
          value: context.systemLook.bars,
          child: CardSheet(
            card: widget.card,
            onThanks: widget.onThanks,
            scrolls: scrolls,
            sheet: steps?.sheet ?? 1,
            note: steps?.note ?? (_) => 1,
          ),
        );
    final page = ColoredBox(
      color: context.colors.plum,
      child: LayoutBuilder(
        builder: (context, room) {
          final size = room.biggest;
          if (size != _room) {
            _room = size;
            _scrollsWhole = false;
          }
          if (_scrollsWhole) {
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [hero, sheet(scrolls: false)],
              ),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: size.height * BirthdayAmounts.cardHeroMostShare,
                ),
                child: MeasuredHeight(
                  onHeight: (height) => _heroHeight(height, size.height),
                  child: hero,
                ),
              ),
              Expanded(child: sheet(scrolls: true)),
            ],
          );
        },
      ),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemBars.onPlum,
      child: page,
    );
  }
}
