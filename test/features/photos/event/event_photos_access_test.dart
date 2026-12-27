// Which events have a Photos page beside their Details, and who may add to
// it (photos-1 Part B; hidden-1: a group without Rounds+ has none).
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
  int? photos = 0,
  String? groupId = 'usuals',
  bool cancelled = false,
}) => EventPhotosAccess.of(
  event: _event(groupId: groupId, cancelled: cancelled),
  pass: pass,
  photoCount: photos,
);

void main() {
  group('with Rounds+', () {
    test('every event has the Photos page and takes photos', () {
      final access = _access(_on)!;
      expect(access.canAdd, isTrue);
      expect(access.lapsed, isFalse);
    });

    test('a cancelled event keeps the page only while it has photos, and '
        'takes no more', () {
      expect(_access(_on, cancelled: true, photos: 0), isNull);
      expect(_access(_on, cancelled: true, photos: null), isNull);
      final access = _access(_on, cancelled: true, photos: 2)!;
      expect(access.canAdd, isFalse);
    });
  });

  group('a group that has never had Rounds+', () {
    test('has no Photos page on any event, past or not (hidden-1, Done '
        'when 1)', () {
      for (final photos in [null, 0, 3]) {
        expect(_access(_never, photos: photos), isNull);
      }
    });
  });

  group('once Rounds+ has ended', () {
    test('the photos stay, under the line that says when, and no more can '
        'be added', () {
      final access = _access(_lapsed, photos: 3)!;
      expect(access.lapsed, isTrue);
      expect(access.endedAt, _ended);
      expect(access.canAdd, isFalse);
    });

    test('an event with no photos has only its Details', () {
      expect(_access(_lapsed, photos: 0), isNull);
      expect(_access(_lapsed, photos: null), isNull);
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
