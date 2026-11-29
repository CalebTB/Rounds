// Create and Edit event hold on the smallest, an everyday and the largest
// phone, at the default, twice and the largest text, with Bold Text off
// and on: empty and with the longest content, the Where sheet open, and
// the keyboard up. Nothing is cut short, the form scrolls instead of
// clipping, no word is broken, and the main button can always be reached.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/app_harness.dart';
import '../../support/fake_time_zone.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'event_form_support.dart';

/// About the height of the phone's keyboard, in points.
const double keyboardHeight = 300;

/// The longest name, place and address the limits take, in everyday
/// words: 60, 60 and 200 characters.
const longName = 'Friendsgiving potluck and board games at the yellow house!!!';
const longPlace =
    'The big yellow house on the corner by the old train station.';
const longAddress =
    '214 Maple Street, Apartment 3B, around the back past the blue '
    'garage door, ring the second buzzer and come up the stairs to the '
    'top floor, Springfield, IL 62704, the one with all the lights on, okay?!';

/// The longest note, 500 characters.
final String longNote = () {
  const sentence = 'Doors at 5, food around 6. Bring a chair if you can. ';
  final note = (sentence * 10).substring(0, 500);
  return note;
}();

/// The Where field's address, one line ending in "…" as MvpCreate draws
/// it (`white-space: nowrap; text-overflow: ellipsis`), the whole of it in
/// the sheet. A line cut short on purpose is always wider than its box.
const addressLine = {longAddress};

