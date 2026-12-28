// What the tests of an event's two pages and its Photos page share
// (photos-1 Part B): a group with Rounds+, an event that is over or still
// to come, its photos, and the phone's picker, signal and upload store.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_page.dart';
import 'package:rounds/features/event/past_event_page.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/photos/data/event_photo.dart';
import 'package:rounds/features/photos/data/event_photo_failure.dart';
import 'package:rounds/features/photos/data/event_photo_providers.dart';
import 'package:rounds/features/photos/data/photos_pass.dart';
import 'package:rounds/features/photos/event/event_pages_controller.dart';
import 'package:rounds/features/photos/event/event_pages_switch.dart';
import 'package:rounds/features/photos/event/event_photos_page.dart';
import 'package:rounds/features/photos/shared/photo_tile.dart';

import '../../../support/app_harness.dart';
import '../../../support/fake_event_photo_store.dart';
import '../../../support/fake_event_photos.dart';
import '../../../support/fake_id_maker.dart';
import '../../../support/fake_online_status.dart';
import '../../../support/fake_photos.dart';
import '../../event/event_test_kit.dart';

export '../../../support/fake_event_photo_store.dart';
export '../../../support/fake_event_photos.dart';
export '../../../support/fake_online_status.dart';
export '../../../support/fake_photos.dart';
export '../../event/event_test_kit.dart';

const withPlus = PhotosPass(PhotosPassState.on);
const neverPlus = PhotosPass(PhotosPassState.never);

/// Rounds+ ended on Nov 1, 2026.
final lapsedPlus = PhotosPass(
  PhotosPassState.lapsed,
  endedAt: DateTime.utc(2026, 11, 1),
);

/// Bonfire night in "The Usuals", Sam's, with Alex signed in unless [me]
/// says: over (Sat, Oct 17) unless [upcoming], when it is tonight at 7.
/// The group has Rounds+ unless [pass] says, and the event the photos
/// [photos] makes from its id, newest first.
(EventWorld, String) photosWorld({
  TestPerson? me,
  PhotosPass pass = withPlus,
  bool upcoming = false,
  bool cancelled = false,
  String title = 'Bonfire night',
  List<EventPhoto> Function(String eventId)? photos,
}) {
  final world = EventWorld(me ?? alex);
  final id = world.friendsgiving(
    host: sam,
    title: title,
    start: StartsAt(
      zone.momentAt(
        upcoming
            ? const CalendarDay(2026, 11, 28)
            : const CalendarDay(2026, 10, 17),
        const ClockTime(19, 0),
      ),
    ),
    placeName: 'Sam’s backyard',
    cancelled: cancelled,
  );
  world.photos.passes = {world.groupId: pass};
  if (photos != null) world.photos.byEvent = {id: photos(id)};
  return (world, id);
}

/// [from]'s photos and Rounds+, with the photos' own read held or failing
/// apart from the rest: the group's Rounds+ still reads.
class SlowEventPhotos extends FakeEventPhotos {
  SlowEventPhotos(FakeEventPhotos from)
    : super(byEvent: from.byEvent, passes: from.passes);

  Completer<void>? photosHold;
  EventPhotoFailureKind? photosFailure;

  @override
  Future<List<EventPhoto>> photos(String eventId) async {
    await photosHold?.future;
    final kind = photosFailure;
    if (kind != null) throw EventPhotoFailure(kind);
    return super.photos(eventId);
  }
}

/// [count] photos on [eventId], newest first, named `p1` on, from [by] in
/// turn.
List<EventPhoto> photosFrom(String eventId, int count, List<TestPerson> by) => [
  for (var i = 0; i < count; i++)
    photoOf(
      'p${i + 1}',
      eventId: eventId,
      userId: by[i % by.length].id,
      minutesAgo: i,
    ),
];

/// Pumps the app over [world] with the phone's [picker] and signal, and
/// the ids the upload queue will hand out: a key, then a photo's id, for
/// each photo added.
Future<void> pumpPhotos(
  WidgetTester tester,
  EventWorld world, {
  FakeEventPhotos? photos,
  Phone phone = everydayPhone,
  double textScale = 1,
  FakePhotoPicker? picker,
  FakeOnlineStatus? online,
  List<String> ids = const [],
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
  clock: world.clock,
  timeZone: zone,
  phone: phone,
  textScale: textScale,
  links: world.links,
  eventPhotos: photos ?? world.photos,
  photoPicker: picker,
  online: online,
  ids: FakeIdMaker(ids),
);

/// Opens [eventId] on its Photos page, as the album and the ask do.
Future<void> openEventPhotos(
  WidgetTester tester,
  String eventId, {
  bool settle = true,
}) async {
  GoRouter.of(
    tester.element(find.byType(AppTabBar)),
  ).go(AppRoutes.eventPhotosOn(AppRoutes.events, eventId));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// The store the app's upload queue writes to.
FakeEventPhotoStore storeOf(WidgetTester tester) =>
    ProviderScope.containerOf(
          tester.element(find.byType(AppTabBar)),
        ).read(eventPhotoStoreProvider)
        as FakeEventPhotoStore;

/// The switch between the event's two pages.
Finder get pageSwitch => onEvent(find.byType(EventPagesSwitch));

/// The half of the switch that reads [label].
Finder switchHalf(String label) =>
    find.descendant(of: pageSwitch, matching: find.text(label));

/// The two pages' controller.
EventPagesController pagesOf(WidgetTester tester) =>
    tester.widget<EventPagesSwitch>(pageSwitch).controller;

/// The Details page, whichever the event has, and the Photos page. A page
/// that is away isn't found.
Finder get detailsPage => onEvent(
  find.byWidgetPredicate(
    (widget) => widget is EventPage || widget is PastEventPage,
  ),
);
Finder get photosPage => onEvent(find.byType(EventPhotosPage));

/// The photo tiles on the page, first to last.
Finder get tiles => onEvent(find.byType(PhotoTile));

/// The small Add beside the count line.
Finder get addButton => onEvent(
  find.byWidgetPredicate(
    (widget) => widget is AppButton && widget.label == strings.photosEventAdd,
  ),
);

/// Collage beside it, once the event is over.
Finder get collageButton => onEvent(
  find.byWidgetPredicate(
    (widget) => widget is AppButton && widget.label == strings.collageTitle,
  ),
);

/// Opens Add photos from the count line and chooses from the phone.
Future<void> addFromPhone(WidgetTester tester) async {
  await tester.tap(addButton);
  await tester.pumpAndSettle();
  await tester.tap(find.text(strings.photosEventChoose));
  await tester.pumpAndSettle();
}

/// [photos] as the event's photos now, newest first, as the server has
/// them after a change.
void nowHas(EventWorld world, String eventId, List<EventPhoto> photos) {
  world.photos.byEvent = {...world.photos.byEvent, eventId: photos};
}

/// Whether the Details page is the one showing.
void expectOnDetails(WidgetTester tester) {
  expect(pagesOf(tester).page.value, EventPagesController.details);
  expect(detailsPage, findsOneWidget);
  expect(photosPage, findsNothing);
}

/// Whether the Photos page is the one showing.
void expectOnPhotos(WidgetTester tester) {
  expect(pagesOf(tester).page.value, EventPagesController.photos);
  expect(photosPage, findsOneWidget);
  expect(detailsPage, findsNothing);
}

/// Turns Reduce Motion on for this test.
void reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}
