import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

/// Chat piece 4, Part G: the banner over a form filled in from a chat
/// message (V2ExpenseFromChat, V2BringFromChat), on mint-tint in
/// mint-ink.
void main() {
  testWidgets('your own message reads "From your message" over its words', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      const FromMessageBanner(text: 'I paid \$40 for ice and drinks'),
    );
    expect(find.text('From your message'), findsOneWidget);
    expect(find.text('I paid \$40 for ice and drinks'), findsOneWidget);
    expect(paintedIn(colors.mintTint), findsOneWidget);
    expect(inkOf(tester, 'From your message'), colors.mintInk);
    expect(inkOf(tester, 'I paid \$40 for ice and drinks'), colors.mintInk);
    expect(find.byType(AppIcon), findsOneWidget);
  });

  testWidgets('a friend\'s message names them', (tester) async {
    await pumpComponent(
      tester,
      const FromMessageBanner(
        text: 'Can someone grab ice?',
        authorName: 'Dana',
      ),
    );
    expect(find.text('From Dana’s message'), findsOneWidget);
    expect(
      find.bySemanticsLabel('From Dana’s message: Can someone grab ice?'),
      findsOneWidget,
    );
  });
}
