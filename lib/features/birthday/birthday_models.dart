import 'package:flutter/foundation.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/widgets/avatar/avatar_color.dart';

/// One birthday plan (`birthday_plans`, bday-1): a group's secret plan for
/// one person's birthday, opened by the server 14 days ahead (Builds 1).
/// Friends read it; the birthday person never does (Builds 2).
///
/// The counts are as the server has them now: [signedCount] notes out of
/// [groupSize], everyone in the group but the birthday person (Decided 3).
@immutable
class BirthdayPlan {
  const BirthdayPlan({
    required this.id,
    required this.groupId,
    required this.personId,
    required this.personName,
    required this.birthday,
    required this.opensAt,
    required this.sendsAt,
    required this.closesAt,
    required this.signedCount,
    required this.groupSize,
    required this.youSigned,
    this.sentAt,
    this.openedAt,
    this.yourNote,
  });

  final String id;
  final String groupId;

  /// The birthday person.
  final String personId;
  final String personName;

  /// The birthday's date this year, on the birthday person's calendar
  /// (Feb 29 on Feb 28 in a year without one, Builds 4).
  final CalendarDay birthday;

  /// When it opened: midnight 14 days ahead, in the birthday person's zone.
  final DateTime opensAt;

  /// When the card goes out: midnight on the day, in their zone. Notes can
  /// be changed until then (Builds 3).
  final DateTime sendsAt;

  /// When it closes for good: 7 days after the day (Builds 3).
  final DateTime closesAt;

  /// When the card went out, or null while it hasn't: before the day, or
  /// on the day with nobody signed yet (Builds 11).
  final DateTime? sentAt;

  /// When the birthday person first opened it, or null (Decided 13).
  final DateTime? openedAt;

  /// How many have signed: "5 of 7 have signed".
  final int signedCount;

  /// Everyone who can sign: the group's active members but the birthday
  /// person, now (Decided 3).
  final int groupSize;

  /// Whether the signed-in person has signed.
  final bool youSigned;

  /// The signed-in person's note, or null before they sign.
  final String? yourNote;

  bool get sent => sentAt != null;
  bool get opened => openedAt != null;

  @override
  bool operator ==(Object other) =>
      other is BirthdayPlan &&
      other.id == id &&
      other.groupId == groupId &&
      other.personId == personId &&
      other.personName == personName &&
      other.birthday == birthday &&
      other.opensAt == opensAt &&
      other.sendsAt == sendsAt &&
      other.closesAt == closesAt &&
      other.sentAt == sentAt &&
      other.openedAt == openedAt &&
      other.signedCount == signedCount &&
      other.groupSize == groupSize &&
      other.youSigned == youSigned &&
      other.yourNote == yourNote;

  @override
  int get hashCode => Object.hash(
    id,
    groupId,
    personId,
    personName,
    birthday,
    opensAt,
    sendsAt,
    closesAt,
    sentAt,
    openedAt,
    signedCount,
    groupSize,
    youSigned,
    yourNote,
  );

  @override
  String toString() =>
      'BirthdayPlan($id, $personName on $birthday, '
      '$signedCount of $groupSize)';
}

/// One note on a birthday card (`birthday_card_notes`): one per plan and
/// signer, up to `birthday_note_max_length` characters (Builds 9).
@immutable
class BirthdayNote {
  const BirthdayNote({
    required this.authorId,
    required this.authorName,
    required this.words,
    required this.writtenAt,
  });

  final String authorId;
  final String authorName;
  final String words;

  /// When it was first written: the card lists notes oldest first
  /// (Builds 14).
  final DateTime writtenAt;

  /// The author's avatar colour, the same in every group.
  AvatarColor get color => AvatarColor.forPerson(authorId);

  @override
  bool operator ==(Object other) =>
      other is BirthdayNote &&
      other.authorId == authorId &&
      other.authorName == authorName &&
      other.words == words &&
      other.writtenAt == writtenAt;

  @override
  int get hashCode => Object.hash(authorId, authorName, words, writtenAt);

  @override
  String toString() => 'BirthdayNote($authorName: $words)';
}

/// A card as the birthday person receives it (`birthday_cards()`): sent,
/// with its notes oldest first, less any from someone they blocked
/// (Builds 14). It keeps the group's name as it was (Builds 19).
@immutable
class BirthdayCard {
  const BirthdayCard({
    required this.planId,
    required this.groupId,
    required this.groupName,
    required this.birthday,
    required this.notes,
    this.groupPhotoPath,
    this.openedAt,
  });

  final String planId;
  final String groupId;
  final String groupName;

  /// The group's photo, for the envelope's seal (`GroupMark`), or null
  /// while the letter tile stands in.
  final String? groupPhotoPath;

  /// The birthday it was for.
  final CalendarDay birthday;

  final List<BirthdayNote> notes;

  /// When they first opened it, or null.
  final DateTime? openedAt;

  bool get opened => openedAt != null;

  @override
  bool operator ==(Object other) =>
      other is BirthdayCard &&
      other.planId == planId &&
      other.groupId == groupId &&
      other.groupName == groupName &&
      other.groupPhotoPath == groupPhotoPath &&
      other.birthday == birthday &&
      listEquals(other.notes, notes) &&
      other.openedAt == openedAt;

  @override
  int get hashCode => Object.hash(
    planId,
    groupId,
    groupName,
    groupPhotoPath,
    birthday,
    Object.hashAll(notes),
    openedAt,
  );

  @override
  String toString() =>
      'BirthdayCard($planId, $groupName, ${notes.length} notes)';
}

/// A face on a Home card: someone who signed (V2BdayHomeLast).
typedef BirthdayFace = ({String id, String name});

/// One birthday card on Home, above Coming up (`homeBirthdays`), soonest
/// first. Which one shows is the server's to say (Builds 7, 16 and 18).
@immutable
sealed class HomeBirthday {
  const HomeBirthday();
}

/// A friend's plan is open (V2BdayHome): from its opening until the day,
/// except the day before for someone who hasn't signed. Part B's.
final class HeadsUp extends HomeBirthday {
  const HeadsUp(this.plan);

  final BirthdayPlan plan;

  @override
  bool operator ==(Object other) => other is HeadsUp && other.plan == plan;

  @override
  int get hashCode => plan.hashCode;
}

/// The day before, for someone who hasn't signed (V2BdayHomeLast), with
/// the faces of those who have. Part B's.
final class LastCall extends HomeBirthday {
  const LastCall(this.plan, {required this.signers});

  final BirthdayPlan plan;
  final List<BirthdayFace> signers;

  @override
  bool operator ==(Object other) =>
      other is LastCall &&
      other.plan == plan &&
      listEquals(other.signers, signers);

  @override
  int get hashCode => Object.hash(plan, Object.hashAll(signers));
}

/// A friend's birthday is today (V2BdayHomeToday). Part B's.
final class FriendToday extends HomeBirthday {
  const FriendToday(this.plan);

  final BirthdayPlan plan;

  @override
  bool operator ==(Object other) => other is FriendToday && other.plan == plan;

  @override
  int get hashCode => plan.hashCode;
}

/// Your birthday is today and a card came (V2BdayHomeDay): one per group.
/// Part E's.
final class YourCard extends HomeBirthday {
  const YourCard(this.card);

  final BirthdayCard card;

  @override
  bool operator ==(Object other) => other is YourCard && other.card == card;

  @override
  int get hashCode => card.hashCode;
}
