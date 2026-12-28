// Themes piece 1, Part C: what each group wears, from the owner's pick, the
// group's Rounds+ and the phone's copy, and the picks as taps, saves and
// reads meet.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/config/group_limits_providers.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/group_theme/group_theme_memory.dart';
import 'package:rounds/features/group_theme/group_theme_picks.dart';
import 'package:rounds/features/group_theme/group_theme_providers.dart';

import '../../support/fake_auth.dart';
import '../../support/fake_group_limits_repository.dart';
import '../../support/fake_group_theme_repository.dart';
import '../../support/memory_group_plus.dart';

final _sam = testPeople[0];
final _jordan = testPeople[1];

/// One phone: Sam's, with Rounds+ in `usuals` and not in `climbers`.
class _Phone {
  _Phone({
    Map<String, GroupTheme>? picks,
    KeptGroupThemes atStart = noKeptGroupThemes,
    Exception? readError,
    Completer<void>? firstRead,
    bool joins = false,
  }) : themes = FakeGroupThemeRepository(picks),
       memory = MemoryGroupThemes(atStart) {
    themes
      ..readError = readError
      ..holdRead = firstRead
      ..joins = joins;
    limits.byGroup['usuals'] = fakePlusGroupLimits;
    container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(auth),
        currentGroupIdProvider.overrideWithValue('usuals'),
        groupLimitsRepositoryProvider.overrideWithValue(limits),
        groupPlusMemoryProvider.overrideWithValue(MemoryGroupPlus()),
        groupThemeRepositoryProvider.overrideWithValue(themes),
        groupThemeMemoryProvider.overrideWithValue(memory),
        groupThemesAtStartProvider.overrideWithValue(atStart),
      ],
    );
    addTearDown(container.dispose);
    container.listen(wornGroupThemesProvider, (_, _) {});
  }

  final auth = FakeAuth.signedInAs(_sam);
  final FakeGroupThemeRepository themes;
  final MemoryGroupThemes memory;
  final limits = FakeGroupLimitsRepository();
  late final ProviderContainer container;

  GroupTheme worn(String groupId) =>
      container.read(wornGroupThemesProvider).themeOf(groupId);

  GroupThemePicks get picks =>
      container.read(groupThemePicksOfProvider(_sam.id).notifier);

  /// Starts what the app does while it is in front.
  void inFront() => container.listen(liveWornGroupThemesProvider, (_, _) {});
}

