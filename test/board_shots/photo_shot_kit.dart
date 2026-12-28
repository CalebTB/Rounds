// What the shots of the photo screens share (photos-1, the join): pictures
// a tile can show, and Bonfire night in a group with Rounds+.
//
// A test draws every photo as one pixel. These shots draw the three
// example pictures that come with the app instead (`assets/photos/`), each
// photo one of them by its id, so a grid reads as a grid here and on the
// simulator alike. As in the birthday shots, the boards' "You" is Alex and
// the boards' Priya is Casey. Jordan owns The Usuals, as on the boards.
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/photo_save/photo_save_providers.dart';
import 'package:rounds/core/theme/timing.dart';
import 'package:rounds/core/widgets/widgets.dart' show skeletonPulseLength;
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/money/expense.dart';
import 'package:rounds/features/photos/data/event_photo.dart';
import 'package:rounds/features/photos/data/photo_shrinker.dart';
import 'package:rounds/features/photos/data/photos_pass.dart';

import '../features/photos/event/event_photos_kit.dart';
import '../features/photos/viewer/photo_viewer_kit.dart' show FakePhotoSaver;
import '../support/app_harness.dart';
import '../support/fake_group_limits_repository.dart';
import '../support/fake_id_maker.dart';

export '../features/photos/event/event_photos_kit.dart';
export '../features/photos/viewer/photo_viewer_kit.dart' show FakePhotoSaver;

/// The three example pictures that come with the app: the bonfire, the
/// friends, the marshmallow.
const _pictures = [
  'assets/photos/example_bonfire.jpg',
  'assets/photos/example_friends.jpg',
  'assets/photos/example_smore.jpg',
];

/// The picture a photo's link shows: one of the app's three, by the
/// photo's id, the same for its small copy and the photo itself.
ImageProvider shotPicture(Uri link) {
  final id = link.pathSegments.last.split('.').first;
  final sum = id.codeUnits.fold(0, (sum, unit) => sum + unit);
  return _ShotPicture(
    link,
    AssetImage(_pictures[_mix[sum % _mix.length] % _pictures.length]),
  );
}

/// The app's [picture] standing for [link]: one of its own for each link,
/// as a phone has, since a cover tells its layers apart by their pictures.
@immutable
class _ShotPicture extends ImageProvider<AssetBundleImageKey> {
  const _ShotPicture(this.link, this.picture);

  final Uri link;
  final AssetImage picture;

  @override
  Future<AssetBundleImageKey> obtainKey(ImageConfiguration configuration) =>
      picture.obtainKey(configuration);

  @override
  ImageStreamCompleter loadImage(
    AssetBundleImageKey key,
    ImageDecoderCallback decode,
  ) => picture.loadImage(key, decode);

  @override
  bool operator ==(Object other) =>
      other is _ShotPicture && other.link == link && other.picture == picture;

  @override
  int get hashCode => Object.hash(link, picture);
}

/// Which picture each photo in a row of ids shows, mixed so a grid three
/// across doesn't fall into columns.
const _mix = [0, 1, 2, 1, 0, 2, 2, 0, 1, 0, 2, 1, 1, 2, 0, 2, 1, 0, 0, 2];

/// Reads the app's three pictures before the app is pumped, so every tile
/// shows its picture on its first frame, and hands back their files, for
/// a shot that picks photos from the phone. Pictures are read outside the
/// test's own clock.
Future<List<Uint8List>> loadShotPictures(WidgetTester tester) async {
  final files = await tester.runAsync(() async {
    final files = <Uint8List>[];
    for (final picture in _pictures) {
      final file = (await rootBundle.load(picture)).buffer.asUint8List();
      files.add(file);
      await readShotPicture(AssetImage(picture));
      await readShotPicture(MemoryImage(file));
    }
    return files;
  });
  return files!;
}

/// Reads [picture] to the end, so the app has it on its first frame. Runs
/// outside the test's own clock, in `tester.runAsync`.
Future<void> readShotPicture(ImageProvider picture) {
  final done = Completer<void>();
  final stream = picture.resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (_, _) {
      if (!done.isCompleted) done.complete();
    },
    onError: (error, stack) {
      if (!done.isCompleted) done.completeError(error, stack);
    },
  );
  stream.addListener(listener);
  return done.future;
}

/// A photo's small copy as the picked file itself, so a tile on its way
/// up shows its picture.
class ShotShrinker implements PhotoShrinker {
  const ShotShrinker();

  @override
  Future<ShrunkPhoto> shrink(Uint8List original) async =>
      ShrunkPhoto(photo: original, small: original, width: 3, height: 4);
}

/// Rounds+ that ended on Sunday, Nov 15, 2026, two weeks before the
/// shots' Saturday.
final shotLapsed = PhotosPass(
  PhotosPassState.lapsed,
  endedAt: DateTime.utc(2026, 11, 15, 18),
);

/// The people the boards' photos are from, in turn: six of them.
final shotPeople = [sam, jordan, riley, casey, morgan, alex];

