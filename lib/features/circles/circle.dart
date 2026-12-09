import 'package:flutter/foundation.dart';

/// A smaller set of people inside one group (Sprint 16.5). Only the people
/// in it see it or its events; [creatorId] edits it.
@immutable
class Circle {
  const Circle({
    required this.id,
    required this.name,
    required this.creatorId,
    required this.memberIds,
  });

  final String id;
  final String name;

  /// Who started it, or took it over when they left the group: the only
  /// person who sees Edit.
  final String creatorId;

  /// Everyone in it, the creator included, oldest added first.
  final List<String> memberIds;

  int get memberCount => memberIds.length;

  bool isCreator(String? personId) => personId == creatorId;

  @override
  bool operator ==(Object other) =>
      other is Circle &&
      other.id == id &&
      other.name == name &&
      other.creatorId == creatorId &&
      listEquals(other.memberIds, memberIds);

  @override
  int get hashCode =>
      Object.hash(id, name, creatorId, Object.hashAll(memberIds));
}
