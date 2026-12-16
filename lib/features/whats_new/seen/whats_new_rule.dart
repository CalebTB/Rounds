import 'package:flutter/foundation.dart';

import '../../../core/launch/app_version.dart';

/// What a start makes of What's new: whether its deck is due on this
/// open, and the version to remember as seen straight away, if any.
@immutable
class WhatsNewStart {
  const WhatsNewStart({required this.due, this.record});

  /// Not due, and nothing to remember.
  static const nothing = WhatsNewStart(due: false);

  /// Whether the deck is due once Home has arrived.
  final bool due;

  /// A version to remember as seen now: a new install's own.
  final String? record;

  @override
  bool operator ==(Object other) =>
      other is WhatsNewStart && other.due == due && other.record == record;

  @override
  int get hashCode => Object.hash(due, record);

  @override
  String toString() => 'WhatsNewStart(due: $due, record: $record)';
}

/// The rule (whats-new-1, Builds 2), as one pure function.
///
/// - [installed] is the version on the phone, without its build number,
///   so a new build of the same version is never anything new. Null when
///   it can't be read: nothing is due.
/// - On the phone's [firstOpen], a new install, nothing is due, and the
///   installed version is remembered as seen.
/// - Otherwise it is due only when the app has cards for exactly the
///   installed version ([cardsVersion]) and the installed version is
///   above the one remembered ([seen]). A phone that has opened Rounds
///   before with nothing remembered, anyone updating from 1.5, counts as
///   coming from before it (Decided 5). A fixes-only update is due like
///   any other, and someone who skipped versions gets only the newest.
WhatsNewStart whatsNewStart({
  required bool firstOpen,
  required AppVersion? installed,
  required String? seen,
  required String? cardsVersion,
}) {
  if (installed == null) return WhatsNewStart.nothing;
  if (firstOpen) return WhatsNewStart(due: false, record: '$installed');
  final cards = cardsVersion == null ? null : AppVersion.tryParse(cardsVersion);
  if (cards != installed) return WhatsNewStart.nothing;
  final remembered = seen == null ? null : AppVersion.tryParse(seen);
  if (remembered == null) return const WhatsNewStart(due: true);
  return WhatsNewStart(due: remembered.isBelow(installed));
}
