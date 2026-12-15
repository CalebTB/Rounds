import 'came_person.dart';
import 'split_offer.dart';

/// A row of `my_split_offers`. Throws a [FormatException] or a [TypeError]
/// for a row it can't read.
SplitOffer splitOfferFromRow(Map<String, dynamic> row) => SplitOffer(
  eventId: row['event_id'] as String,
  groupId: row['group_id'] as String?,
  title: row['title'] as String,
  endsAt: DateTime.parse(row['ends_at'] as String).toUtc(),
  came: [
    for (final person in row['came'] as List<dynamic>)
      _cameFrom(Map<String, dynamic>.from(person as Map)),
  ],
);

/// One of a row's `came`: `{user_id, display_name, avatar_path, is_host}`.
/// The face comes from the person's id (`AppAvatar.personId`), so the
/// avatar path isn't kept.
CamePerson _cameFrom(Map<String, dynamic> person) => CamePerson(
  id: person['user_id'] as String,
  name: person['display_name'] as String? ?? '',
  isHost: person['is_host'] as bool? ?? false,
);
