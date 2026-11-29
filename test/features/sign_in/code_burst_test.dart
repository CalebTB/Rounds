// Check your email after a wrong code, typed fast: keys a few milliseconds
// apart, as the simulator, an autofill or a fast typist sends them. The
// phone's keyboard keeps its own copy of the text and builds each key on
// it, so a burst can build on a copy the app has already changed
// (`PhoneKeyboard`). Every key is kept, in order; the boxes show only what
// was typed; and each six digits are checked once, never while a check is
// out.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/sign_in_landing.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/home/home_screen.dart';

import '../../core/widgets/code_entry_support.dart' show shownCode;
import '../../support/app_harness.dart' show strings;
import '../../support/phone_keyboard.dart';
import 'sign_in_test_world.dart';

/// The code the fake takes. Every other is wrong.
const rightCode = '482913';

/// The wrong codes typed first.
const firstWrong = '123456';
const secondWrong = '818955';

/// The status the boxes are drawn in.
CodeEntryStatus statusOf(WidgetTester tester) =>
    tester.widget<AppCodeEntry>(find.byType(AppCodeEntry)).status;

/// The code field's value: its digits, caret and selection.
TextEditingValue fieldValue(WidgetTester tester) =>
    tester.widget<TextField>(codeField).controller!.value;

/// The codes checked, in order.
List<String> checkedCodes(SignInWorld world) => [
  for (final (_, code) in world.emailSignIn.checked) code,
];

/// On Check your email with [firstWrong] typed one key at a time and found
/// wrong: the boxes ringed in `danger`, the error line showing.
Future<SignInWorld> afterAWrongCode(WidgetTester tester) async {
  final world = SignInWorld();
  await openCode(tester, world);
  await typeCode(tester, firstWrong);
  await tester.pumpAndSettle();
  expect(statusOf(tester), CodeEntryStatus.wrong);
  expect(find.text(strings.codeWrong), findsOneWidget);
  expect(shownCode(tester), firstWrong);
  expect(checkedCodes(world), [firstWrong]);
  return world;
}

/// A keyboard that has heard everything the app has sent: the phone a
/// moment after the boxes turned red.
PhoneKeyboard keyboardNow(WidgetTester tester) =>
    PhoneKeyboard(tester, holding: fieldValue(tester));

/// Checks [code] is what the field holds, at once, and what the boxes show
/// once they are drawn.
Future<void> expectTyped(WidgetTester tester, String code) async {
  expect(fieldValue(tester).text, code);
  await tester.pump();
  expect(fieldValue(tester).text, code);
  expect(shownCode(tester), code.padRight(6));
}

/// Checks the right code signed in: the boxes mint, then on to Home.
Future<void> expectSignedIn(WidgetTester tester) async {
  await tester.pump();
  expect(statusOf(tester), CodeEntryStatus.accepted);
  await expectTyped(tester, rightCode);
  await tester.pump(SignInLanding.shownFor);
  await tester.pumpAndSettle();
  expect(find.byType(HomeScreen), findsOneWidget);
}

