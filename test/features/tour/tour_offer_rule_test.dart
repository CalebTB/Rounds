import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/setup/setup_status.dart';
import 'package:rounds/features/tour/memory/prefs_tour_memory.dart';
import 'package:rounds/features/tour/memory/tour_due.dart';
import 'package:rounds/features/tour/memory/tour_offer_rule.dart';
import 'package:rounds/features/tour/tour_memory.dart';
import 'package:rounds/features/tour/tour_stop.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'tour_when_kit.dart';

/// When the tour's offer is due (tour-1, Builds 1 and 2): the rule as one
/// function, who is owed it, and where that is kept. The rows of the deep
/// dive's "When it shows and when it doesn't" table that the rule decides
/// are here; the rest, about the open, are in `tour_offer_start_test.dart`.
void main() {
  T noRead<T>(Object _) => throw StateError('nothing to read');

  group('the rule', () {
    bool due({
      bool on = true,
      TourOfferState state = TourOfferState.due,
      bool inGroup = true,
      int stops = 1,
    }) => tourOfferDue(
      on: on,
      state: state,
      inGroup: inGroup,
      stopsThatShow: stops,
    );

    test('owed, in a group, with a stop that shows: due', () {
      expect(due(), isTrue);
    });

    test('Not now, Skip, a crash mid tour or played from Settings: done, '
        'never again by itself', () {
      expect(due(state: TourOfferState.done), isFalse);
    });

    test('never owed, as someone already in a group on a new phone or '
        'updating from a version without the tour: not due', () {
      expect(due(state: TourOfferState.none), isFalse);
    });

    test('inside a one-off: nothing in piece 1', () {
      expect(due(inGroup: false), isFalse);
    });

    test('no stop can show: no offer; it waits', () {
      expect(due(stops: 0), isFalse);
    });

    test('off until main.dart turns it on', () {
      expect(due(on: false), isFalse);
    });
  });

  group('the stops that show', () {
    test('a stop whose control is not there is left out, in order', () {
      final stops = [
        sampleStop(id: 'a'),
        sampleStop(id: 'b', shows: false),
        sampleStop(id: 'c'),
      ];
      expect(stopsThatShow(stops, noRead).map((s) => s.id), ['a', 'c']);
    });

    test('a stop for one kind of phone shows only on it', () {
      final stops = [
        sampleStop(id: 'both'),
        sampleStop(id: 'iphone', onlyOn: TargetPlatform.iOS),
      ];
      List<String> on(TargetPlatform platform) => [
        for (final stop in stopsThatShow(stops, noRead, platform: platform))
          stop.id,
      ];
      expect(on(TargetPlatform.iOS), ['both', 'iphone']);
      expect(on(TargetPlatform.android), ['both']);
    });

    test('an empty list shows nothing', () {
      expect(stopsThatShow(const <TourStop>[], noRead), isEmpty);
    });
  });

  group('who is owed it', () {
    const taylor = 'taylor';
    late MemoryTourMemory memory;

    setUp(() => memory = MemoryTourMemory());

    Future<TourOfferState> after(SetupStatus? before) async {
      await owesTourOnFirstGroup(memory, personId: taylor, before: before);
      return memory.state(taylor);
    }

    test('a first group on this phone: owed', () async {
      expect(
        await after(const SetupStatus(personId: taylor, hasProfile: true)),
        TourOfferState.due,
      );
    });

    test('in a one-off and no group, making a crew from it: owed', () async {
      expect(
        await after(
          const SetupStatus(
            personId: taylor,
            hasProfile: true,
          ).inOneOff('friendsgiving'),
        ),
        TourOfferState.due,
      );
    });

    test('nothing known yet, or only another person: owed', () async {
      expect(await after(null), TourOfferState.due);
      memory = MemoryTourMemory();
      expect(
        await after(
          const SetupStatus(
            personId: 'sam',
            hasProfile: true,
          ).withGroup('usuals'),
        ),
        TourOfferState.due,
      );
    });

    test('joining a second group later: nothing, you have had it', () async {
      expect(
        await after(
          const SetupStatus(
            personId: taylor,
            hasProfile: true,
          ).withGroup('usuals'),
        ),
        TourOfferState.none,
      );
    });

    test('already offered: a first group again owes nothing more', () async {
      await memory.markDone(taylor);
      expect(
        await after(const SetupStatus(personId: taylor, hasProfile: true)),
        TourOfferState.done,
      );
    });
  });

  group('kept in the phone\'s preferences', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('one key a person, due then done, forgotten on sign-out', () async {
      const memory = PrefsTourMemory();
      expect(await memory.state('taylor'), TourOfferState.none);

      await memory.markDue('taylor');
      expect(await memory.state('taylor'), TourOfferState.due);
      expect(
        (await SharedPreferences.getInstance()).getString('tour_offer.taylor'),
        'due',
      );
      expect(await memory.state('sam'), TourOfferState.none);

      await memory.markDone('taylor');
      await memory.markDue('taylor');
      expect(
        await memory.state('taylor'),
        TourOfferState.done,
        reason: 'markDue never overwrites what is stored',
      );

      await memory.forget('taylor');
      expect(await memory.state('taylor'), TourOfferState.none);
    });
  });
}
