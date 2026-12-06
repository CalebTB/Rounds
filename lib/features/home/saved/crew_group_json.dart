import '../../crew/crew_group.dart';

/// Home's group as JSON, for the saved plans on the phone: its name, its
/// owner, its photo's path and its members, with their birthdays for
/// Coming up's.
///
/// Reading throws a [FormatException] or a [TypeError] for anything
/// [toJson] didn't write.
abstract final class CrewGroupJson {
  static Map<String, Object?> toJson(CrewGroup group) => {
    'id': group.id,
    'name': group.name,
    'owner_id': group.ownerId,
    'photo_path': group.photoPath,
    'members': [for (final member in group.members) _memberToJson(member)],
  };

  static CrewGroup fromJson(Map<String, dynamic> json) => CrewGroup(
    id: json['id'] as String,
    name: json['name'] as String,
    ownerId: json['owner_id'] as String,
    photoPath: json['photo_path'] as String?,
    members: [
      for (final member in json['members'] as List<dynamic>)
        _memberFromJson(member as Map<String, dynamic>),
    ],
  );

  static Map<String, Object?> _memberToJson(CrewMember member) => {
    'id': member.id,
    'first_name': member.firstName,
    'birth_month': member.birthMonth,
    'birth_day': member.birthDay,
    'role': member.role.name,
    'joined_at': member.joinedAt.toIso8601String(),
    'join_order': member.joinOrder,
  };

  static CrewMember _memberFromJson(Map<String, dynamic> json) => CrewMember(
    id: json['id'] as String,
    firstName: json['first_name'] as String,
    birthMonth: json['birth_month'] as int,
    birthDay: json['birth_day'] as int,
    role: CrewRole.values.byName(json['role'] as String),
    joinedAt: DateTime.parse(json['joined_at'] as String),
    joinOrder: json['join_order'] as int,
  );
}
