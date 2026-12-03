// What the Calendar feed tests share: opening the screen, finding its
// parts, and reading the phone's clipboard.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/calendar_feed/calendar_feed_foot.dart';
import 'package:rounds/features/calendar_feed/calendar_feed_screen.dart';

import '../../support/app_harness.dart';

/// Opens Calendar feed over Settings on the Home tab.
Future<void> openFeed(WidgetTester tester, {bool settle = true}) async {
  GoRouter.of(
    tester.element(find.byType(AppTabBar)),
  ).go(AppRoutes.calendarFeedOn(AppRoutes.home));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// [finder] on Calendar feed only.
Finder onFeed(Finder finder) =>
    find.descendant(of: find.byType(CalendarFeedScreen), matching: finder);

/// The button labelled [label] in the open sheet, or on the screen. A
/// button lays out its idle and working faces together, so its words are
/// found twice: this is the one button.
Finder appButton(String label) => find.widgetWithText(AppButton, label).first;

/// The birthdays switch.
AppSwitch birthdaysSwitch(WidgetTester tester) =>
    tester.widget<AppSwitch>(onFeed(find.byType(AppSwitch)));

/// Taps the birthdays switch, once it is scrolled into view.
Future<void> tapSwitch(WidgetTester tester) async {
  final toggle = onFeed(find.byType(AppSwitch));
  await tester.ensureVisible(toggle);
  await tester.pumpAndSettle();
  await tester.tap(toggle);
}

/// Taps Make a new link, at the end of the foot's caption.
Future<void> tapNewLink(WidgetTester tester) async {
  await tester.ensureVisible(onFeed(find.byType(CalendarFeedFoot)));
  await tester.pumpAndSettle();
  await tester.tapOnText(
    find.textRange.ofSubstring(strings.calendarFeedNewLink),
  );
  await tester.pumpAndSettle();
}

/// Lets [message]'s toast in and checks it is there.
Future<void> seeToast(WidgetTester tester, String message) async {
  await tester.pump();
  await tester.pump(AppDurations.durationBase);
  await tester.pump(AppDurations.durationBase);
  expect(find.text(message), findsOneWidget);
}

/// What reached the phone's clipboard.
class PhoneClipboard {
  PhoneClipboard(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
  }

  final copied = <String>[];
}
