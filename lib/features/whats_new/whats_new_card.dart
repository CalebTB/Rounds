import 'package:flutter/widgets.dart';

import '../../core/launch/app_version.dart';
import '../../core/widgets/icons/app_icons.dart';
import '../../l10n/generated/app_localizations.dart';

/// A card's words, read from the strings file when the deck is drawn, so a
/// release can be named before the first frame (whats-new-1, Decided 16).
typedef WhatsNewWords = String Function(AppLocalizations l10n);

/// The kind of phone a card is for, when it isn't for both
/// (whats-new-1, Decided 17).
enum WhatsNewPhone {
  iPhone,
  android;

  /// Whether a phone running [platform] is this kind.
  bool matches(TargetPlatform platform) => switch (this) {
    WhatsNewPhone.iPhone => platform == TargetPlatform.iOS,
    WhatsNewPhone.android => platform == TargetPlatform.android,
  };
}

/// How much a release may say (whats-new-1, Decided 15). The counts are
/// asserted when a release is made; the words, which need the strings
/// file, by [WhatsNewRelease.overLimits], which a test runs.
abstract final class WhatsNewLimits {
  /// Feature cards in a release, Also new not counted.
  static const int cards = 4;

  /// Lines on the Also new card.
  static const int alsoLines = 5;

  /// Characters in a card's title.
  static const int title = 30;

  /// Characters in a card's line.
  static const int line = 90;

  /// Characters in one Also new line (Part G's default; no board sets it).
  static const int alsoLine = 50;
}

/// One feature card in the deck: a drawn picture of the place the feature
/// lives, with a coral ring around the new thing, then its title, one line
/// and an optional "where" line (V2WhatsNew, V2WhatsNewCard).
@immutable
class WhatsNewCard {
  const WhatsNewCard({
    required this.id,
    required this.title,
    required this.line,
    required this.picture,
    required this.pictureLabel,
    this.where,
    this.onlyOn,
  });

  /// A name for the card that stays the same across languages, such as
  /// `crewChat`. Keys and tests use it.
  final String id;

  final WhatsNewWords title;
  final WhatsNewWords line;

  /// Where the feature lives ("In every chat"), or null for none.
  final WhatsNewWords? where;

  /// The card's picture, built from tokens so it follows light and dark.
  /// Inside it, text keeps its drawn size.
  final WidgetBuilder picture;

  /// What a screen reader hears for the picture, as one image.
  final WhatsNewWords pictureLabel;

  /// The one kind of phone the card shows on, or null for both.
  final WhatsNewPhone? onlyOn;

  /// Whether the card shows on a phone running [platform].
  bool visibleOn(TargetPlatform platform) =>
      onlyOn == null || onlyOn!.matches(platform);
}

/// One line on the Also new card: an icon in its tile, and the words
/// (V2WhatsNewAlso).
@immutable
class WhatsNewAlsoLine {
  const WhatsNewAlsoLine({required this.icon, required this.words});

  final AppIcons icon;
  final WhatsNewWords words;
}

/// One release's preview: its version, its feature cards in order, and the
/// lines of its Also new card, which is always the last window. A release
/// with no Also new lines has no Also new window.
@immutable
class WhatsNewRelease {
  WhatsNewRelease({
    required this.version,
    required this.cards,
    this.also = const [],
  }) : assert(
         AppVersion.tryParse(version) != null,
         'A release version is major.minor.patch, such as 1.6.0',
       ),
       assert(cards.isNotEmpty || also.isNotEmpty, 'A release has a card'),
       assert(cards.length <= WhatsNewLimits.cards, 'At most four cards'),
       assert(also.length <= WhatsNewLimits.alsoLines, 'At most five lines');

  /// The whole version the cards are for, such as `1.6.0`. The build
  /// number never counts.
  final String version;

  final List<WhatsNewCard> cards;
  final List<WhatsNewAlsoLine> also;

  /// [version] as the stores write it, for the overline and the Settings
  /// row: `1.6` for 1.6.0, `1.6.1` for a fixes release (Decided 10).
  String get shownVersion => version.endsWith('.0')
      ? version.substring(0, version.length - 2)
      : version;

  /// The feature cards that show on a phone running [platform].
  List<WhatsNewCard> cardsOn(TargetPlatform platform) => [
    for (final card in cards)
      if (card.visibleOn(platform)) card,
  ];

  /// How many windows the deck has on [platform]: its cards, and Also new
  /// when there are lines for it. The dots count these.
  int windowsOn(TargetPlatform platform) =>
      cardsOn(platform).length + (also.isEmpty ? 0 : 1);

  /// Each word over its limit, as "crewChat title: 34 of 30", so a test
  /// can fail a card set that says too much. Empty when everything fits.
  List<String> overLimits(AppLocalizations l10n) => [
    for (final card in cards) ...[
      ?_over('${card.id} title', card.title(l10n), WhatsNewLimits.title),
      ?_over('${card.id} line', card.line(l10n), WhatsNewLimits.line),
    ],
    for (final (index, also) in also.indexed)
      ?_over('also ${index + 1}', also.words(l10n), WhatsNewLimits.alsoLine),
  ];

  static String? _over(String what, String words, int limit) =>
      words.characters.length > limit
      ? '$what: ${words.characters.length} of $limit'
      : null;
}
