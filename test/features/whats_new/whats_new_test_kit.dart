import 'package:flutter/widgets.dart';
import 'package:rounds/features/whats_new/whats_new_card.dart';
import 'package:rounds/features/whats_new/whats_new_opener.dart';

/// A release of sample cards, standing in for Part C's.
WhatsNewRelease sampleRelease({String version = '1.6.0'}) => WhatsNewRelease(
  version: version,
  cards: [
    WhatsNewCard(
      id: 'sample',
      title: (_) => 'A sample card',
      line: (_) => 'A sample line.',
      picture: (_) => const SizedBox.shrink(),
      pictureLabel: (_) => 'A sample picture',
    ),
  ],
);

/// One opening of the deck.
typedef WhatsNewOpening = ({
  WhatsNewRelease release,
  bool fromSettings,
  bool rise,
});

/// Opens nothing: records each opening, standing in for Part B's deck.
class FakeWhatsNewOpener extends WhatsNewOpener {
  FakeWhatsNewOpener();

  final openings = <WhatsNewOpening>[];

  @override
  Future<void> open(
    BuildContext context,
    WhatsNewRelease release, {
    bool fromSettings = false,
    bool rise = false,
  }) async =>
      openings.add((release: release, fromSettings: fromSettings, rise: rise));
}
