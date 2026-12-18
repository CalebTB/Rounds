import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../../l10n/generated/app_localizations.dart';
import 'tour_anchor.dart';

/// Reads a provider, as the screen a stop sits on reads it: a
/// `ProviderContainer`'s or a `WidgetRef`'s `read`.
typedef TourRead = T Function<T>(ProviderListenable<T> provider);

/// One stop of the tour: one real control, a title and a line (tour-1,
/// Builds 9). Every stop is an entry in `tourStops`, in order.
@immutable
class TourStop {
  const TourStop({
    required this.id,
    required this.feature,
    required this.tab,
    required this.anchor,
    required this.title,
    required this.line,
    required this.showsWhen,
    required this.since,
    this.onlyOn,
  });

  /// A short name for the stop, unique in the list, such as `bell`.
  final String id;

  /// The feature the control belongs to, as `docs/tour-pick.md` names it.
  final String feature;

  /// The path of the tab the control is on, one of `appTabs`' paths
  /// (`AppRoutes.home`, `AppRoutes.events`, ...). The tour switches to it.
  final String tab;

  /// The control, wrapped once in `lib/` by a `TourAnchor`.
  final TourAnchorId anchor;

  /// The tip's title, the app's own name for the thing. At most
  /// [TourLimits.title] characters.
  final String Function(AppLocalizations strings) title;

  /// What you can do there, in one line. At most [TourLimits.line]
  /// characters.
  final String Function(AppLocalizations strings) line;

  /// Whether the stop shows for this person and group now, read from the
  /// providers its screen already reads. Asked when the tour starts, to
  /// count the dots.
  final bool Function(TourRead read) showsWhen;

  /// The app version the stop arrived in, such as `1.6.0`.
  final String since;

  /// The one kind of phone the stop shows on, or null for both.
  final TargetPlatform? onlyOn;
}

/// The tour's limits (tour-1, Done when 15 and 16): no audience gets more
/// than [stops] stops, and every title and line fits.
abstract final class TourLimits {
  static const stops = 9;
  static const title = 30;
  static const line = 90;
}

/// Every way [stops] break [TourLimits], in words; empty when none does.
/// The list's own test and `TourRunner` assert it is empty.
List<String> overLimits(List<TourStop> stops, AppLocalizations strings) => [
  if (stops.length > TourLimits.stops)
    '${stops.length} stops, more than ${TourLimits.stops}',
  for (final stop in stops) ...[
    if (stop.title(strings).length > TourLimits.title)
      '${stop.id}: title over ${TourLimits.title} characters',
    if (stop.line(strings).length > TourLimits.line)
      '${stop.id}: line over ${TourLimits.line} characters',
  ],
];