void main() {
  testWidgets('all six keys in one frame after a wrong code: each kept, in '
      'order, and checked once', (tester) async {
    final world = await afterAWrongCode(tester);
    keyboardNow(tester).type(rightCode);

    await expectTyped(tester, rightCode);
    expect(checkedCodes(world), [firstWrong, rightCode]);
    await expectSignedIn(tester);
    expect(checkedCodes(world), [firstWrong, rightCode]);
  });

  testWidgets('keys a frame apart after a wrong code, the keyboard not yet '
      'hearing the app: each kept, checked once', (tester) async {
    final world = await afterAWrongCode(tester);
    final keyboard = keyboardNow(tester);
    for (final key in rightCode.split('')) {
      keyboard.type(key);
      await tester.pump(Duration.zero);
    }

    await expectTyped(tester, rightCode);
    expect(checkedCodes(world), [firstWrong, rightCode]);
    await expectSignedIn(tester);
  });

  testWidgets('keys a frame apart, the keyboard hearing the app before each, '
      'as when typed slowly', (tester) async {
    final world = await afterAWrongCode(tester);
    final keyboard = keyboardNow(tester);
    for (final key in rightCode.split('')) {
      keyboard
        ..hearAll()
        ..type(key);
      await tester.pump(Duration.zero);
    }

    expect(checkedCodes(world), [firstWrong, rightCode]);
    await expectSignedIn(tester);
  });

  for (final code in [rightCode, '448291', '811111']) {
    testWidgets('a burst of $code after a wrong code, the keyboard hearing '
        "each of the app's answers a key late: each key kept", (tester) async {
      final world = await afterAWrongCode(tester);
      world.emailSignIn.rightCode = code;
      final keyboard = keyboardNow(tester);
      for (final key in code.split('')) {
        keyboard
          ..hearAllButNewest()
          ..type(key);
      }

      expect(fieldValue(tester).text, code);
      expect(checkedCodes(world), [firstWrong, code]);
      await tester.pump();
      expect(shownCode(tester), code);
      expect(statusOf(tester), CodeEntryStatus.accepted);
    });
  }

  testWidgets('a tap on the boxes after a wrong code keeps it selected whole: '
      'the burst after it, the keyboard a key behind, keeps every key', (
    tester,
  ) async {
    final world = await afterAWrongCode(tester);
    await tester.tap(codeField);
    await tester.pump();
    expect(statusOf(tester), CodeEntryStatus.wrong);
    expect(shownCode(tester), firstWrong);
    final selection = fieldValue(tester).selection;
    expect((selection.start, selection.end), (0, firstWrong.length));

    final keyboard = keyboardNow(tester);
    for (final key in secondWrong.split('')) {
      keyboard
        ..hearAllButNewest()
        ..type(key);
    }
    await expectTyped(tester, secondWrong);
    expect(checkedCodes(world), [firstWrong, secondWrong]);
  });

  testWidgets('keys typed in the same moment the boxes turned red, before '
      'the keyboard heard anything of it, are kept too', (tester) async {
    final world = await afterAWrongCode(tester);
    // The keyboard still holds the wrong code as it was typed, caret at
    // its end.
    PhoneKeyboard(
      tester,
      holding: const TextEditingValue(
        text: firstWrong,
        selection: TextSelection.collapsed(offset: firstWrong.length),
      ),
    ).type(rightCode);

    await expectTyped(tester, rightCode);
    expect(checkedCodes(world), [firstWrong, rightCode]);
    await expectSignedIn(tester);
  });

  testWidgets('a second wrong code in a burst, six deletes in a burst, then '
      'the right code in a burst: the boxes show only what was typed, and '
      'three checks went out in all', (tester) async {
    final world = await afterAWrongCode(tester);

    keyboardNow(tester).type(secondWrong);
    await expectTyped(tester, secondWrong);
    expect(checkedCodes(world), [firstWrong, secondWrong]);
    await tester.pumpAndSettle();
    expect(statusOf(tester), CodeEntryStatus.wrong);
    expect(shownCode(tester), secondWrong);

    keyboardNow(tester).delete(6);
    await tester.pump();
    await expectTyped(tester, '');
    expect(statusOf(tester), CodeEntryStatus.entering);
    expect(find.text(strings.codeWrong), findsNothing);
    expect(checkedCodes(world), [firstWrong, secondWrong]);

    keyboardNow(tester).type(rightCode);
    await expectTyped(tester, rightCode);
    await expectSignedIn(tester);
    expect(checkedCodes(world), [firstWrong, secondWrong, rightCode]);
  });

  testWidgets('one delete after a wrong code clears all six, as designed', (
    tester,
  ) async {
    final world = await afterAWrongCode(tester);
    keyboardNow(tester).delete();
    await tester.pump();

    await expectTyped(tester, '');
    expect(statusOf(tester), CodeEntryStatus.entering);
    expect(find.text(strings.codeWrong), findsNothing);
    expect(checkedCodes(world), [firstWrong]);
  });

  testWidgets('the first key after a wrong code starts again from the first '
      'box, keeping that key, whatever the digit', (tester) async {
    final world = await afterAWrongCode(tester);
    // "1" is also the wrong code's first digit.
    keyboardNow(tester).type('1');
    await tester.pump();

    await expectTyped(tester, '1');
    expect(statusOf(tester), CodeEntryStatus.entering);
    expect(checkedCodes(world), [firstWrong]);
  });

  testWidgets("the phone's one-time-code autofill after a wrong code fills "
      'all six and is checked once', (tester) async {
    final world = await afterAWrongCode(tester);
    keyboardNow(tester).autofill(rightCode);

    await expectTyped(tester, rightCode);
    expect(checkedCodes(world), [firstWrong, rightCode]);
    await expectSignedIn(tester);
  });

  testWidgets('keys while a check is out change nothing and send no second '
      'check, in the same frame or after', (tester) async {
    final world = SignInWorld();
    await openCode(tester, world);
    world.emailSignIn.hold = Completer<void>();
    final keyboard = keyboardNow(tester);

    // The sixth digit and three more keys, all in one frame.
    keyboard.type('${rightCode}777');
    await expectTyped(tester, rightCode);
    expect(checkedCodes(world), [rightCode]);

    await tester.pump();
    expect(statusOf(tester), CodeEntryStatus.checking);
    keyboard
      ..type('5')
      ..delete(2);
    await tester.pump(Duration.zero);
    await expectTyped(tester, rightCode);
    expect(checkedCodes(world), [rightCode]);

    world.emailSignIn.hold!.complete();
    await expectSignedIn(tester);
    expect(checkedCodes(world), [rightCode]);
  });

  testWidgets('keys typed while a wrong code was being checked are dropped; '
      'the burst after the answer starts from the first box', (tester) async {
    final world = SignInWorld();
    await openCode(tester, world);
    world.emailSignIn.hold = Completer<void>();
    final keyboard = keyboardNow(tester)..type(firstWrong);
    await tester.pump();
    keyboard.type('99');
    await tester.pump();

    world.emailSignIn.hold!.complete();
    world.emailSignIn.hold = null;
    await tester.pumpAndSettle();
    expect(statusOf(tester), CodeEntryStatus.wrong);
    expect(shownCode(tester), firstWrong);

    // The keyboard heard none of it: its copy still has the dropped keys.
    keyboard.type(rightCode);
    await expectTyped(tester, rightCode);
    expect(checkedCodes(world), [firstWrong, rightCode]);
    await expectSignedIn(tester);
  });
}