void main() {
  setUpAll(() async {
    await loadRoboto();
    await loadRobotoAsIphoneFont();
  });

  test('the long content is as long as the limits', () {
    expect(longName.runes.length, 60);
    expect(longPlace.runes.length, 60);
    expect(longAddress.runes.length, 200);
    expect(longNote.runes.length, 500);
  });

  /// Every part of the form, reachable and with nothing cut short.
  List<Finder> parts({required bool long}) => [
    nameField,
    dateRow,
    timeRow,
    if (long) find.text(longPlace) else whereField,
    noteField,
    find.text(strings.eventFormAddHeading.toUpperCase()),
    find.text(strings.eventFormSecretSanta),
    find.text(strings.eventFormSecretSantaNote),
    santaSwitch,
  ];

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      for (final bold in [false, true]) {
        final where =
            'on the ${phone.name} at ${scale}x text'
            '${bold ? ' with Bold Text' : ''}';
        // On Android, and on iPhone, whose own font and wheels it uses.
        final phones = TargetPlatformVariant({
          TargetPlatform.android,
          TargetPlatform.iOS,
        });

        void boldText(WidgetTester tester) {
          if (!bold) return;
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(boldText: true);
          addTearDown(
            tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
          );
        }

        testWidgets('the empty form: nothing is cut short and Send stays on '
            'screen $where', (tester) async {
          boldText(tester);
          final world = FormWorld();
          await world.pump(tester, phone: phone, textScale: scale);
          await openCreate(tester);
          // The keyboard isn't up in this test; only the layout is.
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await expectReachable(tester, topBarText(strings.topBarCancel));
          await expectReachable(tester, topBarText(strings.eventFormNewTitle));
          for (final part in parts(long: false)) {
            await expectReachable(tester, part);
          }
          await expectReachable(tester, find.text(strings.eventFormSendHint));
          await expectReachable(tester, mainButton, whole: true);
          expectNoBrokenWords(tester);
        }, variant: phones);

        testWidgets('the longest content, filled in and in Edit: nothing is '
            'cut short but the address\'s one line $where', (tester) async {
          boldText(tester);
          final world = FormWorld();
          final id = world.addSamsEvent(
            title: longName,
            start: StartsAt(
              FakeTimeZone.central.momentAt(
                const CalendarDay(2026, 12, 30),
                const ClockTime(22, 45),
              ),
            ),
            placeName: longPlace,
            address: longAddress,
            note: longNote,
            secretSanta: true,
          );
          await world.pump(
            tester,
            phone: phone,
            textScale: scale,
            timeZone: FakeTimeZone.central,
          );
          await openEdit(tester, id);
          expect(tester.takeException(), isNull);
          expect(valueOf(tester, dateRow), 'Wed, Dec 30');
          expect(valueOf(tester, timeRow), '10:45 PM');
          for (final part in parts(long: true)) {
            await expectReachable(tester, part);
          }
          // The address is one line ending in "…", as MvpCreate draws it;
          // the sheet shows the whole of it.
          final address = tester.renderObject<RenderParagraph>(
            find.descendant(of: whereField, matching: find.text(longAddress)),
          );
          expect(address.didExceedMaxLines, isTrue);
          await expectReachable(tester, clearTime);
          await type(tester, nameField, '');
          await expectReachable(tester, find.text(strings.eventFormSaveHint));
          await expectReachable(tester, mainButton, whole: true);
          expectNoBrokenWords(tester, widerThanBox: addressLine);
        }, variant: phones);

        testWidgets('the Where sheet, empty and with the longest place and '
            'address, holds $where', (tester) async {
          boldText(tester);
          final world = FormWorld();
          await world.pump(tester, phone: phone, textScale: scale);
          await openCreate(tester);
          await tapShown(tester, whereField);
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          for (final part in [
            find.text(strings.eventFormWhereTitle),
            placeField,
            addressField,
            find.text(strings.eventFormWhereDone),
          ]) {
            await expectReachable(tester, part);
          }
          expectNoBrokenWords(tester);

          await type(tester, placeField, longPlace);
          await type(tester, addressField, longAddress);
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
          await expectReachable(tester, find.text(strings.eventFormWhereDone));
          // The Where field under the sheet now shows the address.
          expectNoBrokenWords(tester, widerThanBox: addressLine);
        }, variant: phones);

        testWidgets('with the keyboard up on the name, it shows above the '
            'keyboard and Send can be reached $where', (tester) async {
          boldText(tester);
          final world = FormWorld();
          await world.pump(tester, phone: phone, textScale: scale);
          await openCreate(tester);
          tester.view
            ..viewInsets = const FakeViewPadding(bottom: keyboardHeight)
            ..padding = FakeViewPadding(top: phone.safeArea.top);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final keyboardTop = phone.size.height - keyboardHeight;
          final name = tester.getRect(editableIn(nameField));
          expect(name.top, greaterThanOrEqualTo(phone.safeArea.top));
          expect(name.bottom, lessThanOrEqualTo(keyboardTop));
          // Pinned above the keyboard, or, with no room for it there, after
          // the fields (`PinnedActionBody`), scrolled to.
          if (find.byType(AppButton).evaluate().isEmpty) {
            await tester.dragUntilVisible(
              find.byType(AppButton),
              find.byType(Scrollable).first,
              const Offset(0, -100),
            );
            await tester.pumpAndSettle();
          }
          // At about 3.1x on the smallest phone the room above the
          // keyboard (118 pt) is shorter than the wrapped button (220 pt):
          // it is read and tapped by scrolling, and whole once the keyboard
          // goes down (the empty form's test).
          await expectReachable(tester, mainButton);
          expect(
            tester.getRect(mainButton).bottom,
            lessThanOrEqualTo(keyboardTop),
          );
          expectNoBrokenWords(tester);
        }, variant: phones);

        testWidgets('the Where sheet with the keyboard up: the field being '
            'typed in shows above it, and Done can be reached $where', (
          tester,
        ) async {
          boldText(tester);
          final world = FormWorld();
          await world.pump(tester, phone: phone, textScale: scale);
          await openCreate(tester);
          await tapShown(tester, whereField);
          await type(tester, addressField, longAddress);
          tester.view
            ..viewInsets = const FakeViewPadding(bottom: keyboardHeight)
            ..padding = FakeViewPadding(top: phone.safeArea.top);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final keyboardTop = phone.size.height - keyboardHeight;
          final typing = tester.getRect(editableIn(addressField));
          expect(typing.top, greaterThanOrEqualTo(phone.safeArea.top));
          expect(typing.bottom, lessThanOrEqualTo(keyboardTop));
          await expectReachable(tester, find.text(strings.eventFormWhereDone));
          expect(
            tester.getRect(find.text(strings.eventFormWhereDone)).bottom,
            lessThanOrEqualTo(keyboardTop),
          );
          // With no place name the address is the Where field's main line,
          // in full: nothing under the sheet is cut short.
          expectNoBrokenWords(tester);
        }, variant: phones);
      }
    }
  }

  testWidgets('Send to a 40-character group name, at about 3.1x on the '
      'smallest phone, wraps between words and can be read and tapped', (
    tester,
  ) async {
    const name = 'Saturday Morning Pancake and Coffee Crew';
    expect(name.runes.length, 40);
    final world = FormWorld(groupName: name);
    await world.pump(tester, phone: smallestPhone, textScale: largestTextScale);
    await openCreate(tester);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    // This tall, the button gives way and comes after the fields
    // (`PinnedActionBody`), scrolled to.
    if (find.byType(AppButton).evaluate().isEmpty) {
      await tester.dragUntilVisible(
        find.byType(AppButton),
        find.byType(Scrollable).first,
        const Offset(0, -100),
      );
      await tester.pumpAndSettle();
    }
    final send = find.text(strings.eventFormSendTo(name));
    expect(send, findsOneWidget);
    // About 490 pt tall here, against about 400 under the top bar: it is
    // read, its top and its end each scrolled into view, and tapped.
    await expectReachable(tester, mainButton);
    await expectReachable(tester, send);
    await tester.ensureVisible(mainButton);
    await tester.pumpAndSettle();
    expect(mainButton.hitTestable(), findsOneWidget);
    expectNoBrokenWords(tester);
  });
}
