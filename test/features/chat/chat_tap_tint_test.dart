// The menu over a tapped message tints its bubble, as MvpChatMenu and
// MvpChatMenuOwn draw it: a friend's goes `fill` with no edge, yours goes
// `lavender` with `text`. Closing the menu puts it back (Sprint 9).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';

import 'chat_test_kit.dart';

BoxDecoration bubbleOf(WidgetTester tester, String text) =>
    tester
            .widget<DecoratedBox>(
              find
                  .ancestor(
                    of: inChat(find.text(text)),
                    matching: find.byType(DecoratedBox),
                  )
                  .first,
            )
            .decoration
        as BoxDecoration;

Color textColorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(inChat(find.text(text))).style!.color!;

void main() {
  testWidgets('a friend\'s tapped bubble goes fill with no edge', (
    tester,
  ) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    world.say(id, jordan, 'Always.', noonInCentral);
    await world.open(tester, id);
    final colors = AppColors.light;

    expect(bubbleOf(tester, 'Always.').color, colors.surface);
    expect(bubbleOf(tester, 'Always.').border, isNotNull);

    await tester.tap(inChat(find.text('Always.')));
    await tester.pumpAndSettle();

    expect(bubbleOf(tester, 'Always.').color, colors.fill);
    expect(bubbleOf(tester, 'Always.').border, isNull);

    await tester.tap(inChat(find.text('Always.')));
    await tester.pumpAndSettle();

    expect(bubbleOf(tester, 'Always.').color, colors.surface);
  });

  testWidgets('your own tapped bubble goes lavender with text', (
    tester,
  ) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    world.say(id, sam, 'I can.', noonInCentral);
    await world.open(tester, id);
    final colors = AppColors.light;

    expect(bubbleOf(tester, 'I can.').color, colors.plum);
    expect(textColorOf(tester, 'I can.'), colors.onPlum);

    await tester.tap(inChat(find.text('I can.')));
    await tester.pumpAndSettle();

    expect(bubbleOf(tester, 'I can.').color, colors.lavender);
    expect(textColorOf(tester, 'I can.'), colors.text);
  });
}
