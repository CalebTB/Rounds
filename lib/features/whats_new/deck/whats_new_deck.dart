import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../whats_new_card.dart';
import 'whats_new_also_view.dart';
import 'whats_new_card_view.dart';

/// The What's new deck over the blurred app (V2WhatsNew, V2WhatsNewCard,
/// V2WhatsNewAlso, V2WhatsNewOne, V2WhatsNewLarge): the coral overline
/// "WHAT'S NEW IN 1.6" with its sparkle, "What's new" and the X on the
/// blur; one window for each card that shows on this phone, then Also new
/// when the release has lines for it; the dots, and Next, or Done on the
/// last window. No Back button: a swipe right goes back.
///
/// A release with one window shows no peeks and no dots, and only Done.
/// The X, Done, a tap on the blur, a swipe down and Android's back gesture
/// all close it ([onClose]).
class WhatsNewDeck extends StatefulWidget {
  const WhatsNewDeck({
    super.key,
    required this.release,
    required this.onClose,
    this.platform,
  });

  final WhatsNewRelease release;
  final VoidCallback onClose;

  /// The phone's kind, for cards marked for one; the running phone's
  /// unless a test says.
  final TargetPlatform? platform;

  @override
  State<WhatsNewDeck> createState() => _WhatsNewDeckState();
}

class _WhatsNewDeckState extends State<WhatsNewDeck> {
  int _index = 0;

  late final List<WhatsNewCard> _cards = widget.release.cardsOn(
    widget.platform ?? defaultTargetPlatform,
  );

  int get _count => _cards.length + (widget.release.also.isEmpty ? 0 : 1);

  bool get _last => _index == _count - 1;

  void _next() {
    if (_last) {
      widget.onClose();
    } else {
      setState(() => _index++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return WindowFrame(
      onClose: widget.onClose,
      heading: WindowHeading(
        overline: l10n
            .whatsNewOverline(widget.release.shownVersion)
            .toUpperCase(),
        overlineIcon: AppIcons.sparkle,
        title: l10n.whatsNewTitle,
        closeLabel: l10n.whatsNewClose,
        onClose: widget.onClose,
      ),
      body: (context, fit) => WindowDeck(
        count: _count,
        index: _index,
        onIndex: (index) => setState(() => _index = index),
        inset: fit.inset,
        peeks: fit.peeks,
        fills: fit.fills,
        windowLabel: (index) => _count == 1
            ? l10n.whatsNewTitle
            : l10n.whatsNewCardOf(index + 1, _count),
        content: (context, index) => index < _cards.length
            ? WhatsNewCardView(card: _cards[index])
            : WhatsNewAlsoView(lines: widget.release.also),
      ),
      footer: (context, fit) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: fit.fills ? AppSpacing.space3 : AppSpacing.space4,
        children: [
          if (_count > 1)
            Center(
              child: WindowDots(
                index: _index,
                count: _count,
                label: l10n.whatsNewCardOf(_index + 1, _count),
              ),
            ),
          KeptSwitcher(
            duration: AppDurations.durationFast,
            switchInCurve: AppEasing.easeSettle,
            switchOutCurve: AppEasing.easeSettle,
            child: AppButton(
              key: ValueKey(_last),
              label: _last ? l10n.whatsNewDone : l10n.whatsNewNext,
              onPressed: _next,
            ),
          ),
        ],
      ),
    );
  }
}
