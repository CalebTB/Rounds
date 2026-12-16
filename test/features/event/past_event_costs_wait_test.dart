// A past event's cost card waits for the group to have read before it
// names someone else's payer, so a payer still in the group is never
// "Someone paid …" for a moment (MvpEventPast; Sprint 10). Your own cost
// needs no names and shows at once.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/signed_in_person.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/features/crew/crew_providers.dart';
import 'package:rounds/features/event/past_event_costs.dart';
import 'package:rounds/features/money/money_providers.dart';

import '../../core/widgets/harness.dart';
import 'event_test_kit.dart';
import 'past_event_costs_test.dart' show bonfire, smores;

Future<EventWorld> pumpCosts(
  WidgetTester tester, {
  required String payerId,
}) async {
  final (world, id) = bonfire();
  smores(world, id, payerId: payerId);
  world.crew.hold = Completer<void>();
  await pumpComponent(
    tester,
    ProviderScope(
      overrides: [
        currentPersonProvider.overrideWithValue(SignedInPerson(id: alex.id)),
        currentGroupIdProvider.overrideWithValue(world.groupId),
        crewRepositoryProvider.overrideWithValue(world.crew),
        moneyRepositoryProvider.overrideWithValue(world.money),
      ],
      child: PastEventCosts(eventId: id),
    ),
  );
  await tester.pump();
  return world;
}

void main() {
  testWidgets('someone else\'s cost waits for the group, then names its '
      'payer', (tester) async {
    final world = await pumpCosts(tester, payerId: sam.id);
    expect(find.textContaining('paid'), findsNothing);

    world.crew.hold!.complete();
    await tester.pumpAndSettle();
    // Alex still owes an $8 share, so it says so (money-1).
    expect(find.text('Sam paid \$56 · you owe \$8'), findsOneWidget);
    expect(find.textContaining('Someone'), findsNothing);
  });

  testWidgets('your own cost shows while the group reads', (tester) async {
    final world = await pumpCosts(tester, payerId: alex.id);
    expect(find.text('You paid \$56 · \$8 each'), findsOneWidget);
    world.crew.hold!.complete();
    await tester.pumpAndSettle();
  });
}
