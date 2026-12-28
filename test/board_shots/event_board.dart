// The boards' Friendsgiving, for the shots of the event page, its guest
// list and Edit event: Jordan's, today at 5 PM at Jordan's place, eight
// going with guests, one maybe and one no reply, with its bring list, its
// chat and its groceries.
import 'package:flutter/painting.dart' show ImageProvider;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/bring/state/bring_providers.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/photos/data/photo_shrinker.dart';

import '../features/bring/bring_screen_kit.dart' show HeldBringRepository;
import '../features/event/event_test_kit.dart';
import '../support/app_harness.dart';
import '../support/fake_auto_nudges_repository.dart';
import '../support/fake_id_maker.dart';
import '../support/fake_online_status.dart';
import '../support/fake_photos.dart';
import '../support/fake_waiting_repository.dart';

/// Friendsgiving as [me] sees it (Sam unless said), hosted by [host]
/// (Jordan unless said), cancelled when [cancelled]. Its bring list is
/// empty when [emptyBring]; its cranberry sauce claimed by [cranberryBy].
/// With [costPerHeadCents], the host's estimate (money-1); without
/// [groceries], no cost yet.
class FriendsgivingBoard {
  FriendsgivingBoard({
    TestPerson? me,
    TestPerson? host,
    bool cancelled = false,
    bool emptyBring = false,
    TestPerson? cranberryBy,
    int? costPerHeadCents,
    bool groceries = true,
  }) : world = EventWorld(me ?? sam) {
    final hostedBy = host ?? jordan;
    id = world.friendsgiving(
      host: hostedBy,
      bringListOn: true,
      cancelled: cancelled,
      createdAt: noonInCentral.subtract(const Duration(days: 5)).toUtc(),
      costPerHeadCents: costPerHeadCents,
    );
    world.answers(id, {
      jordan: RsvpResponse.going,
      sam: RsvpResponse.going,
      casey: RsvpResponse.going,
      morgan: RsvpResponse.maybe,
    });
    world.events.putAnswer(id, alex.id, RsvpResponse.going, guests: 1);
    world.events.putAnswer(id, riley.id, RsvpResponse.going, guests: 2);
    bring = HeldBringRepository(
      caller: () => world.auth.current?.id,
      eventId: id,
      groupId: world.groupId,
      hostId: hostedBy.id,
    );
    if (!emptyBring) {
      bring
        ..put('Turkey', by: hostedBy, claimedBy: jordan)
        ..put('Cranberry sauce', by: hostedBy, claimedBy: cranberryBy)
        ..put('Pumpkin pie', by: hostedBy, claimedBy: alex)
        ..put('Rolls', by: hostedBy, claimedBy: riley)
        ..put('Green beans', by: hostedBy)
        ..put('Drinks', by: hostedBy, claimedBy: casey);
    }
    final morning = noonInCentral.subtract(const Duration(hours: 2));
    world.chat
      ..addText(id, authorId: jordan.id, body: 'Doors at 5!', sentAt: morning)
      ..addText(
        id,
        authorId: casey.id,
        body: 'I’ll bring a folding table',
        sentAt: morning.add(const Duration(minutes: 20)),
      )
      ..addText(
        id,
        authorId: riley.id,
        body: 'anyone doing green beans?',
        sentAt: morning.add(const Duration(minutes: 45)),
      );
    if (!groceries) return;
    world.money.split(
      id: 'groceries',
      eventId: id,
      eventTitle: 'Friendsgiving',
      payerId: jordan.id,
      amountCents: 9600,
      note: 'Groceries',
      people: [
        jordan,
        sam,
        alex,
        riley,
        casey,
        morgan,
      ].map((p) => p.id).toList(),
      createdAt: morning.toUtc(),
    );
  }

  final EventWorld world;
  late final String id;
  late final HeldBringRepository bring;

  /// Who hasn't: nobody waiting until a test puts its lists (nudges-1).
  late final waiting = FakeWaitingRepository(now: world.clock.now);

  /// Automatic nudges: off on every event until a test puts some
  /// (nudges-1).
  final autoNudges = FakeAutoNudgesRepository();

  /// Whether the phone is online: it is, until a test says not.
  final online = FakeOnlineStatus();

  /// Pumps the app on its fakes, this bring list in place of the server's.
  /// Photos are drawn as [photoImages] makes them, when given, and one
  /// added comes from [photoPicker], made small by [photoShrinker], with
  /// the [ids] the upload queue hands out: a key, then the photo's id.
  Future<void> pump(
    WidgetTester tester, {
    ImageProvider Function(Uri link)? photoImages,
    FakePhotoPicker? photoPicker,
    PhotoShrinker? photoShrinker,
    List<String>? ids,
  }) => pumpApp(
    tester,
    auth: world.auth,
    crew: world.crew,
    events: world.events,
    maps: world.maps,
    calendar: world.calendar,
    nudges: world.nudges,
    chat: world.chat,
    money: world.money,
    limits: world.limits,
    eventPhotos: world.photos,
    photoImages: photoImages,
    photoPicker: photoPicker,
    photoShrinker: photoShrinker,
    ids: ids == null ? null : FakeIdMaker(ids),
    waiting: waiting,
    autoNudges: autoNudges,
    online: online,
    clock: world.clock,
    timeZone: zone,
    overrides: [bringRepositoryProvider.overrideWithValue(bring)],
  );

  /// Pumps the app and opens the bring list in Events.
  Future<void> openBring(WidgetTester tester) async {
    await pump(tester);
    GoRouter.of(
      tester.element(find.byType(AppTabBar)),
    ).go(AppRoutes.bringOn(AppRoutes.events, id));
    await tester.pumpAndSettle();
  }

  /// Pumps the app and opens the event page in Events.
  Future<void> open(WidgetTester tester) async {
    await pump(tester);
    await openEvent(tester, id);
  }
}