/// [count] photos on [eventId], newest first, `p1` on, from [by] in turn
/// (six people unless said), the newest added Sat, Oct 17 at 9:42 PM and
/// each a minute before the last. Every fourth is wide.
List<EventPhoto> shotPhotos(
  String eventId,
  int count, {
  List<TestPerson>? by,
}) => [
  for (var i = 0; i < count; i++)
    EventPhoto(
      id: 'p${i + 1}',
      eventId: eventId,
      userId: (by ?? shotPeople)[i % (by ?? shotPeople).length].id,
      width: i % 4 == 3 ? 2048 : 1536,
      height: i % 4 == 3 ? 1536 : 2048,
      addedAt: zone
          .momentAt(const CalendarDay(2026, 10, 17), const ClockTime(21, 42))
          .subtract(Duration(minutes: i)),
    ),
];

/// Bonfire night, over, as [me] sees it (Alex unless said): Sam's, at
/// Sam's backyard, in The Usuals, which Jordan owns and which has Rounds+
/// unless [pass] says; 8 went, and Sam's $56 of s'mores and firewood is
/// all paid back. [photos] makes its photos from its id.
class BonfireShot {
  BonfireShot({
    TestPerson? me,
    PhotosPass pass = withPlus,
    List<EventPhoto> Function(String eventId)? photos,
  }) : world = EventWorld(
         me ?? alex,
         members: [jordan, sam, alex, riley, casey, morgan, taylor],
       ) {
    id = world.friendsgiving(
      host: sam,
      title: 'Bonfire night',
      start: StartsAt(
        zone.momentAt(const CalendarDay(2026, 10, 17), const ClockTime(19, 0)),
      ),
      placeName: 'Sam’s backyard',
      address: '9 Elm Road',
      note: 'Bring a blanket.',
    );
    world.answers(id, {
      sam: RsvpResponse.going,
      jordan: RsvpResponse.going,
      alex: RsvpResponse.going,
      riley: RsvpResponse.going,
      morgan: RsvpResponse.maybe,
    });
    world.events.putAnswer(id, casey.id, RsvpResponse.going, guests: 3);
    final cost = world.money.split(
      id: 'smores',
      eventId: id,
      eventTitle: 'Bonfire night',
      payerId: sam.id,
      amountCents: 5600,
      note: 'S’mores + firewood',
      people: [for (final person in testPeople) person.id],
      createdAt: noonInCentral.subtract(const Duration(days: 40)).toUtc(),
    );
    world.money.put(
      Expense(
        id: cost.id,
        eventId: cost.eventId,
        eventTitle: cost.eventTitle,
        payerId: cost.payerId,
        amountCents: cost.amountCents,
        note: cost.note,
        createdAt: cost.createdAt,
        shares: [
          for (final share in cost.shares)
            ExpenseShare(
              personId: share.personId,
              amountCents: share.amountCents,
              paidAt: share.paidAt ?? cost.createdAt,
              markedBy: share.markedBy ?? share.personId,
            ),
        ],
      ),
    );
    world.photos.passes = {world.groupId: pass};
    if (photos != null) world.photos.byEvent = {id: photos(id)};
    // With Rounds+ the event's chat was kept a month (photos-2).
    if (pass.state == PhotosPassState.on) {
      world.groupLimits.byGroup[world.groupId] = fakePlusGroupLimits;
    }
  }

  final EventWorld world;
  late final String id;

  /// What saving a photo meets: the phone keeps it unless a shot says.
  final saver = FakePhotoSaver();

  /// The event's photos now, as the server has them after a change.
  void nowHas(List<EventPhoto> photos) =>
      world.photos.byEvent = {...world.photos.byEvent, id: photos};

  /// Pumps the app with the pictures read, reading photos from [photos]
  /// when given, with the phone's [picker] and signal and the [ids] the
  /// upload queue hands out: a key, then a photo's id, for each one added.
  Future<void> pump(
    WidgetTester tester, {
    FakeEventPhotos? photos,
    FakePhotoPicker? picker,
    FakeOnlineStatus? online,
    List<String> ids = const [],
  }) => pumpPhotoShot(
    tester,
    world,
    photos: photos,
    picker: picker,
    online: online,
    ids: ids,
    saver: saver,
  );
}

/// Pumps the app over [world] with the app's three pictures for photos.
Future<void> pumpPhotoShot(
  WidgetTester tester,
  EventWorld world, {
  FakeEventPhotos? photos,
  FakePhotoPicker? picker,
  FakeOnlineStatus? online,
  List<String> ids = const [],
  FakePhotoSaver? saver,
}) async {
  await loadShotPictures(tester);
  await pumpApp(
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
    groupLimits: world.groupLimits,
    clock: world.clock,
    timeZone: zone,
    links: world.links,
    eventPhotos: photos ?? world.photos,
    photoImages: shotPicture,
    photoShrinker: const ShotShrinker(),
    photoPicker: picker,
    online: online,
    ids: FakeIdMaker(ids),
    overrides: [
      photoSaverProvider.overrideWithValue(saver ?? FakePhotoSaver()),
    ],
  );
}

/// Past the quiet start of a screen that is loading, and on to the next
/// frame where its skeleton is at full strength, as its board draws it:
/// the skeleton pulses with the frame clock, and never settles.
Future<void> pumpToFullSkeleton(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(LoadingTiming.quietFor);
  var at = Duration.zero;
  SchedulerBinding.instance.scheduleFrameCallback((stamp) => at = stamp);
  await tester.pump();
  final pulse = skeletonPulseLength.inMicroseconds;
  await tester.pump(Duration(microseconds: pulse - at.inMicroseconds % pulse));
}
