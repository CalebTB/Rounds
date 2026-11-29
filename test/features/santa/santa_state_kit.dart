// What the Secret Santa state tests share: the swap's Secret Santa in
// memory, Sam hosting, and a container signed in as one of the group with
// the screen's reads listened to as the screen does.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/santa/state/santa_answer_controller.dart';
import 'package:rounds/features/santa/state/santa_controller.dart';
import 'package:rounds/features/santa/state/santa_providers.dart';

import '../../support/fake_auth.dart';
import '../../support/fake_santa_repository.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];
final riley = testPeople[3];

const swapId = 'swap';

/// The swap's Secret Santa: Sam, Jordan, Alex and Riley in the group,
/// Sam hosting, nothing answered yet.
FakeSantaRepository theSwap(TestPerson signedIn) =>
    FakeSantaRepository(
        caller: () => signedIn.id,
        eventId: swapId,
        groupId: 'usuals',
        hostId: sam.id,
        members: [sam.id, jordan.id, alex.id, riley.id],
      )
      ..names.addAll({
        for (final p in [sam, jordan, alex, riley]) p.id: p.firstName,
      });

/// A container signed in as [person], reading [santa], with the screen's
/// three reads listened to.
ProviderContainer santaContainer(TestPerson person, FakeSantaRepository santa) {
  final container = ProviderContainer(
    overrides: [
      authServiceProvider.overrideWithValue(FakeAuth.signedInAs(person)),
      santaRepositoryProvider.overrideWithValue(santa),
    ],
  );
  addTearDown(container.dispose);
  container
    ..listen(santaDetailProvider(swapId), (_, _) {})
    ..listen(shownSantaProvider(swapId), (_, _) {})
    ..listen(santaAnswerProvider(swapId), (_, _) {})
    ..listen(santaControllerProvider(swapId), (_, _) {});
  return container;
}
