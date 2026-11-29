// Join or start a group holds on the smallest and the largest phone, at the
// default and the largest text: each board (MvpGroup, MvpGroupBadCode,
// MvpGroupNew), the longest lines it can show, the toast, and the keyboard
// up. Nothing is clipped, and the button can always be seen whole.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/join/join_or_start_screen.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'join_or_start_test_world.dart';

/// The longest group name the server takes: 40 characters, mostly wide
/// letters.
/// A keyboard's height, about the phone's own with its suggestion bar.
const double keyboard = 300;

const longestName = 'Wednesday Night Mario Kart Champions WWW';

/// The main button, found even while it is scrolled out of view.
Finder get anyButton => find.descendant(
  of: find.byType(JoinOrStartScreen),
  matching: find.byType(AppButton, skipOffstage: false),
  skipOffstage: false,
);

/// The scroll view the main button is in, once it has given way and
/// scrolls with the content (`PinnedActionBody`); nothing while pinned.
Finder get buttonScroll => find.ancestor(
  of: anyButton,
  matching: find.byType(Scrollable, skipOffstage: false),
);

/// Checks the main button can be reached and tapped. Seen whole, when it
/// is no taller than the space it shows in. Taller than that, as "Create"
/// with the longest name is at about 3.1x on the smallest phone (560 pt
/// against 504), no layout can show it whole: then its top and its bottom
/// each scroll into view, its label is never cut short, and it takes a
/// tap.
Future<void> expectButtonReachable(WidgetTester tester) async {
  final scrolls = buttonScroll.evaluate().isNotEmpty;
  if (scrolls) {
    await Scrollable.ensureVisible(tester.element(anyButton));
    await tester.pumpAndSettle();
  }
  if (!scrolls ||
      tester.getSize(mainButton).height <=
          tester.getSize(buttonScroll.first).height) {
    return expectReachable(tester, mainButton, whole: true);
  }
  await expectReachable(tester, mainButton);
  await Scrollable.ensureVisible(tester.element(mainButton));
  await tester.pumpAndSettle();
  expect(mainButton.hitTestable(at: const Alignment(0, -0.9)), findsOneWidget);
}

/// Checks the button only scrolls with the content because, pinned, it
/// would take more than its share of the room (`pinnedActionMaxShare`):
/// the button and the `space-4` above and below it, against the height
/// from the top of the scroll area to [bottom].
void expectGaveWayForRoom(WidgetTester tester, {required double bottom}) {
  final room = bottom - tester.getRect(buttonScroll.first).top;
  final pinned = tester.getSize(anyButton).height + AppSpacing.space4 * 2;
  expect(
    pinned,
    greaterThan(room * ComponentAmounts.pinnedActionMaxShare),
    reason: 'the button scrolls though it would fit pinned',
  );
}

/// The words that may break inside a word on [phone] at [scale]: only a
/// word wider than all the room it could have. "Create Wednesday Night
/// Mario Kart Champions WWW" at about 3.1x on the smallest phone: its
/// widest word in the button's `headline` is 272.6 pt, and the label's
/// whole room is 232 pt, the screen less the `space-6` margins and the
/// button's `space-5` sides.
Set<String> widerThanTheirBox(Phone phone, double scale) => {
  if (phone == smallestPhone && scale == largestTextScale)
    strings.joinCreateGroup(longestName),
};

/// The working words that may break inside a word: "Creating Wednesday
/// Night Mario Kart Champions WWW" at about 3.1x on the smallest phone,
/// where "Wednesday" (272.6 pt in `headline`) is wider than the whole
/// button's room for its words (232 pt), the loader over them or not.
Set<String> workingWiderThanTheirBox(Phone phone, double scale, String? name) =>
    {
      if (phone == smallestPhone &&
          scale == largestTextScale &&
          name == longestName)
        strings.joinCreating(longestName),
    };

