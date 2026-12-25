import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/icons/app_icons.dart';
import 'package:rounds/features/whats_new/release_cards.dart';
import 'package:rounds/features/whats_new/whats_new_card.dart';
import 'package:rounds/l10n/app_locale.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

/// The 1.6 cards (whats-new-1, Part C; Done when 13).
void main() {
  final strings = lookupAppLocalizations(const Locale('en'));
  final release = currentRelease()!;

  group('the 1.6 release', () {
    test('is for 1.6.0, on the line the release check reads', () {
      expect(whatsNewVersion, '1.6.0');
      expect(release.version, whatsNewVersion);
      expect(release.shownVersion, '1.6');
      // scripts/release.py's pattern (Part D), on the file as written.
      final file = File(
        'lib/features/whats_new/release_cards.dart',
      ).readAsStringSync();
      final line = RegExp(
        r"^const whatsNewVersion = '(\d+\.\d+\.\d+)';$",
        multiLine: true,
      ).allMatches(file);
      expect(line, hasLength(1));
      expect(line.single.group(1), whatsNewVersion);
    });

    test('has the four cards in the boards\' order, then Also new', () {
      expect(release.cards.map((card) => card.id), [
        'reactReply',
        'crewChat',
        'plansFromMessage',
        'birthday',
      ]);
      expect(release.also, hasLength(WhatsNewLimits.alsoLines));
      expect(release.cards.length, lessThanOrEqualTo(WhatsNewLimits.cards));
    });

    test('says everything inside its limits', () {
      expect(release.overLimits(strings), isEmpty);
    });

    test('words each card as release prep set it, tuned to the app', () {
      String words(WhatsNewWords? say) => say!(strings);
      final [react, crew, plans, birthday] = release.cards;
      expect(words(react.title), 'React and reply');
      expect(words(crew.title), 'Crew chat');
      expect(words(plans.title), 'Plans from a message');
      expect(words(birthday.title), 'A card for every birthday');
      // Only the crew chat makes an event or a date poll (Caleb, Dec 15).
      expect(words(plans.line), contains('In the crew chat'));
      // A plan opens on Home two weeks ahead (birthday_plan_days, bday-1).
      expect(words(birthday.where), contains('two weeks'));
      for (final card in release.cards) {
        expect(words(card.where), isNotEmpty, reason: card.id);
        expect(card.pictureLabel(strings), isNotEmpty, reason: card.id);
      }
      expect(release.also.map((line) => line.words(strings)), [
        'One-off plans with people outside your group',
        'Date polls and headcounts in the crew chat',
        'Mention a friend with @, even past a mute',
        'Hosts: nudge everyone who hasn’t answered',
        'Add a cost inside an event and split it',
      ]);
      expect(release.also.map((line) => line.icon), [
        AppIcons.ticket,
        AppIcons.poll,
        AppIcons.at,
        AppIcons.bell,
        AppIcons.planSplit,
      ]);
    });

    test('shows every card on both kinds of phone', () {
      for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
        expect(release.cardsOn(platform), hasLength(4), reason: '$platform');
        expect(release.windowsOn(platform), 5, reason: '$platform');
      }
      expect(release.cards.where((card) => card.onlyOn != null), isEmpty);
    });

    test('a card marked for one phone would leave the other, dots and all', () {
      final marked = WhatsNewRelease(
        version: whatsNewVersion,
        cards: [
          for (final (index, card) in release.cards.indexed)
            WhatsNewCard(
              id: card.id,
              title: card.title,
              line: card.line,
              where: card.where,
              picture: card.picture,
              pictureLabel: card.pictureLabel,
              onlyOn: index == 0 ? WhatsNewPhone.iPhone : null,
            ),
        ],
        also: release.also,
      );
      expect(marked.windowsOn(TargetPlatform.iOS), 5);
      expect(marked.windowsOn(TargetPlatform.android), 4);
      expect(
        marked.cardsOn(TargetPlatform.android).map((card) => card.id),
        isNot(contains('reactReply')),
      );
    });
  });

  group('the pictures', () {
    for (final (theme, name) in [
      (AppTheme.light, 'light'),
      (AppTheme.dark, 'dark'),
    ]) {
      for (final width in [320.0, 430.0]) {
        for (final textScale in [1.0, 3.0]) {
          testWidgets(
            'draw in $name on a $width-point phone at ${textScale}x text, '
            'with their words at their drawn size',
            (tester) async {
              await _pumpPictures(
                tester,
                release,
                theme: theme,
                width: width,
                textScale: textScale,
              );
              expect(tester.takeException(), isNull);
              for (final card in release.cards) {
                expect(
                  find.byKey(ValueKey(card.id)),
                  findsOneWidget,
                  reason: card.id,
                );
              }
              final paragraphs = tester.renderObjectList<RenderParagraph>(
                find.descendant(
                  of: find.byKey(const ValueKey('pictures')),
                  matching: find.byType(RichText),
                ),
              );
              expect(paragraphs, isNotEmpty);
              for (final paragraph in paragraphs) {
                expect(paragraph.textScaler, TextScaler.noScaling);
              }
            },
          );
        }
      }
    }

    testWidgets('are 16:9 and drawn in the window\'s width', (tester) async {
      await _pumpPictures(tester, release, theme: AppTheme.light, width: 390);
      for (final card in release.cards) {
        final size = tester.getSize(
          find.descendant(
            of: find.byKey(ValueKey(card.id)),
            matching: find.byType(AspectRatio),
          ),
        );
        expect(size.width / size.height, closeTo(16 / 9, 0.01));
      }
    });

    testWidgets(
      'are one image each to a screen reader, saying nothing inside',
      (tester) async {
        final semantics = tester.ensureSemantics();
        await _pumpPictures(tester, release, theme: AppTheme.light, width: 390);
        expect(
          find.bySemanticsLabel('Turkey’s handled. Who’s doing snacks?'),
          findsNothing,
        );
        expect(find.bySemanticsLabel(strings.chatPlanBring), findsNothing);
        semantics.dispose();
      },
    );
  });
}

/// Pumps each card's picture in a column, as wide as the deck's window
/// draws it on a phone [width] points wide: the window's side insets and
/// its `space-4` padding taken off.
Future<void> _pumpPictures(
  WidgetTester tester,
  WhatsNewRelease release, {
  required ThemeData theme,
  required double width,
  double textScale = 1,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, 2400);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, page) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: page!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          child: Padding(
            key: const ValueKey('pictures'),
            padding: const EdgeInsets.symmetric(
              horizontal: WhatsNewAmounts.sideInset + AppSpacing.space4,
            ),
            child: Column(
              spacing: AppSpacing.space4,
              children: [
                for (final card in release.cards)
                  KeyedSubtree(
                    key: ValueKey(card.id),
                    child: Builder(builder: card.picture),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
