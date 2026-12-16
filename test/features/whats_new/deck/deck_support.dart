import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/whats_new/deck/whats_new_deck.dart';
import 'package:rounds/features/whats_new/whats_new_card.dart';
import 'package:rounds/features/whats_new/whats_new_opener.dart';

import '../../../core/widgets/harness.dart';

/// Part B's own sample cards (whats-new-1, Part B): one tall card, one
/// with no where line, an Also new with five lines. The real 1.6 cards
/// are Part C's.
WhatsNewCard sampleCard(
  String id, {
  String? title,
  String line = 'Answer any message with a reaction, or reply under it.',
  String? where = 'In every chat',
  WhatsNewPhone? onlyOn,
  void Function(BuildContext context)? seen,
}) => WhatsNewCard(
  id: id,
  title: (_) => title ?? 'Card $id',
  line: (_) => line,
  where: where == null ? null : (_) => where,
  picture: (context) {
    seen?.call(context);
    return const Center(child: Text('Picture text'));
  },
  pictureLabel: (_) => 'Picture of $id',
  onlyOn: onlyOn,
);

/// The longest line a card may have, so this card is the tallest.
const tallLine =
    'Talk with your whole group, not just about one event, and see who is '
    'around this week.';

List<WhatsNewAlsoLine> sampleAlso() => [
  for (var i = 1; i <= 5; i++)
    WhatsNewAlsoLine(icon: AppIcons.chat, words: (_) => 'Smaller thing $i'),
];

/// Four cards and Also new: five windows.
WhatsNewRelease sampleRelease({void Function(BuildContext context)? seen}) =>
    WhatsNewRelease(
      version: '1.6.0',
      cards: [
        sampleCard('one', seen: seen),
        sampleCard('two', line: tallLine),
        sampleCard('three', where: null),
        sampleCard('four'),
      ],
      also: sampleAlso(),
    );

/// A fixes release: one card, no Also new.
WhatsNewRelease oneCardRelease() =>
    WhatsNewRelease(version: '1.6.1', cards: [sampleCard('fix')]);

/// Pumps a page with an Open button that opens [release]'s deck, from
/// Settings unless [fromSettings] is false, and taps it. With [settle]
/// it waits for the deck to rise.
Future<void> openDeck(
  WidgetTester tester,
  WhatsNewRelease release, {
  double width = 390,
  double height = 844,
  double textScale = 1,
  bool reduceMotion = false,
  bool fromSettings = true,
  bool settle = true,
  TargetPlatform platform = TargetPlatform.iOS,
}) async {
  await pumpComponent(
    tester,
    Builder(
      builder: (context) => Center(
        child: AppButton(
          label: 'Open',
          onPressed: () => const WhatsNewOpener().open(
            context,
            release,
            fromSettings: fromSettings,
          ),
        ),
      ),
    ),
    width: width,
    height: height,
    textScale: textScale,
    reduceMotion: reduceMotion,
    inList: false,
    platform: platform,
  );
  await tester.tap(find.text('Open'));
  if (settle) await tester.pumpAndSettle();
}

/// Whether the deck is up.
Finder get deck => find.byType(WhatsNewDeck);

/// The windows shown, without the hidden one that sizes the deck, from
/// the left.
List<Rect> windowRects(WidgetTester tester) {
  final rects = [
    for (final element in find.byType(AppWindow).evaluate())
      if (element.findAncestorWidgetOfExactType<Visibility>()?.visible ?? true)
        tester.getRect(find.byWidget(element.widget)),
  ]..sort((a, b) => a.left.compareTo(b.left));
  return rects;
}

/// The window in the middle of the screen.
Rect currentWindow(WidgetTester tester) => currentWindowOrNull(tester)!;

/// The window whose left edge is at [near], the deck's inset unless told,
/// or null while none is.
Rect? currentWindowOrNull(
  WidgetTester tester, {
  double near = WhatsNewAmounts.sideInset,
}) {
  for (final rect in windowRects(tester)) {
    if ((rect.left - near).abs() < 1) return rect;
  }
  return null;
}
