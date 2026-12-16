import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/after_home/after_home_gate.dart';
import 'package:rounds/core/after_home/after_home_show.dart';
import 'package:rounds/core/widgets/icons/app_icons.dart';
import 'package:rounds/features/whats_new/release_cards.dart';
import 'package:rounds/features/whats_new/whats_new_card.dart';
import 'package:rounds/features/whats_new/whats_new_providers.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

/// The shape Part G agrees for What's new (whats-new-1, Part G; Done when
/// 14, shape only). Parts A to C fill it.
void main() {
  final strings = lookupAppLocalizations(const Locale('en'));

  WhatsNewCard card(
    String id, {
    String title = 'A title',
    String line = 'A line',
    WhatsNewPhone? onlyOn,
  }) => WhatsNewCard(
    id: id,
    title: (_) => title,
    line: (_) => line,
    picture: (_) => const SizedBox.shrink(),
    pictureLabel: (_) => 'A picture',
    onlyOn: onlyOn,
  );

  WhatsNewAlsoLine also(String words) =>
      WhatsNewAlsoLine(icon: AppIcons.chat, words: (_) => words);

  group('WhatsNewRelease', () {
    test('writes its version as the stores do', () {
      expect(
        WhatsNewRelease(version: '1.6.0', cards: [card('a')]).shownVersion,
        '1.6',
      );
      expect(
        WhatsNewRelease(version: '1.6.1', cards: [card('a')]).shownVersion,
        '1.6.1',
      );
      expect(
        WhatsNewRelease(version: '2.0.0', cards: [card('a')]).shownVersion,
        '2.0',
      );
      expect(
        WhatsNewRelease(version: '1.10.0', cards: [card('a')]).shownVersion,
        '1.10',
      );
    });

    test(
      'a card for one kind of phone shows only there, and the windows count only what shows',
      () {
        final release = WhatsNewRelease(
          version: '1.6.0',
          cards: [
            card('both'),
            card('ios', onlyOn: WhatsNewPhone.iPhone),
            card('droid', onlyOn: WhatsNewPhone.android),
          ],
          also: [also('One'), also('Two')],
        );
        expect(release.cardsOn(TargetPlatform.iOS).map((c) => c.id), [
          'both',
          'ios',
        ]);
        expect(release.cardsOn(TargetPlatform.android).map((c) => c.id), [
          'both',
          'droid',
        ]);
        expect(release.windowsOn(TargetPlatform.iOS), 3);
      },
    );

    test('a release with one card and no Also new has one window', () {
      final release = WhatsNewRelease(version: '1.6.1', cards: [card('fixes')]);
      expect(release.windowsOn(TargetPlatform.iOS), 1);
    });

    test('words over their limits are named, and words inside them pass', () {
      final fits = WhatsNewRelease(
        version: '1.6.0',
        cards: [
          card(
            'a',
            title: 'T' * WhatsNewLimits.title,
            line: 'L' * WhatsNewLimits.line,
          ),
        ],
        also: [also('A' * WhatsNewLimits.alsoLine)],
      );
      expect(fits.overLimits(strings), isEmpty);

      final over = WhatsNewRelease(
        version: '1.6.0',
        cards: [
          card(
            'a',
            title: 'T' * (WhatsNewLimits.title + 1),
            line: 'L' * (WhatsNewLimits.line + 1),
          ),
        ],
        also: [also('fine'), also('A' * (WhatsNewLimits.alsoLine + 1))],
      );
      expect(over.overLimits(strings), [
        'a title: 31 of 30',
        'a line: 91 of 90',
        'also 2: 51 of 50',
      ]);
    });

    test('the counts are asserted', () {
      expect(
        () => WhatsNewRelease(version: '1.6', cards: [card('a')]),
        throwsAssertionError,
      );
      expect(
        () => WhatsNewRelease(version: '1.6.0', cards: const []),
        throwsAssertionError,
      );
      expect(
        () => WhatsNewRelease(
          version: '1.6.0',
          cards: [for (var i = 0; i < 5; i++) card('$i')],
        ),
        throwsAssertionError,
      );
      expect(
        () => WhatsNewRelease(
          version: '1.6.0',
          cards: [card('a')],
          also: [for (var i = 0; i < 6; i++) also('$i')],
        ),
        throwsAssertionError,
      );
    });
  });

  test('the gate keeps its shows lowest order first', () {
    final gate = AfterHomeGate([_Show(20), _Show(10)]);
    expect(gate.shows.map((s) => s.order), [10, 20]);
  });

  test('until Part C, the app has no cards', () {
    expect(currentRelease(), isNull);
  });

  test('What\'s new is off until main.dart turns it on', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(whatsNewOnProvider), isFalse);
  });

  test('the frame\'s words are in the strings file', () {
    expect(strings.whatsNewTitle, 'What’s new');
    expect(strings.whatsNewOverline('1.6'), 'What’s new in 1.6');
    expect(strings.whatsNewCardOf(2, 5), 'Card 2 of 5');
    expect(
      strings.settingsWhatsNewDetail('Rounds', '1.6'),
      'See what came in Rounds 1.6.',
    );
  });
}

class _Show implements AfterHomeShow {
  _Show(this.order);

  @override
  final int order;

  @override
  Future<bool> isDue() async => false;

  @override
  Future<void> show(BuildContext context) async {}
}