void main() {
  group('what a group wears', () {
    test('its owner\'s pick with Rounds+, and the app\'s own look without '
        'it or before a pick', () async {
      final phone = _Phone(
        picks: {'usuals': GroupTheme.ocean, 'climbers': GroupTheme.mono},
      );
      expect(phone.worn('usuals'), GroupTheme.original);
      await pumpEventQueue();
      expect(phone.worn('usuals'), GroupTheme.ocean);
      expect(phone.worn('climbers'), GroupTheme.original);
      expect(phone.worn('book club'), GroupTheme.original);
    });

    test('no group\'s Rounds+ is asked for until its owner has picked', () {
      return Future(() async {
        final phone = _Phone(picks: {'climbers': GroupTheme.original});
        await pumpEventQueue();
        expect(phone.limits.reads, isEmpty);
      });
    });

    test('the phone\'s copy until the server has said, for the person it '
        'was kept for', () async {
      final kept = {'usuals': GroupTheme.forest};
      final phone = _Phone(
        picks: {'usuals': GroupTheme.sunset},
        atStart: (personId: _sam.id, themes: kept),
      );
      expect(phone.worn('usuals'), GroupTheme.forest);
      await pumpEventQueue();
      expect(phone.worn('usuals'), GroupTheme.sunset);

      final another = _Phone(atStart: (personId: _jordan.id, themes: kept));
      expect(another.worn('usuals'), GroupTheme.original);
    });

    test('it stays on the copy when nothing can be read, and is read when '
        'the phone is back', () async {
      final phone = _Phone(
        picks: {'usuals': GroupTheme.sunset},
        atStart: (personId: _sam.id, themes: {'usuals': GroupTheme.forest}),
        readError: Exception('no connection'),
      )..inFront();
      await pumpEventQueue();
      expect(phone.worn('usuals'), GroupTheme.forest);
      expect(phone.memory.kept.themes, {'usuals': GroupTheme.forest});
      phone.themes
        ..readError = null
        ..pickElsewhere('usuals', GroupTheme.mono);
      await pumpEventQueue();
      expect(phone.worn('usuals'), GroupTheme.mono);
    });

    test('the copy stands in for a pick while the group\'s Rounds+ isn\'t '
        'known, and isn\'t written over', () async {
      final phone = _Phone(
        picks: {'usuals': GroupTheme.sunset},
        atStart: (personId: _sam.id, themes: {'usuals': GroupTheme.forest}),
      );
      phone.limits.error = Exception('no connection');
      phone.inFront();
      await pumpEventQueue();
      expect(phone.worn('usuals'), GroupTheme.forest);
      expect(phone.memory.kept.themes, {'usuals': GroupTheme.forest});
    });

    test('what is worn is kept on the phone, and forgotten when the person '
        'signs out', () async {
      final phone = _Phone(
        picks: {'usuals': GroupTheme.ocean, 'climbers': GroupTheme.mono},
      )..inFront();
      await pumpEventQueue();
      expect(phone.memory.kept.personId, _sam.id);
      expect(phone.memory.kept.themes, {'usuals': GroupTheme.ocean});
      phone.auth.emit(null);
      await pumpEventQueue();
      expect(phone.worn('usuals'), GroupTheme.original);
      expect(phone.memory.kept, noKeptGroupThemes);
      expect(phone.themes.listening, 0);
    });

    test('a phone that can\'t keep anything still wears the theme', () async {
      final phone = _Phone(picks: {'usuals': GroupTheme.ocean});
      phone.memory.failure = Exception('full');
      phone.inFront();
      await pumpEventQueue();
      expect(phone.worn('usuals'), GroupTheme.ocean);
      phone.auth.emit(null);
      await pumpEventQueue();
      expect(phone.worn('usuals'), GroupTheme.original);
    });

    test('Rounds+ ending is heard for the group on screen when it has a '
        'pick, and not when it has none', () async {
      final phone = _Phone(picks: {'usuals': GroupTheme.ocean})..inFront();
      await pumpEventQueue();
      expect(phone.limits.listening, 1);
      phone.limits.change('usuals', fakeFreeGroupLimits);
      await pumpEventQueue();
      expect(phone.worn('usuals'), GroupTheme.original);
      expect(phone.memory.kept.themes, isEmpty);

      final plain = _Phone()..inFront();
      await pumpEventQueue();
      expect(plain.limits.listening, 0);
    });
  });

  group('picking', () {
    test('shows at once and is saved', () async {
      final phone = _Phone(picks: {'usuals': GroupTheme.ocean});
      await pumpEventQueue();
      final saved = phone.picks.pick('usuals', GroupTheme.mono);
      expect(phone.worn('usuals'), GroupTheme.mono);
      expect(await saved, isTrue);
      expect(phone.themes.sets, [('usuals', GroupTheme.mono)]);
      expect(phone.worn('usuals'), GroupTheme.mono);
    });

    test('the theme on now again sends nothing, Original in a group nobody '
        'has picked for among them', () async {
      final phone = _Phone(picks: {'usuals': GroupTheme.ocean});
      await pumpEventQueue();
      expect(await phone.picks.pick('usuals', GroupTheme.ocean), isTrue);
      expect(await phone.picks.pick('climbers', GroupTheme.original), isTrue);
      expect(phone.themes.sets, isEmpty);
    });

    test('tapped again while a save is on its way, only the last tap is '
        'saved after it', () async {
      final phone = _Phone(picks: {'usuals': GroupTheme.original});
      await pumpEventQueue();
      final hold = phone.themes.holdSet = Completer<void>();
      final first = phone.picks.pick('usuals', GroupTheme.ocean);
      await phone.picks.pick('usuals', GroupTheme.forest);
      await phone.picks.pick('usuals', GroupTheme.sunset);
      expect(phone.themes.sets, [('usuals', GroupTheme.ocean)]);
      hold.complete();
      expect(await first, isTrue);
      expect(phone.themes.sets, [
        ('usuals', GroupTheme.ocean),
        ('usuals', GroupTheme.sunset),
      ]);
      await pumpEventQueue();
      expect(phone.worn('usuals'), GroupTheme.sunset);
    });

    test('tapped back while the first save is on its way, the old theme is '
        'saved over it', () async {
      final phone = _Phone(picks: {'usuals': GroupTheme.mono});
      await pumpEventQueue();
      final hold = phone.themes.holdSet = Completer<void>();
      final first = phone.picks.pick('usuals', GroupTheme.ocean);
      await phone.picks.pick('usuals', GroupTheme.mono);
      hold.complete();
      expect(await first, isTrue);
      expect(phone.themes.picks['usuals'], GroupTheme.mono);
      expect(phone.worn('usuals'), GroupTheme.mono);
    });

    test('a failed save goes back to the last one that went through, and '
        'the server is asked', () async {
      final phone = _Phone(picks: {'usuals': GroupTheme.ocean});
      await pumpEventQueue();
      final reads = phone.themes.reads;
      phone.themes.setError = Exception('no connection');
      expect(await phone.picks.pick('usuals', GroupTheme.mono), isFalse);
      expect(phone.worn('usuals'), GroupTheme.ocean);
      await pumpEventQueue();
      expect(phone.themes.reads, reads + 1);
    });

    test('a read that started before a save never brings the old theme '
        'back', () async {
      final phone = _Phone(picks: {'usuals': GroupTheme.ocean});
      await pumpEventQueue();
      final seen = <GroupTheme>[];
      phone.container.listen(
        wornGroupThemesProvider,
        (_, worn) => seen.add(worn.themeOf('usuals')),
      );
      final slow = phone.themes.holdRead = Completer<void>();
      final reading = phone.picks.readAgain();
      await pumpEventQueue();
      await phone.picks.pick('usuals', GroupTheme.mono);
      phone.themes.holdRead = null;
      slow.complete();
      await reading;
      await pumpEventQueue();
      expect(seen, everyElement(GroupTheme.mono));
      expect(phone.worn('usuals'), GroupTheme.mono);
    });

    test('a change heard during a save is read after it', () async {
      final phone = _Phone(picks: {'usuals': GroupTheme.ocean})..inFront();
      await pumpEventQueue();
      final hold = phone.themes.holdSet = Completer<void>();
      final saving = phone.picks.pick('usuals', GroupTheme.mono);
      phone.themes.pickElsewhere('climbers', GroupTheme.sunset);
      await pumpEventQueue();
      expect(phone.worn('usuals'), GroupTheme.mono);
      hold.complete();
      expect(await saving, isTrue);
      await pumpEventQueue();
      final picks = phone.container
          .read(groupThemePicksOfProvider(_sam.id))
          .requireValue;
      expect(picks, {'usuals': GroupTheme.mono, 'climbers': GroupTheme.sunset});
    });
  });

  test('a change heard while the first read runs is read after it', () async {
    final slow = Completer<void>();
    final phone = _Phone(
      picks: {'usuals': GroupTheme.ocean},
      firstRead: slow,
      joins: true,
    )..inFront();
    await pumpEventQueue();
    expect(phone.themes.reads, 1);
    phone.themes
      ..holdRead = null
      ..picks['usuals'] = GroupTheme.mono;
    slow.complete();
    await pumpEventQueue();
    expect(phone.worn('usuals'), GroupTheme.mono);
  });
}
