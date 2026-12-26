// The order of an event's photo tiles and the line over them (photos-1
// Part B): this phone's photos on their way first, a landing photo keeping
// its tile, and "3 photos from Sam and you".
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/photos/data/event_photo.dart';
import 'package:rounds/features/photos/data/photo_upload.dart';
import 'package:rounds/features/photos/event/event_photo_adding.dart';
import 'package:rounds/features/photos/event/event_photo_entries.dart';
import 'package:rounds/features/photos/event/event_photos_words.dart';

import '../../../support/app_harness.dart' show strings;
import '../../../support/fake_event_photos.dart';

const _event = 'bonfire';

PhotoUpload _upload(String key) => PhotoUpload(key: key, eventId: _event);

EventPhoto _photo(String id, String by, {int minutesAgo = 0}) =>
    photoOf(id, eventId: _event, userId: by, minutesAgo: minutesAgo);

List<String> _keys(List<EventPhotoEntry> entries) => [
  for (final entry in entries) entry.key,
];

String _line(List<EventPhotoEntry> entries, {String me = 'alex'}) =>
    strings.eventPhotosCount(
      entries: entries,
      personId: me,
      nameOf: (id) => const {'sam': 'Sam', 'jordan': 'Jordan'}[id],
    );

List<EventPhotoEntry> _read(List<EventPhoto> photos) =>
    eventPhotoEntries(adding: const EventPhotoAdding(), photos: photos);

void main() {
  group('the tiles', () {
    test('are the event’s photos as read, newest first', () {
      final entries = _read([_photo('b', 'sam'), _photo('a', 'jordan')]);
      expect(_keys(entries), ['p:b', 'p:a']);
      expect(entries.every((entry) => !entry.fromThisPhone), isTrue);
    });

    test('start with this phone’s photos on their way, the last added '
        'first, so the next to land is nearest the photos', () {
      final entries = eventPhotoEntries(
        adding: EventPhotoAdding(
          uploads: [_upload('k1'), _upload('k2')],
          total: 2,
        ),
        photos: [_photo('a', 'sam')],
      );
      expect(_keys(entries), ['u:k2', 'u:k1', 'p:a']);
      expect(entries.first.upload?.key, 'k2');
      expect(entries.first.fromThisPhone, isTrue);
    });

    test('keep a photo’s tile and its small copy as it lands: before it '
        'is read back, and after', () {
      final preview = Uint8List.fromList([1]);
      final adding = EventPhotoAdding(
        uploads: [_upload('k2')],
        total: 2,
        done: 1,
        landed: {'new': LandedPhoto(key: 'k1', preview: preview)},
      );
      final before = eventPhotoEntries(
        adding: adding,
        photos: [_photo('a', 'sam')],
      );
      expect(_keys(before), ['u:k2', 'u:k1', 'p:a']);
      expect(before[1].photo, isNull);
      expect(before[1].upload, isNull);
      expect(before[1].preview, preview);

      final after = eventPhotoEntries(
        adding: adding,
        photos: [_photo('new', 'alex'), _photo('a', 'sam')],
      );
      expect(_keys(after), ['u:k2', 'u:k1', 'p:a']);
      expect(after[1].photo?.id, 'new');
      expect(after[1].preview, preview);
      expect(after[1].fromThisPhone, isTrue);
    });

    test('leave out a friend’s photo that is held back for now', () {
      final entries = eventPhotoEntries(
        adding: const EventPhotoAdding(),
        photos: [_photo('late', 'jordan'), _photo('a', 'sam')],
        held: {'late'},
      );
      expect(_keys(entries), ['p:a']);
    });
  });

  group('the line over the photos', () {
    test('names one or two people, with "you" last', () {
      expect(_line(_read([_photo('a', 'alex')])), '1 photo from you');
      expect(
        _line(_read([_photo('a', 'sam'), _photo('b', 'sam')])),
        '2 photos from Sam',
      );
      expect(
        _line(
          _read([_photo('a', 'alex'), _photo('b', 'sam'), _photo('c', 'sam')]),
        ),
        '3 photos from Sam and you',
      );
      expect(
        _line(
          _read([
            _photo('a', 'sam'),
            _photo('b', 'jordan'),
            _photo('c', 'sam'),
          ]),
        ),
        '3 photos from Sam and Jordan',
      );
    });

    test('counts people once there are three, you among them', () {
      expect(
        _line(
          _read([
            _photo('a', 'sam'),
            _photo('b', 'jordan'),
            _photo('c', 'alex'),
          ]),
        ),
        '3 photos from 3 people',
      );
    });

    test('counts people when someone has no name to show', () {
      expect(_line(_read([_photo('a', 'gone')])), '1 photo from 1 person');
      expect(
        _line(_read([_photo('a', 'gone'), _photo('b', 'sam')])),
        '2 photos from 2 people',
      );
    });

    test('counts only the photos everyone sees: one on its way isn’t one '
        'yet, and one just up from this phone is yours', () {
      final entries = eventPhotoEntries(
        adding: EventPhotoAdding(
          uploads: [_upload('k2')],
          total: 2,
          done: 1,
          landed: const {'new': LandedPhoto(key: 'k1')},
        ),
        photos: [_photo('a', 'sam')],
      );
      expect(entries, hasLength(3));
      expect(_line(entries), '2 photos from Sam and you');
    });
  });
}
