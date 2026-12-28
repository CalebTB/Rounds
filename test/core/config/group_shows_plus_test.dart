// Group settings waits for the Buy screen to be all the way down before it
// shows that Rounds+ is on (plus-1, Motion 68).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/config/group_limits_providers.dart';
import 'package:rounds/core/config/group_shows_plus.dart';
import 'package:rounds/core/config/plus_buy_open.dart';
import 'package:rounds/core/theme/theme.dart';

import '../../support/fake_auth.dart';
import '../../support/fake_group_limits_repository.dart';
import '../../support/memory_group_plus.dart';

const _tick = Duration(milliseconds: 1);

void main() {
  late FakeAuth auth;
  late FakeGroupLimitsRepository server;
  late ProviderContainer container;

  /// The phone, with Group settings of each group on screen or under its
  /// Buy screen. In a widget test, for its clock.
  Future<void> start(WidgetTester tester) async {
    auth = FakeAuth.signedInAs(testPeople.first);
    server = FakeGroupLimitsRepository();
    container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(auth),
        groupLimitsRepositoryProvider.overrideWithValue(server),
        groupPlusMemoryProvider.overrideWithValue(MemoryGroupPlus()),
      ],
    );
    addTearDown(container.dispose);
    for (final id in ['g1', 'g2']) {
      container
        ..listen(liveGroupLimitsProvider(id), (_, _) {})
        ..listen(groupShowsPlusProvider(id), (_, _) {});
    }
    await tester.pump(_tick);
  }

  bool? shows(String id) => container.read(groupShowsPlusProvider(id)).value;
  bool? has(String id) => container.read(groupHasPlusProvider(id)).value;
  PlusBuyOpen buy() => container.read(plusBuyOpenProvider.notifier);

  testWidgets('with no Buy screen it is the group\'s own answer, as it '
      'comes', (tester) async {
    await start(tester);
    expect(shows('g1'), isFalse);
    server.change('g1', fakePlusGroupLimits);
    await tester.pump(_tick);
    expect(shows('g1'), isTrue);
    server.change('g1', fakeFreeGroupLimits);
    await tester.pump(_tick);
    expect(shows('g1'), isFalse);
  });

  testWidgets('a yes while the Buy screen is up waits until it has closed '
      'and durationBase has passed', (tester) async {
    await start(tester);
    buy().opened('g1');
    server.change('g1', fakePlusGroupLimits);
    await tester.pump(_tick);
    expect(has('g1'), isTrue);
    expect(shows('g1'), isFalse);

    buy().closing('g1');
    await tester.pump(AppDurations.durationBase - _tick);
    expect(shows('g1'), isFalse);
    await tester.pump(_tick);
    expect(shows('g1'), isTrue);
    expect(container.read(plusBuyOpenProvider), isNull);
  });

  testWidgets('a yes that lands as the Buy screen goes down waits too', (
    tester,
  ) async {
    await start(tester);
    buy()
      ..opened('g1')
      ..closing('g1');
    server.change('g1', fakePlusGroupLimits);
    await tester.pump(_tick);
    expect(shows('g1'), isFalse);
    await tester.pump(AppDurations.durationBase);
    expect(shows('g1'), isTrue);
  });

  testWidgets('another group\'s Buy screen holds nothing', (tester) async {
    await start(tester);
    buy().opened('g2');
    server.change('g1', fakePlusGroupLimits);
    await tester.pump(_tick);
    expect(shows('g1'), isTrue);
  });

  testWidgets('a group that had Rounds+ as it opened keeps showing it', (
    tester,
  ) async {
    await start(tester);
    server.change('g1', fakePlusGroupLimits);
    await tester.pump(_tick);
    buy().opened('g1');
    await tester.pump(_tick);
    expect(shows('g1'), isTrue);
  });

  testWidgets('opened again on the way down, it is up until it closes '
      'again', (tester) async {
    await start(tester);
    buy()
      ..opened('g1')
      ..closing('g1')
      ..opened('g1');
    server.change('g1', fakePlusGroupLimits);
    await tester.pump(AppDurations.durationBase * 2);
    expect(shows('g1'), isFalse);
    buy().closing('g1');
    await tester.pump(AppDurations.durationBase);
    expect(shows('g1'), isTrue);
  });

  testWidgets('one group\'s Buy screen closing leaves another\'s up', (
    tester,
  ) async {
    await start(tester);
    buy()
      ..opened('g1')
      ..opened('g2')
      ..closing('g1');
    await tester.pump(AppDurations.durationBase);
    expect(container.read(plusBuyOpenProvider)?.groupId, 'g2');
  });

  testWidgets('whoever signs in next starts with no Buy screen up', (
    tester,
  ) async {
    await start(tester);
    buy().opened('g1');
    auth.emit(testPeople[1]);
    await tester.pump(_tick);
    expect(container.read(plusBuyOpenProvider), isNull);
  });
}
