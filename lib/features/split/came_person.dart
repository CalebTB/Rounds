import 'package:flutter/foundation.dart';

/// Someone who came to an event, as Split the cost lists them: the host,
/// whatever they answered, or someone with an account who was Going when
/// its day ended, a member or a guest who claimed an account (Decided 4).
@immutable
class CamePerson {
  const CamePerson({
    required this.id,
    required this.name,
    required this.isHost,
  });

  final String id;

  /// Their name as their profile has it.
  final String name;

  /// Whether they host the event: the one who paid when it is split.
  final bool isHost;

  @override
  bool operator ==(Object other) =>
      other is CamePerson &&
      other.id == id &&
      other.name == name &&
      other.isHost == isHost;

  @override
  int get hashCode => Object.hash(id, name, isHost);

  @override
  String toString() => 'CamePerson($id, $name${isHost ? ', host' : ''})';
}
