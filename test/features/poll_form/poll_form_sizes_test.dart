// Start a poll holds on the smallest, an everyday and the largest phone, at
// the default, twice and the largest text: empty, and with the longest
// content and the most days. Nothing is cut short but the address's one
// line, the form scrolls instead of clipping, the days wrap, no word is
// broken, and Send poll can always be reached.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/app_harness.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import '../event_form/event_form_sizes_test.dart'
    show keyboardHeight, longAddress, longName, longNote, longPlace;
import 'poll_form_support.dart';

/// Offers one more day: the Add tile, then the picker's OK on Android or
/// Done on iPhone, which keep the day it opens on, the day after the last.
Future<void> addNextDay(WidgetTester tester) async {
  await tapShown(tester, addTile);
  final android = find.byType(DatePickerDialog).evaluate().isNotEmpty;
  await tester.tap(
    android
        ? inPicker(find.text(materialOk(tester)))
        : find.text(strings.monthPickerDone),
  );
  await tester.pumpAndSettle();
}

/// Brings Send poll into the tree: at the largest text on a small phone it
/// gives way and comes after the fields (`PinnedActionBody`), scrolled to.
Future<void> showAction(WidgetTester tester) async {
  if (find.byType(AppButton).evaluate().isNotEmpty) return;
  await tester.dragUntilVisible(
    find.byType(AppButton),
    find.byType(Scrollable).first,
    const Offset(0, -100),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await loadRoboto();
    await loadRobotoAsIphoneFont();
  });

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';
      final phones = TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.iOS,
      });

      testWidgets('the empty form: nothing is cut short and Send poll stays '
          'on screen $where', (tester) async {
        final world = PollWorld();
        await world.pump(tester, phone: phone, textScale: scale);
        await openPoll(tester);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final part in [
          topBarText(strings.topBarCancel),
          topBarText(strings.pollFormTitle),
          nameField,
          find.text(strings.pollFormDaysHeading.toUpperCase()),
          addTile,
          find.text(strings.pollFormTimeNote),
          timeRow,
          whereField,
          noteField,
          find.text(pollHint),
        ]) {
          await expectReachable(tester, part);
        }
        await expectReachable(tester, mainButton, whole: true);
        expectNoBrokenWords(tester);
      }, variant: phones);

      testWidgets('the longest content and the most days: the days wrap, '
          'and nothing is cut short but the address\'s one line $where', (
        tester,
      ) async {
        final world = PollWorld();
        await world.pump(tester, phone: phone, textScale: scale);
        await openPoll(tester);
        await type(tester, nameField, longName);
        for (var i = 0; i < 5; i++) {
          await addNextDay(tester);
        }
        expect(dayTiles, findsNWidgets(5));
        expect(addTile, findsNothing);
        await tapShown(tester, timeRow);
        await tester.tap(
          find.byType(TimePickerDialog).evaluate().isNotEmpty
              ? find.text(materialOk(tester))
              : find.text(strings.monthPickerDone),
        );
        await tester.pumpAndSettle();
        await fillWhere(tester, place: longPlace, address: longAddress);
        await type(tester, noteField, longNote);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        for (final tile in dayTiles.evaluate()) {
          await expectReachable(tester, find.byWidget(tile.widget));
        }
        for (final part in [
          nameField,
          timeRow,
          clearTime,
          find.text(longPlace),
          noteField,
        ]) {
          await expectReachable(tester, part);
        }
        await tester.ensureVisible(whereField);
        await tester.pumpAndSettle();
        final address = tester.renderObject<RenderParagraph>(
          find.descendant(of: whereField, matching: find.text(longAddress)),
        );
        expect(address.didExceedMaxLines, isTrue);
        // The Where field's address is one line ending in "…", as
        // MvpPollNew draws it.
        expectNoBrokenWords(tester, widerThanBox: const {longAddress});
        await showAction(tester);
        await expectReachable(tester, find.text(strings.pollFormSentNote));
        await expectReachable(tester, mainButton, whole: true);
        expect(mainButtonEnabled(tester), isTrue);
        // Scrolled down to Send poll, the Where field may have left the
        // tree.
        expectNoBrokenWords(
          tester,
          widerThanBox: {
            if (find.text(longAddress).evaluate().isNotEmpty) longAddress,
          },
        );
      }, variant: phones);
    }
  }

  testWidgets('with the keyboard up on the name, it shows above the '
      'keyboard and Send poll can be reached', (tester) async {
    final world = PollWorld();
    await world.pump(tester, phone: smallestPhone);
    await openPoll(tester);
    tester.view
      ..viewInsets = const FakeViewPadding(bottom: keyboardHeight)
      ..padding = FakeViewPadding(top: smallestPhone.safeArea.top);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final keyboardTop = smallestPhone.size.height - keyboardHeight;
    final name = tester.getRect(editableIn(nameField));
    expect(name.bottom, lessThanOrEqualTo(keyboardTop));
    await showAction(tester);
    await expectReachable(tester, mainButton);
    expect(tester.getRect(mainButton).bottom, lessThanOrEqualTo(keyboardTop));
    expectNoBrokenWords(tester);
  });

  testWidgets('Send poll to a 40-character group name, at about 3.1x on the '
      'smallest phone, wraps between words and can be read', (tester) async {
    const name = 'Saturday Morning Pancake and Coffee Crew';
    final world = PollWorld(groupName: name);
    await world.pump(tester, phone: smallestPhone, textScale: largestTextScale);
    await openPoll(tester);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await showAction(tester);
    await expectReachable(tester, mainButton);
    await expectReachable(tester, find.text(strings.pollFormSendTo(name)));
    expectNoBrokenWords(tester);
  });
}
