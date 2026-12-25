// The phone's status bar over the opened birthday card: its clock and icons
// are light on the plum in both themes, and the theme's own over the notes.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/features/birthday/card/birthday_card_opener.dart';
import 'package:rounds/features/birthday/card/birthday_card_page.dart';

import '../../../support/app_harness.dart'
    show Phone, everydayPhone, largestTextScale, smallestPhone;
import '../../../support/fake_birthday_repository.dart';
import 'card_kit.dart';

/// Opens Priya's card from its envelope, to its last frame.
Future<void> openCard(
  WidgetTester tester, {
  Brightness brightness = Brightness.light,
  Phone phone = everydayPhone,
  double textScale = 1,
}) async {
  await pumpUnderCard(
    tester,
    birthdays: FakeBirthdayRepository.priya(caller: () => BdayPeople.priya),
    brightness: brightness,
    phone: phone,
    textScale: textScale,
  );
  unawaited(
    const BirthdayCardOpener().open(
      underCard(tester),
      BdayPeople.priyaPlan,
      fromWindow: false,
    ),
  );
  await tester.pumpAndSettle();
  final open = find.text(words.birthdayEnvelopeOpen);
  await tester.ensureVisible(open.last);
  await tester.pumpAndSettle();
  await tester.tap(open.hitTestable());
  await tester.pumpAndSettle();
  expect(find.byType(BirthdayCardPage), findsOneWidget);
}

/// What the phone was last asked to draw its bars as.
SystemUiOverlayStyle get bars => SystemChrome.latestStyle!;

void main() {
  final phones = TargetPlatformVariant(const {
    TargetPlatform.iOS,
    TargetPlatform.android,
  });

  for (final theme in Brightness.values) {
    testWidgets('light on the plum in the ${theme.name} theme', (tester) async {
      await openCard(tester, brightness: theme);
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        expect(bars.statusBarBrightness, Brightness.dark);
      } else {
        expect(bars.statusBarIconBrightness, Brightness.light);
        // Android's own buttons sit over the notes, on the theme's ground.
        expect(
          bars.systemNavigationBarIconBrightness,
          theme == Brightness.light ? Brightness.dark : Brightness.light,
        );
      }
    }, variant: phones);
  }

  testWidgets('dark again once the notes scroll up behind it', (tester) async {
    await openCard(tester, phone: smallestPhone, textScale: largestTextScale);
    expect(bars.statusBarIconBrightness, Brightness.light);
    await tester.scrollUntilVisible(
      find.text(words.birthdayCardSayThanks),
      200,
      scrollable: find
          .descendant(
            of: find.byType(BirthdayCardPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(bars.statusBarIconBrightness, Brightness.dark);
  }, variant: phones);
}
