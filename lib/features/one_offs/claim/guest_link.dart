import 'package:flutter/foundation.dart';

/// Where a guest link's code leads, before anything is claimed.
enum GuestLinkStatus { live, ended, unknown }

/// What a guest link with a guest token is for, read before the app asks
/// the signed-in person whether to join (`GuestJoinQuestion`): the event's
/// name and host while the link works, and whether the token still holds a
/// guest nobody has claimed.
@immutable
class GuestLink {
  const GuestLink({
    required this.status,
    this.title,
    this.hostName,
    this.unclaimed = false,
  });

  /// The answer of the `guest` function's page read.
  factory GuestLink.fromJson(Map<String, dynamic> json) {
    final event = json['event'] as Map<String, dynamic>?;
    return GuestLink(
      status: switch (json['status']) {
        'live' => GuestLinkStatus.live,
        'ended' => GuestLinkStatus.ended,
        _ => GuestLinkStatus.unknown,
      },
      title: event?['title'] as String?,
      hostName: event?['host_first_name'] as String?,
      unclaimed: json['guest'] != null,
    );
  }

  final GuestLinkStatus status;

  /// Both null once the link has ended: the server names neither.
  final String? title;
  final String? hostName;

  /// Whether the token holds a guest of a live link that joining would make
  /// the person's own. False for one already claimed, or a bad token.
  final bool unclaimed;
}
