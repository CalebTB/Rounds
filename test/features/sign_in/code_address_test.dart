// Check your email's address keeps whole when it fits on a line by itself:
// it moves to the next line rather than break after its "@" or a ".". Only
// an address wider than the whole line breaks, and then only after those.
// The same for the expired note.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/sign_in_failure.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/sign_in/code_screen.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'sign_in_test_world.dart';

/// iPhone 17's size, where the address broke at its dot.
const phone402 = Phone(
  'phone 402x874',
  Size(402, 874),
  FakeViewPadding(top: 62, bottom: 34),
);

/// The address the simulator walk used.
const walkEmail = 'walk1@example.test';

/// An address with a "-", which the line may otherwise break after.
const hyphenEmail = 'mary-jo@example.test';

/// An address wider than the whole line, with no hyphen to break at.
const veryLongEmail =
    'alexandra.whitfieldmontgomery@consultingpartners.example.com';

/// Characters that take no room and carry no meaning: the places an
/// address may or may not break.
final _unseen = RegExp('[​⁠]');

/// The note's paragraph on Check your email, and where [email] sits in it.
({RenderParagraph paragraph, int start, int end}) noteAddress(
  WidgetTester tester,
  String email,
) {
  final text = tester
      .widgetList<RichText>(
        find.descendant(
          of: find.byType(CodeScreen),
          matching: find.byType(RichText),
        ),
      )
      .firstWhere(
        (text) =>
            text.text.toPlainText().replaceAll(_unseen, '').contains(email),
      );
  var offset = 0;
  int? start;
  int? end;
  text.text.visitChildren((span) {
    final words = (span as TextSpan).text ?? '';
    if (start == null && words.replaceAll(_unseen, '') == email) {
      start = offset;
      end = offset + words.length;
    }
    offset += words.length;
    return true;
  });
  final paragraph = tester.renderObject<RenderParagraph>(find.byWidget(text));
  return (paragraph: paragraph, start: start!, end: end!);
}

/// The top of the line each seen character of the address is on, with the
/// character, in order.
List<({String char, double top})> addressLines(
  WidgetTester tester,
  String email,
) {
  final (:paragraph, :start, :end) = noteAddress(tester, email);
  final plain = paragraph.text.toPlainText();
  final lines = <({String char, double top})>[];
  for (var i = start; i < end; i++) {
    final char = plain[i];
    if (_unseen.hasMatch(char)) continue;
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: i, extentOffset: i + 1),
    );
    lines.add((char: char, top: boxes.first.top.roundToDouble()));
  }
  return lines;
}

/// Checks the address is on one line.
void expectOneLine(WidgetTester tester, String email) {
  final tops = addressLines(tester, email).map((line) => line.top).toSet();
  expect(tops, hasLength(1), reason: '$email is on ${tops.length} lines');
}

/// Checks the address goes over more than one line, and each line but the
/// last ends just after an "@" or a ".", never inside a piece.
void expectBreaksOnlyAfterPieces(WidgetTester tester, String email) {
  final lines = addressLines(tester, email);
  var breaks = 0;
  for (var i = 1; i < lines.length; i++) {
    if (lines[i].top == lines[i - 1].top) continue;
    breaks++;
    expect(
      '@.'.contains(lines[i - 1].char),
      isTrue,
      reason: '$email breaks after "${lines[i - 1].char}", inside a piece',
    );
  }
  expect(breaks, greaterThan(0), reason: '$email should be too wide to keep');
}

/// Whether [email], with the "." that ends its sentence, fits on one line
/// of the note, measured in the note's own styles at its own text size.
bool fitsOnALine(WidgetTester tester, String email) {
  final paragraph = noteAddress(tester, email).paragraph;
  TextStyle? addressStyle;
  paragraph.text.visitChildren((span) {
    if ((span as TextSpan).text?.replaceAll(_unseen, '') == email) {
      addressStyle = span.style;
      return false;
    }
    return true;
  });
  final whole = TextPainter(
    text: TextSpan(
      style: paragraph.text.style,
      children: [
        TextSpan(text: email, style: addressStyle),
        const TextSpan(text: '.'),
      ],
    ),
    textDirection: TextDirection.ltr,
    textScaler: paragraph.textScaler,
  )..layout();
  final fits = whole.width <= paragraph.size.width;
  whole.dispose();
  return fits;
}

