import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// Left side of a form or sheet top bar. Closes without saving.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get topBarCancel;

  /// Screen reader label of the back button on a pushed screen.
  ///
  /// In en, this message translates to:
  /// **'Back to {screen}'**
  String topBarBack(String screen);

  /// Screen reader label of the close button in a sheet's header.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get sheetClose;

  /// The action on a toast after something was hidden or removed.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get toastUndo;

  /// The action on a problem toast.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get toastRetry;

  /// What a screen reader says once while the circles loader shows.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loadingLabel;

  /// The button on a full-screen error state.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get errorStateTryAgain;

  /// The error state's button while the retry is loading.
  ///
  /// In en, this message translates to:
  /// **'Trying again'**
  String get errorStateTryingAgain;

  /// The small button on a section that didn't load.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get errorStateRetry;

  /// Title of the banner shown while the phone has no connection.
  ///
  /// In en, this message translates to:
  /// **'You’re offline'**
  String get offlineBannerTitle;

  /// The banner shown for a moment when the connection returns.
  ///
  /// In en, this message translates to:
  /// **'Back online'**
  String get offlineBannerBackOnline;

  /// Second line of the offline banner.
  ///
  /// In en, this message translates to:
  /// **'Showing what was saved at {time}.'**
  String offlineBannerSavedAt(String time);

  /// Right end of the one-line offline banner on a tab root.
  ///
  /// In en, this message translates to:
  /// **'Saved at {time}'**
  String offlineBannerSavedAtShort(String time);

  /// The last circle of an avatar stack, for the people not shown.
  ///
  /// In en, this message translates to:
  /// **'+{count}'**
  String avatarStackMore(int count);

  /// Tab bar label, and the tab's name. The tabs list in docs/names.json.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// Tab bar label, and the Events tab's large title.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get tabEvents;

  /// Tab bar label, and the Crew tab's large title.
  ///
  /// In en, this message translates to:
  /// **'Crew'**
  String get tabCrew;

  /// Home's empty state until Sprint 1 fills it.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get homeEmptyTitle;

  /// Home's empty state, under the title.
  ///
  /// In en, this message translates to:
  /// **'Your group and its next event will show up here.'**
  String get homeEmptyMessage;

  /// The Events tab's empty state until Sprint 2.
  ///
  /// In en, this message translates to:
  /// **'No events yet'**
  String get eventsEmptyTitle;

  /// The Events tab's empty state, under the title.
  ///
  /// In en, this message translates to:
  /// **'Events you’re invited to will show up here.'**
  String get eventsEmptyMessage;

  /// The Crew tab's empty state until Sprint 1.
  ///
  /// In en, this message translates to:
  /// **'No crew yet'**
  String get crewEmptyTitle;

  /// The Crew tab's empty state, under the title.
  ///
  /// In en, this message translates to:
  /// **'Your group and everyone in it will show up here.'**
  String get crewEmptyMessage;

  /// Development builds only: the large title of the test-person list.
  ///
  /// In en, this message translates to:
  /// **'Sign in as'**
  String get signInAsTitle;

  /// Development builds only: the line under the title.
  ///
  /// In en, this message translates to:
  /// **'Test people for building and testing. Friends never see this list.'**
  String get signInAsNote;

  /// Development builds only: the toast when signing in as a test person fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t sign in as {name}. Check that Supabase is running.'**
  String signInAsFailed(String name);

  /// Development builds only: the sheet from the avatar in the top bar, as on the Settings sign-out board.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get accountSheetTitle;

  /// Development builds only: the line under the sheet's title.
  ///
  /// In en, this message translates to:
  /// **'Nothing is deleted. You’ll go back to the Sign in as list.'**
  String get accountSheetNote;

  /// The button that signs out.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get accountSignOut;

  /// Development builds only: what tapping the top bar avatar does, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Opens sign out'**
  String get accountButtonHint;

  /// The button that closes the sign-out sheet without signing out.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get accountCancel;

  /// The toast when signing out fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t sign out. You’re still signed in.'**
  String get accountSignOutFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
