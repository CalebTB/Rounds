// Done when: "A reminder lands on a locked iPhone and a locked Android
// phone, and tapping it opens the event." The phone's part, for a
// reminder push on each platform, from closed and from the background: it
// opens that event's page inside Home. That the push reaches a locked
// phone at all is the real-phone steps' (docs/sprints/sprint-6-phone-steps.md).
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_messages.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/features/event/event_screen.dart';

import '../../features/event/event_test_kit.dart';
import '../../support/app_harness.dart';
import '../../support/fake_pushes.dart';
import '../../support/router_path.dart';

void main() {
  for (final platform in PushPlatform.values) {
    group('on ${platform.name}', () {
      testWidgets('Done when: a tapped reminder opens the event, from '
          'closed', (tester) async {
        final world = EventWorld(taylor);
        final id = world.friendsgiving();
        await pumpApp(
          tester,
          auth: world.auth,
          crew: world.crew,
          events: world.events,
          clock: world.clock,
          timeZone: zone,
          pushMessages: FakePushMessages(
            platform: platform,
            opened: PushTarget(kind: PushKind.reminder, eventId: id),
          ),
        );

        expect(routerPath(tester), AppRoutes.eventOn(AppRoutes.home, id));
        expect(find.byType(EventScreen), findsOneWidget);
        expect(onEvent(find.text('Friendsgiving')), findsWidgets);
      });

      testWidgets('Done when: a tapped reminder opens the event, from the '
          'background', (tester) async {
        final world = EventWorld(taylor);
        final id = world.friendsgiving();
        final pushes = FakePushMessages(platform: platform);
        await pumpApp(
          tester,
          auth: world.auth,
          crew: world.crew,
          events: world.events,
          clock: world.clock,
          timeZone: zone,
          pushMessages: pushes,
        );
        expect(find.byType(EventScreen), findsNothing);

        pushes.tap(PushTarget(kind: PushKind.reminder, eventId: id));
        await tester.pumpAndSettle();

        expect(routerPath(tester), AppRoutes.eventOn(AppRoutes.home, id));
        expect(find.byType(EventScreen), findsOneWidget);
        expect(onEvent(find.text('Friendsgiving')), findsWidgets);
      });
    });
  }
}
