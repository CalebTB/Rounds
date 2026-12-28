// Sprint 10's three money kinds: their names on the server, which are about
// an event, which ring the bell, and where a push about each opens.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';

void main() {
  test('the kinds carry the server\'s names', () {
    expect(PushKind.fromServer('expense_new'), PushKind.expenseNew);
    expect(PushKind.fromServer('balance_paid'), PushKind.balancePaid);
    expect(PushKind.fromServer('balance_nudge'), PushKind.balanceNudge);
  });

  test('a new cost is about its event; a balance marked paid or nudged, '
      'which can span events, is about none', () {
    expect(PushKind.expenseNew.aboutEvent, isTrue);
    expect(PushKind.balancePaid.aboutEvent, isFalse);
    expect(PushKind.balanceNudge.aboutEvent, isFalse);
  });

  test('only a chat message, a crew chat\'s message (chat piece 2), a '
      'balance marked paid, a thing taken off the bring list, a birthday '
      'card, a friend\'s birthday today (bday-1) and an ask for photos '
      '(photos-2) don\'t need you: every other kind rings the bell', () {
    for (final kind in PushKind.values) {
      expect(
        kind.needsYou,
        kind != PushKind.chatMessage &&
            kind != PushKind.crewMessage &&
            kind != PushKind.balancePaid &&
            kind != PushKind.slotRemoved &&
            // A birthday card waiting, and a friend's birthday today,
            // only tell (bday-1).
            kind != PushKind.birthdayCard &&
            kind != PushKind.birthdayToday &&
            // An ask for photos, which nobody owes (photos-2).
            kind != PushKind.photoAsk,
        reason: '$kind',
      );
    }
  });

  group('a push\'s data', () {
    test('a new cost opens its Expense screen inside Home', () {
      final target = PushTarget.fromData({
        PushTarget.kindKey: 'expense_new',
        PushTarget.eventIdKey: 'friendsgiving',
        PushTarget.expenseIdKey: 'groceries',
        PushTarget.notificationIdKey: 'n1',
      });
      expect(
        target,
        const PushTarget(
          kind: PushKind.expenseNew,
          eventId: 'friendsgiving',
          expenseId: 'groceries',
        ),
      );
      expect(
        target!.location,
        AppRoutes.expenseOn(AppRoutes.home, 'groceries'),
      );
      expect(target.opensTab, isFalse);
    });

    test('a new cost from a send-push that doesn\'t name it opens its event; '
        'one with no event is left out', () {
      final target = PushTarget.fromData({
        PushTarget.kindKey: 'expense_new',
        PushTarget.eventIdKey: 'friendsgiving',
      });
      expect(target!.expenseId, isNull);
      expect(
        target.location,
        AppRoutes.eventOn(AppRoutes.home, 'friendsgiving'),
      );
      expect(
        PushTarget.fromData({
          PushTarget.kindKey: 'expense_new',
          PushTarget.expenseIdKey: 'groceries',
        }),
        isNull,
      );
    });

    test('a balance nudge opens Settle up with whoever nudged inside Home', () {
      final target = PushTarget.fromData({
        PushTarget.kindKey: 'balance_nudge',
        PushTarget.actorIdKey: 'jordan',
        PushTarget.notificationIdKey: 'n2',
      });
      expect(
        target,
        const PushTarget(kind: PushKind.balanceNudge, personId: 'jordan'),
      );
      expect(target!.eventId, isNull);
      expect(target.location, AppRoutes.settleOn(AppRoutes.home, 'jordan'));
      expect(target.opensTab, isFalse);
    });

    test(
      'a balance nudge that doesn\'t name its person opens the Money tab',
      () {
        final target = PushTarget.fromData({
          PushTarget.kindKey: 'balance_nudge',
          PushTarget.actorIdKey: '',
        });
        expect(target!.personId, isNull);
        expect(target.location, AppRoutes.money);
        expect(target.opensTab, isTrue);
      },
    );

    test('a balance marked paid opens the Money tab, with no event needed', () {
      final target = PushTarget.fromData({
        PushTarget.kindKey: 'balance_paid',
        PushTarget.actorIdKey: 'jordan',
        PushTarget.expenseIdKey: 'groceries',
      });
      expect(target, const PushTarget(kind: PushKind.balancePaid));
      expect(target!.location, AppRoutes.money);
      expect(target.opensTab, isTrue);
    });

    test('other kinds ignore the money fields', () {
      final target = PushTarget.fromData({
        PushTarget.kindKey: 'reminder',
        PushTarget.eventIdKey: 'e1',
        PushTarget.expenseIdKey: 'x',
        PushTarget.actorIdKey: 'jordan',
      });
      expect(target, const PushTarget(kind: PushKind.reminder, eventId: 'e1'));
    });
  });
}
