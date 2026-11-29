import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/foundation.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'generated/app_localizations.dart';
import 'generated/app_localizations_en.dart';

/// Where a phone in a language the app doesn't have lands: US English
/// (decision 22).
const Locale appFallbackLocale = Locale('en', 'US');

/// The locale the app runs in, from the phone's own list in its order of
/// preference: the first in a language the app has, region and all, so
/// dates follow the phone's region with English words (decision 22): "9
/// Mar" on a UK phone, "Mar 9" on a US one. A phone with none of the app's
/// languages gets [appFallbackLocale].
///
/// Give it to `MaterialApp.localeListResolutionCallback`.
Locale appLocaleFor(List<Locale>? phoneLocales) {
  for (final locale in phoneLocales ?? const <Locale>[]) {
    if (AppLocalizations.delegate.isSupported(locale)) {
      // The script ("Latn") says nothing about date order; intl's formats
      // are keyed by language and region.
      return Locale(locale.languageCode, locale.countryCode);
    }
  }
  return appFallbackLocale;
}

/// The strings, formatting their dates in the whole locale, region
/// included.
///
/// gen-l10n's own delegate makes the English strings for the language
/// alone ("en"), so every `DateTime` in the strings file would come out in
/// US order on every English phone. This one makes the same strings with
/// the region kept ("en_GB"), so `crewBirthday` and `inviteWorksUntil`,
/// and every later date in the file, follow the phone (decision 22).
class AppStringsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const AppStringsDelegate();

  @override
  bool isSupported(Locale locale) =>
      AppLocalizations.delegate.isSupported(locale);

  @override
  Future<AppLocalizations> load(Locale locale) {
    final formats = Locale(locale.languageCode, locale.countryCode);
    // English is the app's one language, so it is the one to make.
    return SynchronousFuture<AppLocalizations>(
      AppLocalizationsEn(formats.toString()),
    );
  }

  @override
  bool shouldReload(AppStringsDelegate old) => false;
}

/// Every delegate the app's widgets read their words and formats from:
/// the strings file, then Flutter's own for Material, Cupertino and the
/// widgets layer.
///
/// Listed here, not taken from `AppLocalizations.localizationsDelegates`:
/// that list names gen-l10n's delegate and the ones Flutter moved into
/// material_ui and cupertino_ui.
const List<LocalizationsDelegate<Object>> appLocalizationsDelegates = [
  AppStringsDelegate(),
  GlobalMaterialLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
];
