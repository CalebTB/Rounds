// A friend's birthday (Sprint 8: "Birthday reminders as a push"): the
// phone's part. The `birthday` kind is about no event; its actor is the
// friend whose birthday it is. Its bell row reads "It's Jordan's birthday
// today." with the name in bold, and the row, a tapped push and the in-app
// banner open the Crew tab.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_screen.dart';
import 'package:rounds/features/inbox/inbox_item.dart';
import 'package:rounds/features/inbox/inbox_row.dart';
import 'package:rounds/features/inbox/inbox_row_reader.dart';
import 'package:rounds/features/inbox/inbox_words.dart';

import '../../support/app_harness.dart';
import '../../support/fake_pushes.dart';
import '../../support/router_path.dart';
import 'inbox_test_kit.dart';

/// Jordan's birthday row, written at 9 AM on the day.
InboxItem birthdayRow({String id = 'row-birthday'}) => InboxItem(
  id: id,
  kind: PushKind.birthday,
  actorId: jordan.id,
  actorName: jordan.firstName,
  title: '',
  createdAt: fivePmInCentral.subtract(const Duration(hours: 8)),
);

const birthday = PushTarget(kind: PushKind.birthday);

void main() {
  group('the kind', () {
    test('is "birthday" on the server, and about no event', () {
      expect(PushKind.fromServer('birthday'), PushKind.birthday);
      expect(PushKind.birthday.serverName, 'birthday');
      expect(PushKind.birthday.aboutEvent, isFalse);
      expect(PushKind.birthday.isSanta, isFalse);
      // Sprint 10's balance kinds span events, so they are about none too,
      // and a crew chat's message (chat piece 2) is the group's; the
      // birthday card's kinds are about a birthday plan (bday-1), and the
      // split of a Rounds+ pass is the group's (plus-3).
      const noEvent = {
        PushKind.birthday,
        PushKind.balancePaid,
        PushKind.balanceNudge,
        PushKind.crewMessage,
        PushKind.birthdayHeadsUp,
        PushKind.birthdayLastCall,
        PushKind.birthdayCard,
        PushKind.passSplit,
        PushKind.birthdayToday,
      };
      for (final kind in PushKind.values) {
        expect(kind.aboutEvent, !noEvent.contains(kind), reason: '$kind');
      }
    });

    test('a push\'s data opens the Crew tab, with no event needed; other '
        'kinds still need theirs', () {
      final target = PushTarget.fromData({
        PushTarget.kindKey: 'birthday',
        PushTarget.notificationIdKey: 'n1',
      });
      expect(target, birthday);
      expect(target!.eventId, isNull);
      expect(target.location, AppRoutes.crew);
      expect(target.opensTab, isTrue);
      expect(PushTarget.fromData({PushTarget.kindKey: 'reminder'}), isNull);
      const reminder = PushTarget(kind: PushKind.reminder, eventId: 'e1');
      expect(reminder.opensTab, isFalse);
      expect(reminder.location, AppRoutes.eventOn(AppRoutes.home, 'e1'));
    });

    test('a bell row with no event, no start and the friend as its actor '
        'is read; one of an event kind with no event is still left out', () {
      final item = InboxRowReader.read({
        'id': 'n1',
        'kind': 'birthday',
        'event_id': null,
        'actor_id': jordan.id,
        'data': {'actor_name': 'Jordan', 'year': 2026},
        'created_at': '2026-11-28T15:00:00Z',
      });
      expect(item, isNotNull);
      expect(item!.kind, PushKind.birthday);
      expect(item.eventId, isNull);
      expect(item.start, isNull);
      expect(item.actorId, jordan.id);
      expect(item.actorName, 'Jordan');
      expect(item.asks, isNull);
      expect(item.target, birthday);
      expect(
        InboxRowReader.read({
          'id': 'n2',
          'kind': 'event_new',
          'event_id': null,
          'actor_id': jordan.id,
          'data': {'actor_name': 'Jordan'},
          'created_at': '2026-11-28T15:00:00Z',
        }),
        isNull,
      );
    });

    test('its sentence: "Jordan\'s birthday is in a week.", the name apart '
        'for bold, and never a year or an age', () {
      final words = strings.inboxSentence(
        birthdayRow(),
        zone,
        twentyFourHour: false,
      );
      expect(words.before, '');
      expect(words.name, 'Jordan');
      expect(words.after, '’s birthday is in a week.');
      expect(
        strings.inboxSentenceText(birthdayRow(), zone, twentyFourHour: false),
        strings.inboxBirthday('Jordan'),
      );
      expect(strings.inboxBirthday('Jordan'), isNot(contains('2026')));
    });
  });

  group('Notifications', () {
    testWidgets('the row: Jordan\'s face, the sentence with Jordan in bold, '
        'and no button', (tester) async {
      final world = InboxWorld(items: [birthdayRow()]);
      await world.pump(tester);
      await openInbox(tester);

      final row = onInbox(find.byType(InboxRow));
      expect(row, findsOneWidget);
      final avatar = tester.widget<AppAvatar>(
        find.descendant(of: row, matching: find.byType(AppAvatar)),
      );
      expect(avatar.name, 'Jordan');
      expect(avatar.color, AvatarColor.forPerson(jordan.id));
      final sentence = tester.widget<RichText>(
        find.descendant(
          of: row,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is RichText &&
                widget.text.toPlainText().contains('birthday'),
          ),
        ),
      );
      expect(sentence.text.toPlainText(), strings.inboxBirthday('Jordan'));
      final bold = <String>[];
      sentence.text.visitChildren((span) {
        if (span is TextSpan &&
            span.style?.fontWeight == AppTextStyles.calloutStrong.fontWeight &&
            span.text != null) {
          bold.add(span.text!);
        }
        return true;
      });
      expect(bold, ['Jordan']);
      expect(
        find.descendant(of: row, matching: find.byType(AppButton)),
        findsNothing,
      );
    });

    testWidgets('tapping the row opens the Crew tab', (tester) async {
      final world = InboxWorld(items: [birthdayRow()]);
      await world.pump(tester);
      await openInbox(tester);

      await tester.tap(onInbox(find.byType(InboxRow)));
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.crew);
      expect(find.byType(CrewScreen).hitTestable(), findsOneWidget);

      // The tabs keep their own stacks: Home comes back as Home, with the
      // list closed behind the tap.
      await tester.tap(tabBarLabel(strings.tabHome));
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.home);
    });

    testWidgets('a birthday among event rows: each opens its own place', (
      tester,
    ) async {
      final world = InboxWorld(
        items: [
          birthdayRow(),
          inboxRow(ago: const Duration(days: 1)),
        ],
      );
      await world.pump(tester);
      await openInbox(tester);
      expect(onInbox(find.byType(InboxRow)), findsNWidgets(2));
      expect(
        onInbox(
          find.textContaining('birthday is in a week', findRichText: true),
        ),
        findsOneWidget,
      );
    });
  });

  group('the push', () {
    testWidgets('tapped in the background, it opens the Crew tab', (
      tester,
    ) async {
      final pushes = FakePushMessages();
      final world = InboxWorld();
      await pumpApp(
        tester,
        auth: world.auth,
        crew: world.crew,
        events: world.events,
        inbox: world.inbox,
        clock: world.clock,
        timeZone: zone,
        pushMessages: pushes,
      );
      expect(routerPath(tester), AppRoutes.home);

      pushes.tap(birthday);
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.crew);
      expect(find.byType(CrewScreen).hitTestable(), findsOneWidget);
    });

    testWidgets('that opened the app from closed, it opens the Crew tab', (
      tester,
    ) async {
      final world = InboxWorld();
      await pumpApp(
        tester,
        auth: world.auth,
        crew: world.crew,
        events: world.events,
        inbox: world.inbox,
        clock: world.clock,
        timeZone: zone,
        pushMessages: FakePushMessages(opened: birthday),
      );
      expect(routerPath(tester), AppRoutes.crew);
    });

    testWidgets('arriving while the app is open, its banner opens the Crew '
        'tab', (tester) async {
      final world = InboxWorld();
      await world.pump(tester);

      world.pushes.arrive(birthday, notificationId: 'n1');
      await tester.pump();
      await tester.pump(AppDurations.durationBase);
      await tester.pump(AppDurations.durationBase);
      final banner = find.byType(AppPushBanner);
      expect(banner, findsOneWidget);
      await tester.tap(banner);
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.crew);
    });
  });
}
