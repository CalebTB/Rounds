// A setup step's body (MvpProfile, MvpGroup): the content scrolls and the
// main button is pinned under it, until the button would take more than
// its share of the room, when it gives way and scrolls with the content.
// Toasts rise above the pinned button, not over it.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/toast/toast_view.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/real_font.dart';
import 'harness.dart';

/// A step with [lines] of text above the button labelled [label].
Widget step({int lines = 3, String label = 'Continue', VoidCallback? onTap}) =>
    PinnedActionBody(
      content: Builder(
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < lines; i++) Text('Line $i'),
            AppButton(
              label: 'Show a toast',
              size: AppButtonSize.medium,
              onPressed: () => ToastHost.of(
                context,
              ).show(AppToastMessage.problem('Couldn’t save', onRetry: () {})),
            ),
          ],
        ),
      ),
      action: AppButton(label: label, onPressed: onTap ?? () {}),
    );

Finder get action => find.byType(AppButton).last;

bool scrollsWithContent(WidgetTester tester) => find
    .ancestor(
      of: find.byType(AppButton, skipOffstage: false).last,
      matching: find.byType(Scrollable, skipOffstage: false),
    )
    .evaluate()
    .isNotEmpty;

Future<void> pumpStep(
  WidgetTester tester,
  Widget body, {
  double width = 390,
  double height = 844,
  double textScale = 1,
}) async {
  await pumpComponent(
    tester,
    body,
    width: width,
    height: height,
    textScale: textScale,
    inList: false,
    safeArea: const FakeViewPadding(bottom: 34),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadRoboto);

  testWidgets('the button is pinned at the bottom, just above the safe '
      'area, with the board\'s space-6 sides', (tester) async {
    await pumpStep(tester, step());
    expect(scrollsWithContent(tester), isFalse);
    final button = tester.getRect(action);
    expect(button.bottom, 844 - 34);
    expect(button.left, AppSpacing.space6);
    expect(button.right, 390 - AppSpacing.space6);
    expect(tester.getRect(find.text('Line 0')).left, AppSpacing.space6);
  });

  testWidgets('long content scrolls above the pinned button, which stays '
      'put', (tester) async {
    await pumpStep(tester, step(lines: 80));
    final before = tester.getRect(action);
    await tester.drag(find.byType(Scrollable), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.getRect(action), before);
    expect(scrollsWithContent(tester), isFalse);
    final scroll = tester.getRect(find.byType(Scrollable));
    expect(scroll.bottom, lessThanOrEqualTo(before.top));
  });

  testWidgets('a toast rises above the pinned button, not over it', (
    tester,
  ) async {
    await pumpStep(tester, step());
    await tester.tap(find.text('Show a toast').first);
    await tester.pumpAndSettle();
    final toast = tester.getRect(find.byType(AppToastView));
    expect(
      toast.bottom,
      moreOrLessEquals(
        tester.getRect(action).top - AppSpacing.space4 - AppSpacing.space2,
      ),
    );
    expect(action.hitTestable(), findsOneWidget);
  });

  testWidgets('a button taller than its share of the room gives way: it '
      'goes after the content and scrolls with it, and comes back once '
      'there is room', (tester) async {
    const long =
        'Create Wednesday Night Mario Kart Champions WWW, and invite them';
    var taps = 0;
    await pumpStep(
      tester,
      step(label: long, onTap: () => taps++),
      width: 320,
      height: 568,
      textScale: 3.1,
    );
    expect(tester.takeException(), isNull);
    expect(scrollsWithContent(tester), isTrue);
    // After the content, and still reachable and tappable.
    final button = find.byType(AppButton, skipOffstage: false).last;
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(action).top,
      greaterThan(
        tester
            .getRect(find.text('Show a toast', skipOffstage: false).first)
            .bottom,
      ),
    );
    await tester.tapAt(tester.getRect(action).topCenter + const Offset(0, 8));
    expect(taps, 1);

    // The same button at the default size fits pinned again.
    await pumpStep(
      tester,
      step(label: long, onTap: () => taps++),
      width: 320,
      height: 568,
    );
    expect(scrollsWithContent(tester), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a bar you are typing in that gives way scrolls into view', (
    tester,
  ) async {
    final tall = ValueNotifier(false);
    final focus = FocusNode();
    addTearDown(tall.dispose);
    addTearDown(focus.dispose);
    await pumpStep(
      tester,
      PinnedActionBody(
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (var i = 0; i < 60; i++) Text('Line $i')],
        ),
        action: ValueListenableBuilder<bool>(
          valueListenable: tall,
          builder: (context, isTall, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(focusNode: focus),
              // Grows past its share, as the bring list's Add field does
              // at the largest text on a small phone.
              if (isTall) const SizedBox(height: 700),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(focus.hasFocus, isTrue);

    tall.value = true;
    await tester.pumpAndSettle();
    expect(
      find.ancestor(
        of: find.byType(TextField),
        matching: find.byType(Scrollable),
      ),
      findsOneWidget,
    );
    // Still focused, and back in view at the end of the content.
    expect(focus.hasFocus, isTrue);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Line 59'), findsOneWidget);
  });

  testWidgets('the content starts space-3 under the top, or at contentTop', (
    tester,
  ) async {
    await pumpStep(tester, step());
    final top = tester.getTopLeft(find.byType(PinnedActionBody)).dy;
    expect(tester.getTopLeft(find.text('Line 0')).dy - top, AppSpacing.space3);

    await pumpStep(
      tester,
      PinnedActionBody(
        contentTop: 0,
        content: const Text('Line 0'),
        action: AppButton(label: 'Continue', onPressed: () {}),
      ),
    );
    expect(tester.getTopLeft(find.text('Line 0')).dy, top);
  });

  testWidgets('at 2x on the smallest phone, a two-line button stays pinned', (
    tester,
  ) async {
    await pumpStep(
      tester,
      step(label: 'Create The Usuals'),
      width: 320,
      height: 568,
      textScale: 2,
    );
    expect(scrollsWithContent(tester), isFalse);
  });
}
