// Which events have a Photos page beside their Details, what that page is
// and who may add to it (photos-1 Part B; the plan's "Done when" 8: "a
// free group's upcoming event looks as it does today").
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/events/event.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/photos/data/photos_pass.dart';
import 'package:rounds/features/photos/event/event_photos_access.dart';

final _ended = DateTime.utc(2026, 11, 1);

const _on = PhotosPass(PhotosPassState.on);
const _never = PhotosPass(PhotosPassState.never);
final _lapsed = PhotosPass(PhotosPassState.lapsed, endedAt: _ended);

Event _event({String? groupId = 'usuals', bool cancelled = false}) => Event(
  id: 'bonfire',
  groupId: groupId,
  creatorId: 'sam',
  title: 'Bonfire night',
  start: StartsAt(DateTime.utc(2026, 10, 17, 19)),
  endsAt: null,
  secretSanta: false,
  createdAt: DateTime.utc(2026, 10, 1),
  status: cancelled ? EventStatus.cancelled : EventStatus.scheduled,
);

EventPhotosAccess? _access(
  PhotosPass? pass, {
  bool past = true,
  int? photos = 0,
  String? groupId = 'usuals',
  bool cancelled = false,
}) => EventPhotosAccess.of(
  event: _event(groupId: groupId, cancelled: cancelled),
  past: past,
  pass: pass,
  photoCount: photos,
);

void main() {
  group('with Rounds+', () {
    test('every event has the Photos page and takes photos: before, during '
        'and after', () {
      for (final past in [true, false]) {
        final access = _access(_on, past: past)!;
        expect(access.page, EventPhotosKind.photos);
        expect(access.canAdd, isTrue);
        expect(access.lapsed, isFalse);
        expect(access.groupId, 'usuals');
      }
    });

    test('a cancelled event keeps the page only while it has photos, and '
        'takes no more', () {
      expect(_access(_on, cancelled: true, photos: 0), isNull);
      expect(_access(_on, cancelled: true, photos: null), isNull);
      final access = _access(_on, cancelled: true, photos: 2)!;
      expect(access.page, EventPhotosKind.photos);
      expect(access.canAdd, isFalse);
    });
  });

  group('a group that has never had Rounds+', () {
    test('sees the page that offers it on its past events', () {
      final access = _access(_never)!;
      expect(access.page, EventPhotosKind.locked);
      expect(access.canAdd, isFalse);
    });

    test('and nothing new on an event that isn’t over', () {
      expect(_access(_never, past: false), isNull);
    });
  });

  group('once Rounds+ has ended', () {
    test('the photos stay, under the line that says when, and no more can '
        'be added', () {
      for (final past in [true, false]) {
        final access = _access(_lapsed, past: past, photos: 3)!;
        expect(access.page, EventPhotosKind.photos);
        expect(access.lapsed, isTrue);
        expect(access.endedAt, _ended);
        expect(access.canAdd, isFalse);
      }
    });

    test('a past event with no photos offers Rounds+ again', () {
      expect(_access(_lapsed, photos: 0)!.page, EventPhotosKind.locked);
    });

    test('an event that isn’t over, with none, has only its Details', () {
      expect(_access(_lapsed, past: false, photos: 0), isNull);
    });
  });

  test('a one-off has no group, so no photos', () {
    for (final pass in [_on, _never, _lapsed]) {
      expect(_access(pass, groupId: null, photos: 3), isNull);
    }
  });

  test('with the group’s Rounds+ not read, there is no Photos page', () {
    expect(_access(null, photos: 3), isNull);
  });

  test('the photos must be read first only where their number decides it', () {
    bool needs(PhotosPass? pass, {bool cancelled = false}) =>
        EventPhotosAccess.needsCount(
          event: _event(cancelled: cancelled),
          pass: pass,
        );
    expect(needs(_on), isFalse);
    expect(needs(_on, cancelled: true), isTrue);
    expect(needs(_lapsed), isTrue);
    expect(needs(_never), isFalse);
    expect(needs(null), isFalse);
  });
}
