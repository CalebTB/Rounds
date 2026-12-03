// The bring list's row in the bell's list (Sprint 12): the host took off
// the thing you'd claimed (`slot_removed`). It is read with its event and
// the thing, worded with the host in bold, asks nothing, opens the event's
// Bring list inside Home, and only tells, so the bell gets the dot alone.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/inbox/inbox_item.dart';
import 'package:rounds/features/inbox/inbox_row_reader.dart';
import 'package:rounds/features/inbox/inbox_words.dart';

import '../../support/app_harness.dart';
import 'inbox_test_kit.dart';

/// Jordan, hosting Friendsgiving, took off the cranberry sauce you'd
/// claimed.
InboxItem removedRow({String id = 'removed'}) => InboxItem(
  id: id,
  kind: PushKind.slotRemoved,
  eventId: 'friendsgiving',
  actorId: jordan.id,
  actorName: jordan.firstName,
  title: 'Friendsgiving',
  label: 'Cranberry sauce',
  createdAt: fivePmInCentral.subtract(const Duration(hours: 1)),
);

Map<String, dynamic> serverRow(
  Map<String, dynamic> data, {
  String? eventId = 'friendsgiving',
}) => {
  'id': 'n1',
  'kind': 'slot_removed',
  'event_id': eventId,
  'actor_id': jordan.id,
  'data': data,
  'created_at': '2026-11-28T15:00:00Z',
};

/// How far the bell's icon is turned, in degrees.
double bellTurn(WidgetTester tester) {
  final m = tester
      .widget<Transform>(
        find
            .ancestor(
              of: find.descendant(of: bell, matching: find.byType(AppIcon)),
              matching: find.byType(Transform),
            )
            .first,
      )
      .transform;
  return math.atan2(m.entry(1, 0), m.entry(0, 0)) * 180 / math.pi;
}

void main() {
  group('the kind', () {
    test('carries the server\'s name, is about its event and only tells', () {
      expect(PushKind.fromServer('slot_removed'), PushKind.slotRemoved);
      expect(PushKind.slotRemoved.aboutEvent, isTrue);
      expect(PushKind.slotRemoved.needsYou, isFalse);
      expect(PushKind.slotRemoved.isSanta, isFalse);
    });

    test('a push about it opens the event\'s Bring list inside Home', () {
      final target = PushTarget.fromData({
        PushTarget.kindKey: 'slot_removed',
        PushTarget.eventIdKey: 'friendsgiving',
      })!;
      expect(
        target,
        const PushTarget(kind: PushKind.slotRemoved, eventId: 'friendsgiving'),
      );
      expect(
        target.location,
        AppRoutes.bringOn(AppRoutes.home, 'friendsgiving'),
      );
      expect(target.opensTab, isFalse);
    });

    test('a push with no event is left alone', () {
      expect(PushTarget.fromData({PushTarget.kindKey: 'slot_removed'}), isNull);
    });
  });

  group('reading the row', () {
    test('with its event and the thing, and no day needed', () {
      final item = InboxRowReader.read(
        serverRow({
          'title': 'Friendsgiving',
          'starts_at': '2026-11-28T23:00:00Z',
          'time_zone': 'America/Chicago',
          'actor_name': 'Jordan',
          'label': 'Cranberry sauce',
        }),
      )!;
      expect(item.kind, PushKind.slotRemoved);
      expect(item.eventId, 'friendsgiving');
      expect(item.title, 'Friendsgiving');
      expect(item.actorName, 'Jordan');
      expect(item.label, 'Cranberry sauce');
      expect(item.asks, isNull);
      expect(
        item.target,
        const PushTarget(kind: PushKind.slotRemoved, eventId: 'friendsgiving'),
      );

      final noDay = InboxRowReader.read(
        serverRow({'title': 'Game night', 'label': 'Chips'}),
      );
      expect(noDay?.label, 'Chips');
    });

    test('one missing the thing, or its event, is left out', () {
      for (final row in [
        serverRow({'title': 'Friendsgiving', 'actor_name': 'Jordan'}),
        serverRow({'title': 'Friendsgiving', 'label': '  '}),
        serverRow({'title': 'Friendsgiving', 'label': 3}),
        serverRow({'label': 'Cranberry sauce'}, eventId: null),
      ]) {
        expect(InboxRowReader.read(row), isNull, reason: '$row');
      }
    });

    test('another kind keeps no thing', () {
      final item = InboxRowReader.read({
        ...serverRow({
          'title': 'Friendsgiving',
          'starts_at': '2026-11-28T23:00:00Z',
          'label': 'Cranberry sauce',
        }),
        'kind': 'santa_drawn',
      })!;
      expect(item.label, isNull);
    });
  });

  group('the words', () {
    test('name the host, the thing and the event, with the host in bold', () {
      expect(
        strings.inboxSentenceText(removedRow(), zone, twentyFourHour: false),
        'Jordan took Cranberry sauce off the bring list for Friendsgiving.',
      );
      final words = strings.inboxSentence(
        removedRow(),
        zone,
        twentyFourHour: false,
      );
      expect(words.before, isEmpty);
      expect(words.name, 'Jordan');
    });
  });

  group('the bell', () {
    testWidgets('it gives the dot only', (tester) async {
      final world = InboxWorld();
      await world.pump(tester);

      final row = removedRow();
      world.inbox.items.add(row);
      world.pushes.arrive(row.target, notificationId: row.id);
      await tester.pump();
      await tester.pump();
      expect(bellButton(tester).showDot, isTrue);
      for (var i = 0; i < 6; i++) {
        await tester.pump(AppDurations.durationSlow ~/ 6);
        expect(bellTurn(tester), 0, reason: 'no swing');
      }
      await tester.pumpAndSettle();
    });
  });
}