void main() {
  setUpAll(loadRoboto);

  // While the try waits on the server the button shows its working words
  // beside the loader, or under it once a word of them would not fit
  // beside it: "Creating The Usuals" on the smallest phone at about 3.1x,
  // "Creating Wednesday Night Mario Kart Champions WWW" on the everyday
  // phone there. It is the size it was before the tap.
  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      for (final name in [null, 'The Usuals', longestName]) {
        final what = name == null ? 'joining' : 'creating "$name"';
        testWidgets('working, $what: no word is broken and the button keeps '
            'its size, on the ${phone.name} at ${scale}x text', (tester) async {
          final world = await openJoin(tester, phone: phone, textScale: scale);
          if (name == null) {
            await typeInto(tester, codeField, liveCode);
          } else {
            await typeInto(tester, groupNameField, name);
          }
          await tester.ensureVisible(anyButton);
          await tester.pumpAndSettle();
          final resting = tester.getSize(mainButton);

          world.crew.hold = Completer<void>();
          await tester.tap(mainButton);
          await tester.pump();
          await tester.pump(AppDurations.durationLoader);
          expect(buttonOf(tester).loading, isTrue);
          final words = name == null
              ? strings.joinJoining
              : strings.joinCreating(name);
          expect(
            find.descendant(of: mainButton, matching: find.text(words)),
            findsOneWidget,
          );
          expect(tester.getSize(mainButton), resting);
          expectNoBrokenWords(
            tester,
            widerThanBox: workingWiderThanTheirBox(phone, scale, name),
          );
          expect(tester.takeException(), isNull);

          world.crew.hold!.complete();
          await tester.pumpAndSettle();
        });
      }
    }
  }

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('MvpGroup: nothing is clipped $where', (tester) async {
        await openJoin(tester, phone: phone, textScale: scale);
        for (final line in [
          strings.joinTitle,
          strings.joinNote,
          strings.joinCardTitle,
          strings.joinCardNote,
          strings.joinStartTitle,
          strings.joinStartNote,
        ]) {
          await expectReachable(tester, find.text(line), tappable: false);
        }
        await expectReachable(tester, codeField);
        await expectReachable(tester, groupNameField);
        await expectReachable(tester, mainButton, whole: true);
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('MvpGroup: Continue, which can\'t be pressed yet, is as '
          'tall as its label $where', (tester) async {
        await openJoin(tester, phone: phone, textScale: scale);
        expect(buttonOf(tester).onPressed, isNull);
        final label = tester.getSize(
          find
              .descendant(
                of: mainButton,
                matching: find.text(strings.joinContinue),
              )
              .first,
        );
        final pill = find
            .descendant(of: mainButton, matching: find.byType(DecoratedBox))
            .first;
        expect(
          tester.getSize(pill).height,
          math.max(AppSizes.buttonLg, label.height + AppSpacing.space2 * 2),
        );
      });

      testWidgets('MvpGroupBadCode, and the longest code error: nothing is '
          'clipped $where', (tester) async {
        final world = await openJoin(tester, phone: phone, textScale: scale);
        await typeInto(tester, codeField, '7Q2X');
        await tester.tap(mainButton);
        await tester.pumpAndSettle();
        await expectReachable(
          tester,
          under(codeField, strings.joinCodeNotFound),
          tappable: false,
        );

        world.crew.joinFailure = const CrewFailure(CrewProblem.alreadyInGroup);
        await tester.tap(mainButton);
        await tester.pumpAndSettle();
        await expectReachable(
          tester,
          under(codeField, strings.joinAlreadyInGroup),
          tappable: false,
        );
        await expectReachable(tester, mainButton, whole: true);
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('MvpGroupNew with the longest name: the button wraps and '
          'nothing is clipped $where', (tester) async {
        await openJoin(tester, phone: phone, textScale: scale);
        await typeInto(tester, groupNameField, longestName);
        expect(textIn(tester, groupNameField), longestName);
        await expectReachable(tester, groupNameField);
        await expectButtonReachable(tester);
        expect(buttonOf(tester).label, strings.joinCreateGroup(longestName));
        if (buttonScroll.evaluate().isNotEmpty) {
          // Given way: only at the largest text, and only for want of room.
          expect(scale, largestTextScale);
          expectGaveWayForRoom(tester, bottom: phone.size.height);
        }
        expectNoBrokenWords(
          tester,
          widerThanBox: widerThanTheirBox(phone, scale),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('the out-of-reach toast with the longest name: nothing is '
          'clipped $where', (tester) async {
        final world = await openJoin(tester, phone: phone, textScale: scale);
        world.crew.startFailure = const CrewFailure(CrewProblem.unreachable);
        await typeInto(tester, groupNameField, longestName);
        await tester.tap(mainButton);
        await tester.pumpAndSettle();

        await expectReachable(
          tester,
          find.text(strings.joinStartFailed(longestName)),
          tappable: false,
        );
        await expectReachable(tester, find.text(strings.toastRetry));
        expectNoBrokenWords(
          tester,
          widerThanBox: widerThanTheirBox(phone, scale),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('with the keyboard up, the button sits above it and the '
          'field shows $where', (tester) async {
        await openJoin(tester, phone: phone, textScale: scale);
        await tester.ensureVisible(groupNameField);
        await tester.pumpAndSettle();
        await tester.tap(groupNameField);
        // As on a phone: the keyboard covers the home indicator's inset.
        tester.view
          ..viewInsets = const FakeViewPadding(bottom: keyboard)
          ..padding = FakeViewPadding(top: phone.safeArea.top);
        await tester.pumpAndSettle();
        await typeInto(tester, groupNameField, 'The Usuals');
        await tester.pumpAndSettle();

        final keyboardTop = phone.size.height - keyboard;
        await expectReachable(tester, groupNameField);
        if (buttonScroll.evaluate().isEmpty) {
          expect(
            tester.getRect(mainButton).bottom,
            lessThanOrEqualTo(keyboardTop),
          );
          await expectReachable(tester, mainButton, whole: true);
        } else {
          // At about 3.1x on the smallest phone the room above the keyboard
          // is shorter than the button: it gives way and scrolls with the
          // fields, which keep their room. The name field's Done still
          // sends it.
          expect(scale, largestTextScale);
          expectGaveWayForRoom(tester, bottom: keyboardTop);
          expect(
            tester.getRect(buttonScroll.first).bottom,
            lessThanOrEqualTo(keyboardTop),
          );
          await expectButtonReachable(tester);
        }
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
