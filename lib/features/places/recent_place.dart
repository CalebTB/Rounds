import 'package:flutter/foundation.dart';

/// A place the group has used on an event: what was typed as its name, its
/// address, or both, and when the newest event with it was made.
///
/// Two events are at the same place when both the name and the address
/// read the same, whatever their capitals ([key]).
@immutable
class RecentPlace {
  const RecentPlace({this.name, this.address, required this.usedAt})
    : assert(name != null || address != null, 'A name or an address');

  /// A row of the phone's own copy, or null for one that can't be read.
  static RecentPlace? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final name = json['name'];
    final address = json['address'];
    final usedAt = DateTime.tryParse('${json['used_at']}');
    if (name is! String? || address is! String? || usedAt == null) return null;
    if (name == null && address == null) return null;
    return RecentPlace(name: name, address: address, usedAt: usedAt);
  }

  final String? name;
  final String? address;

  /// When the newest event at this place was made.
  final DateTime usedAt;

  /// The row's first line: the name, or the address of a place with none.
  String get title => name ?? address!;

  /// The row's second line: the address of a place with a name.
  String? get detail => name == null ? null : address;

  /// What tells this place from every other.
  String get key => '${name ?? ''}\n${address ?? ''}'.toLowerCase();

  /// Whether a word of the name or of the address starts with [typed],
  /// whatever its capitals: "river" and "park" both find Riverside Park,
  /// and "maple" finds the place on Maple Street.
  bool matches(String typed) {
    final words = typed.trim().toLowerCase();
    if (words.isEmpty) return true;
    for (final line in [name, address]) {
      final text = line?.toLowerCase();
      if (text == null) continue;
      if (text.startsWith(words) || text.contains(' $words')) return true;
    }
    return false;
  }

  Map<String, dynamic> toJson() => {
    'name': ?name,
    'address': ?address,
    'used_at': usedAt.toUtc().toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      other is RecentPlace &&
      other.name == name &&
      other.address == address &&
      other.usedAt == usedAt;

  @override
  int get hashCode => Object.hash(name, address, usedAt);

  @override
  String toString() => 'RecentPlace($name, $address, $usedAt)';
}

/// One of each place among [newestFirst], the newest use of each, in the
/// order given.
List<RecentPlace> onePerPlace(Iterable<RecentPlace> newestFirst) {
  final seen = <String>{};
  return [
    for (final place in newestFirst)
      if (seen.add(place.key)) place,
  ];
}
