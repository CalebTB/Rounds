// What the host setup tests share: the swap's Secret Santa in memory with
// Sam hosting, the group's members, and host setup pumped as the Secret
// Santa screen places it, read live, inside a toast host.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/config/limits_providers.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/crew/crew_providers.dart';
import 'package:rounds/features/santa/host/santa_draw_stage.dart';
import 'package:rounds/features/nudge/nudge_providers.dart';
import 'package:rounds/features/santa/host/santa_host_setup.dart';
import 'package:rounds/features/santa/host/santa_nudges_on.dart';
import 'package:rounds/features/santa/models/santa_answer.dart';
import 'package:rounds/features/santa/models/santa_pair.dart';
import 'package:rounds/features/santa/state/santa_answer_controller.dart';
import 'package:rounds/features/santa/state/santa_providers.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

import '../../../core/widgets/harness.dart';
import '../../../support/fake_auth.dart';
import '../../../support/fake_limits_repository.dart';
import '../../../support/fake_nudge_repository.dart';
import '../../../support/fake_santa_repository.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];
final riley = testPeople[3];
final casey = testPeople[4];

/// The English strings. Not `app_harness.dart`'s, which brings in the
/// whole app and its router.
final AppLocalizations strings = lookupAppLocalizations(const Locale('en'));

const swapId = 'swap';
const groupId = 'usuals';

/// Shown in the setup's place once names are drawn and the ring is done.
const drawnMarker = 'names are drawn';

final List<TestPerson> crewPeople = [sam, jordan, alex, riley, casey];

/// The group, Sam first, in the order they joined.
final CrewGroup usuals = CrewGroup(
  id: groupId,
  name: 'The Usuals',
  ownerId: sam.id,
  members: [
    for (final (i, person) in crewPeople.indexed)
      CrewMember(
        id: person.id,
        firstName: person.firstName,
        birthMonth: 1,
        birthDay: 1,
        role: i == 0 ? CrewRole.owner : CrewRole.member,
        joinedAt: DateTime.utc(2026, 11, 1, i),
        joinOrder: i,
      ),
  ],
);

/// The swap, Sam hosting: Sam, Jordan and Alex in, Riley and Casey not
/// answered, and Jordan and Alex a pair.
FakeSantaRepository theSwap() {
  final santa =
      FakeSantaRepository(
          caller: () => sam.id,
          eventId: swapId,
          groupId: groupId,
          hostId: sam.id,
          members: [for (final person in crewPeople) person.id],
        )
        ..names.addAll({
          for (final person in crewPeople) person.id: person.firstName,
        });
  santa.answers.addAll({
    sam.id: SantaAnswer.joined,
    jordan.id: SantaAnswer.joined,
    alex.id: SantaAnswer.joined,
  });
  santa.pairs.add(SantaPair(jordan.id, alex.id));
  return santa;
}

/// Pumps host setup for Sam on [santa], [width] wide at [textScale], with
/// Sam's nudges going to [nudges], and the event still on unless
/// [eventOn] is false (cancelled or over).
Future<void> pumpHostSetup(
  WidgetTester tester,
  FakeSantaRepository santa, {
  FakeLimitsRepository? limits,
  FakeNudgeRepository? nudges,
  bool eventOn = true,
  double width = 390,
  double textScale = 1,
  bool reduceMotion = false,
}) async {
  await pumpComponent(
    tester,
    ProviderScope(
      overrides: [
        authServiceProvider.overrideWithValue(FakeAuth.signedInAs(sam)),
        santaRepositoryProvider.overrideWithValue(santa),
        limitsRepositoryProvider.overrideWithValue(
          limits ?? FakeLimitsRepository(),
        ),
        crewGroupProvider.overrideWith((ref, id) async => usuals),
        nudgeRepositoryProvider.overrideWithValue(
          nudges ?? FakeNudgeRepository(),
        ),
        santaNudgesOnProvider.overrideWith((ref, id) => eventOn),
      ],
      child: const _Screen(),
    ),
    width: width,
    textScale: textScale,
    reduceMotion: reduceMotion,
    around: (page) => ToastHost(child: page),
  );
  await tester.pumpAndSettle();
}

/// The Secret Santa screen's part in this: setup while names aren't drawn,
/// or while the ring plays.
class _Screen extends ConsumerWidget {
  const _Screen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(shownSantaProvider(swapId)).value;
    final playing = ref.watch(santaDrawPlayingProvider(swapId));
    if (detail == null) return const SizedBox.shrink();
    if (detail.isDrawn && !playing) return const Text(drawnMarker);
    return SantaHostSetup(detail: detail);
  }
}