/// Widens the phone a point at a time from 320 to 430, and at each width
/// checks [email] is on one line whenever it fits on one, and that no word
/// breaks.
Future<void> expectWholeWhereItFits(WidgetTester tester, String email) async {
  var fitted = 0;
  for (var width = 320; width <= 430; width++) {
    tester.view.physicalSize = Size(width.toDouble(), 874);
    await tester.pump();
    if (fitsOnALine(tester, email)) {
      fitted++;
      final tops = addressLines(tester, email).map((l) => l.top).toSet();
      expect(tops, hasLength(1), reason: '$email breaks at ${width}w');
    }
    expectNoBrokenWords(tester);
  }
  if (fitted == 0) {
    // At the largest text the address fits nowhere: it breaks, after its
    // pieces only.
    expectBreaksOnlyAfterPieces(tester, email);
  }
}

void main() {
  setUpAll(loadRoboto);

  testWidgets('on a 402-wide phone at 1x the address moves to the next line '
      'whole, rather than break after its dot', (tester) async {
    await openCode(tester, SignInWorld(), email: walkEmail, phone: phone402);
    expectOneLine(tester, walkEmail);
    expectNoBrokenWords(tester);
  });

  testWidgets('the expired note keeps the address whole too', (tester) async {
    final world = SignInWorld();
    await openCode(tester, world, email: walkEmail, phone: phone402);
    world.emailSignIn.wrongCodeFailure = const SignInFailure(
      SignInProblem.expiredCode,
    );
    await world.wait(tester, SignInTiming.codeLasts);
    await typeCode(tester, '417209');
    await tester.pumpAndSettle();
    expect(find.text(strings.codeExpiredTitle), findsOneWidget);
    expectOneLine(tester, walkEmail);
    expectNoBrokenWords(tester);
  });

  for (final scale in phoneTextScales) {
    testWidgets('at ${scale}x, on every width from 320 to 430, the address '
        'is on one line whenever it fits on one, and no word breaks', (
      tester,
    ) async {
      await openCode(
        tester,
        SignInWorld(),
        email: walkEmail,
        phone: smallestPhone,
        textScale: scale,
      );
      await expectWholeWhereItFits(tester, walkEmail);
    });
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets('an address with a "-" keeps whole too, on every width from '
        '320 to 430 at ${scale}x', (tester) async {
      await openCode(
        tester,
        SignInWorld(),
        email: hyphenEmail,
        phone: smallestPhone,
        textScale: scale,
      );
      await expectWholeWhereItFits(tester, hyphenEmail);
    });
  }

  testWidgets('the expired note, on every width from 320 to 430 at 1x, keeps '
      'the address whole where it fits', (tester) async {
    final world = SignInWorld();
    await openCode(tester, world, email: walkEmail, phone: smallestPhone);
    world.emailSignIn.wrongCodeFailure = const SignInFailure(
      SignInProblem.expiredCode,
    );
    await world.wait(tester, SignInTiming.codeLasts);
    await typeCode(tester, '417209');
    await tester.pumpAndSettle();
    expect(find.text(strings.codeExpiredTitle), findsOneWidget);
    await expectWholeWhereItFits(tester, walkEmail);
  });

  testWidgets('a very long address at 3.1x on a 320-wide phone breaks, but '
      'only after its "@" and dots', (tester) async {
    await openCode(
      tester,
      SignInWorld(),
      email: veryLongEmail,
      phone: smallestPhone,
      textScale: largestTextScale,
    );
    expectBreaksOnlyAfterPieces(tester, veryLongEmail);
    expectNoBrokenWords(tester);
  });
}
