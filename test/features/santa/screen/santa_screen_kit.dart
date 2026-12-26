// What the Secret Santa screen's tests share: the swap as an event with
// Secret Santa on, in "The Usuals" with all seven test people, Sam
// hosting, and the way in from its event page's card.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/santa/models/santa_answer.dart';
import 'package:rounds/features/santa/screen/santa_screen.dart';

import '../../../support/app_harness.dart';
import '../../../support/fake_event_photos.dart';
import '../../../support/fake_link_opener.dart';
import '../../../support/fake_santa_repository.dart';
import '../../event/event_test_kit.dart';

export '../../event/event_test_kit.dart'
    show alex, casey, jordan, morgan, riley, sam, taylor, zone;

/// The swap's day: Sat, Dec 19 at 6 PM in Central (MvpSantaEvent).
final swapStart = StartsAt(
  zone.momentAt(const CalendarDay(2026, 12, 19), const ClockTime(18, 0)),
);

/// The swap, its event page and its Secret Santa, as [me] sees them.
class SantaWorld {
  SantaWorld(
    TestPerson me, {
    TestPerson? host,
    String title = 'Secret Santa swap',
  }) : event = EventWorld(me) {
    final hostId = (host ?? sam).id;
    eventId = event.events.addEvent(
      groupId: event.groupId,
      creatorId: hostId,
      title: title,
      start: swapStart,
      secretSanta: true,
    );
    santa = FakeSantaRepository(
      caller: () => event.auth.current?.id,
      eventId: eventId,
      groupId: event.groupId,
      hostId: hostId,
      members: [for (final person in testPeople) person.id],
    )..names.addAll({for (final p in testPeople) p.id: p.firstName});
  }

  final EventWorld event;
  late final String eventId;
  late final FakeSantaRepository santa;
  final links = FakeLinkOpener();

  /// [people] answer, in this order, as they would on their own phones.
  void answers(Map<TestPerson, SantaAnswer> people) {
    for (final entry in people.entries) {
      santa.answers
        ..remove(entry.key.id)
        ..[entry.key.id] = entry.value;
    }
  }

  /// Names drawn as the server would: each person in gives to the next
  /// one in, in the order they answered.
  void drawn() {
    final joined = [
      for (final entry in santa.answers.entries)
        if (entry.value == SantaAnswer.joined) entry.key,
    ];
    for (final (i, giver) in joined.indexed) {
      santa.matches[giver] = joined[(i + 1) % joined.length];
    }
    santa.drawnAt = DateTime.utc(2026, 12, 18, 20);
  }

  Future<void> pump(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
    FakeEventPhotos? eventPhotos,
  }) => pumpApp(
    tester,
    auth: event.auth,
    crew: event.crew,
    events: event.events,
    santa: santa,
    eventPhotos: eventPhotos,
    links: links,
    clock: event.clock,
    timeZone: zone,
    phone: phone,
    textScale: textScale,
  );

  /// Opens the Secret Santa screen straight from the router, inside the
  /// Events tab, and lets it settle unless [settle] is false.
  Future<void> open(WidgetTester tester, {bool settle = true}) async {
    GoRouter.of(
      tester.element(find.byType(AppTabBar)),
    ).go(AppRoutes.santaOn(AppRoutes.events, eventId));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }
}

/// [finder] on the Secret Santa screen only.
Finder onSanta(Finder finder) =>
    find.descendant(of: find.byType(SantaScreen), matching: finder);
