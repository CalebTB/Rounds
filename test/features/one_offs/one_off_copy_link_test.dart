// Copy invite link on a one-off's More menu (Sprint 17): the host copies
// the event's own guest link, the one Guests copies, never the invite of
// the group picked last. A guest's menu has no Copy invite link, as only
// the host can read the event's link. A link that can't be had says so,
// and Retry copies it.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/links/event_links.dart';
import 'package:rounds/core/links/invite_links.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/one_offs/one_offs_failure.dart';

import '../../support/app_harness.dart';
import '../event/event_test_kit.dart' show moreButton;
import 'one_off_world.dart';

/// Lets a toast come in, without waiting it out.
Future<void> toastIn(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(AppDurations.durationFast);
  }
}

/// What the app puts on the clipboard.
List<String> watchClipboard(WidgetTester tester) {
  final copied = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    },
  );
  return copied;
}

void main() {
  Future<OneOffWorld> inside(
    WidgetTester tester,
    String Function(OneOffWorld world) oneOff, {
    void Function(OneOffWorld world)? before,
  }) async {
    final world = OneOffWorld();
    world.lastGroup.oneOffs[sam.id] = oneOff(world);
    before?.call(world);
    await world.pump(tester);
    await tester.tap(moreButton);
    await tester.pumpAndSettle();
    return world;
  }

  testWidgets('the host copies the one-off\'s guest link, not a group '
      'invite', (tester) async {
    final copied = watchClipboard(tester);
    await inside(tester, (world) => world.birthday);

    await tester.tap(find.text(strings.eventMenuCopyInviteLink));
    await toastIn(tester);
    expect(copied, [EventLinks.build('ABCD2345').toString()]);
    expect(InviteLinks.codeIn(Uri.parse(copied.single)), isNull);
    expect(find.text(strings.eventMenuCopyInviteLinkCopied), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('a guest\'s menu has no Copy invite link', (tester) async {
    await inside(tester, (world) => world.housewarming);
    expect(find.text(strings.eventMenuAddToCalendar), findsOneWidget);
    expect(find.text(strings.eventMenuCopyInviteLink), findsNothing);
  });

  testWidgets('a link that can\'t be had says so, and Retry copies it', (
    tester,
  ) async {
    final copied = watchClipboard(tester);
    final world = await inside(tester, (world) => world.birthday);
    world.oneOffs.failure = const OneOffsFailure(OneOffsProblem.unreachable);

    await tester.tap(find.text(strings.eventMenuCopyInviteLink));
    await toastIn(tester);
    expect(copied, isEmpty);
    expect(find.text(strings.eventMenuCopyInviteLinkFailed), findsOneWidget);

    world.oneOffs.failure = null;
    await tester.tap(find.text(strings.toastRetry));
    await toastIn(tester);
    expect(copied, [EventLinks.build('ABCD2345').toString()]);
    await tester.pumpAndSettle();
  });
}
