// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get topBarCancel => 'Cancel';

  @override
  String topBarBack(String screen) {
    return 'Back to $screen';
  }

  @override
  String get sheetClose => 'Close';

  @override
  String get toastUndo => 'Undo';

  @override
  String get toastRetry => 'Retry';

  @override
  String get loadingLabel => 'Loading';

  @override
  String get errorStateTryAgain => 'Try again';

  @override
  String get errorStateTryingAgain => 'Trying again';

  @override
  String get errorStateRetry => 'Retry';

  @override
  String get offlineBannerTitle => 'You’re offline';

  @override
  String get offlineBannerBackOnline => 'Back online';

  @override
  String offlineBannerSavedAt(String time) {
    return 'Showing what was saved at $time.';
  }

  @override
  String offlineBannerSavedAtShort(String time) {
    return 'Saved at $time';
  }

  @override
  String avatarStackMore(int count) {
    return '+$count';
  }

  @override
  String get tabHome => 'Home';

  @override
  String get tabEvents => 'Events';

  @override
  String get tabCrew => 'Crew';

  @override
  String get homeEmptyTitle => 'Nothing here yet';

  @override
  String get homeEmptyMessage =>
      'Your group and its next event will show up here.';

  @override
  String get eventsEmptyTitle => 'No events yet';

  @override
  String get eventsEmptyMessage =>
      'Events you’re invited to will show up here.';

  @override
  String get crewEmptyTitle => 'No crew yet';

  @override
  String get crewEmptyMessage =>
      'Your group and everyone in it will show up here.';

  @override
  String get signInAsTitle => 'Sign in as';

  @override
  String get signInAsNote =>
      'Test people for building and testing. Friends never see this list.';

  @override
  String signInAsFailed(String name) {
    return 'Couldn’t sign in as $name. Check that Supabase is running.';
  }

  @override
  String get accountSheetTitle => 'Sign out?';

  @override
  String get accountSheetNote =>
      'Nothing is deleted. You’ll go back to the Sign in as list.';

  @override
  String get accountSignOut => 'Sign out';

  @override
  String get accountButtonHint => 'Opens sign out';

  @override
  String get accountCancel => 'Cancel';

  @override
  String get accountSignOutFailed =>
      'Couldn’t sign out. You’re still signed in.';
}
