// Copy invite link in an event's More menus (MvpEventMenu; Sprint 13): the
// host's and a member's both copy the group's live invite link, as an
// event has none of its own (decision 7), and say so in a toast. When the
// invite can't be had, a problem toast says so and its Retry copies it.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/links/invite_links.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/crew/crew_failure.dart';

import '../../support/app_harness.dart';
import '../crew/crew_test_kit.dart' show PhoneClipboard;
import 'event_test_kit.dart';

Future<void> copyInviteLink(WidgetTester tester) async {
  await tester.tap(moreButton);
  await tester.pumpAndSettle();
  await tester.tap(find.text(strings.eventMenuCopyInviteLink));
  await toastIn(tester);
}

/// Lets a toast in, short of a confirm toast leaving on its own.
Future<void> toastIn(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(AppDurations.durationBase);
  await tester.pump(AppDurations.durationBase);
}

void main() {
  final link = InviteLinks.build('K7Q2XM').toString();

  for (final (who, person) in [('the host', jordan), ('a member', alex)]) {
    testWidgets('$who\'s Copy invite link copies the group\'s link and says '
        'so', (tester) async {
      final clipboard = PhoneClipboard(tester);
      final world = EventWorld(person);
      final id = world.friendsgiving();
      await world.pump(tester);
      await openEvent(tester, id);

      await copyInviteLink(tester);
      expect(clipboard.copied, [link]);
      expect(InviteLinks.codeIn(Uri.parse(clipboard.copied.single)), 'K7Q2XM');
      expect(find.text(strings.eventMenuCopyInviteLink), findsNothing);
      expect(find.text(strings.eventMenuCopyInviteLinkCopied), findsOneWidget);
      await tester.pumpAndSettle();
    });
  }

  testWidgets('when the invite can\'t be had, a problem toast says so, and '
      'its Retry copies the link', (tester) async {
    final clipboard = PhoneClipboard(tester);
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);
    world.crew.inviteFailure = const CrewFailure(CrewProblem.unreachable);

    await copyInviteLink(tester);
    expect(clipboard.copied, isEmpty);
    expect(
      find.text(strings.eventMenuCopyInviteLinkFailed).hitTestable(),
      findsOneWidget,
    );

    world.crew.inviteFailure = null;
    await tester.tap(find.text(strings.toastRetry));
    await toastIn(tester);
    expect(clipboard.copied, [link]);
    expect(find.text(strings.eventMenuCopyInviteLinkCopied), findsOneWidget);
    await tester.pumpAndSettle();
  });
}
