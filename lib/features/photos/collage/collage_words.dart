import '../../../core/clock/phone_time_zone.dart';
import '../../../core/config/app_config.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../events/event.dart';
import 'collage_drawing.dart';

/// The words on a collage of [event]'s photos (V2CollageGrid, "Bonfire
/// night" over "October 17, 2026").
extension CollageWordsOf on AppLocalizations {
  CollageWords collageWordsOf(Event event, PhoneTimeZone zone) {
    final day = event.start?.dayIn(zone);
    return CollageWords(
      title: event.title,
      day: day == null ? null : collageDay(day.toDateTime()),
      mark: AppConfig.wordmark,
    );
  }
}
