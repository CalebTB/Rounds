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

  /// Screen reader label of the bare back chevron on a setup step, when the screen it returns to has no name.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get topBarBackAlone;

  /// Screen reader label of the step dots in a setup step's top bar.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String stepDotsLabel(int step, int total);

  /// The small Copy button, at rest (Motion 12 · Copy invite link).
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyButtonCopy;

  /// The Copy button for a moment after it copied (Motion 12 · Copy invite link). Also what a screen reader hears.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copyButtonCopied;

  /// What a screen reader says once while a pull down to refresh runs, as the circles gather and breathe above the list. Motion 13 · Pull to refresh labels the mark this, where the Loading README says Loading; the motion board wins (Sprint 1 note).
  ///
  /// In en, this message translates to:
  /// **'Refreshing'**
  String get refreshingLabel;

  /// The toast when a pull down to refresh fails. What was on screen stays (Sprint 1 note, approved wording).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t refresh. Check your connection and pull again.'**
  String get refreshFailed;

  /// iPhone only: the button that closes the month wheel.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get monthPickerDone;

  /// Error state while finding out whether the signed-in person has a profile and a group, when that fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your account'**
  String get setupFailedTitle;

  /// The error state's line under setupFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again. Nothing has been lost.'**
  String get setupFailedMessage;

  /// The Your profile screen's name, for the back button on Join or start a group: "Back to Your profile".
  ///
  /// In en, this message translates to:
  /// **'Your profile'**
  String get profileName;

  /// Your profile: the title-1 heading (MvpProfile).
  ///
  /// In en, this message translates to:
  /// **'What should friends call you?'**
  String get profileTitle;

  /// Your profile: the line under the heading.
  ///
  /// In en, this message translates to:
  /// **'This is what shows up on invites and in the group.'**
  String get profileNote;

  /// Your profile: the first name field's label.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get profileFirstNameLabel;

  /// Your profile: the overline above the month, day and year fields. Shown in upper case.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get profileBirthdayHeading;

  /// Your profile: the month field's label. It opens a list of the twelve months.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get profileMonthLabel;

  /// Your profile: the day field's label, typed on the number pad.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get profileDayLabel;

  /// Your profile: the optional year field's label, typed on the number pad.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get profileYearLabel;

  /// Your profile: the footnote under the birthday fields.
  ///
  /// In en, this message translates to:
  /// **'The year is optional. Leave it off and your age stays private.'**
  String get profileYearNote;

  /// Your profile: the main button. Saves the profile and opens Join or start a group.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get profileContinue;

  /// Your profile: the main button while the profile saves.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get profileSaving;

  /// Your profile: the error under an empty first name.
  ///
  /// In en, this message translates to:
  /// **'Add your first name so friends know it’s you.'**
  String get profileFirstNameMissing;

  /// Your profile: the error under a first name that is too long. The number comes from app_config.
  ///
  /// In en, this message translates to:
  /// **'Keep it to {max} characters.'**
  String profileFirstNameTooLong(int max);

  /// Your profile: the error when the server refuses the first name (nothing visible, or a text-direction control).
  ///
  /// In en, this message translates to:
  /// **'That name can’t be shown. Use letters, numbers or emoji.'**
  String get profileFirstNameRefused;

  /// Your profile: the error under an empty month.
  ///
  /// In en, this message translates to:
  /// **'Pick the month of your birthday.'**
  String get profileMonthMissing;

  /// Your profile: the error under an empty day.
  ///
  /// In en, this message translates to:
  /// **'Add the day of your birthday.'**
  String get profileDayMissing;

  /// Your profile: the error under a day that can never be right: 0 or 00, or more than 31. days is the picked month's last day (29 for February), or 31 before a month is picked. A day past a picked month's end uses profileDayNotInMonth. Proposed wording, waiting on Caleb.
  ///
  /// In en, this message translates to:
  /// **'Use a day from 1 to {days}.'**
  String profileDayNotValid(int days);

  /// Your profile: the error under a day the month doesn't have, such as April 31.
  ///
  /// In en, this message translates to:
  /// **'{month} only has {days} days.'**
  String profileDayNotInMonth(String month, int days);

  /// Your profile: the error under February 29 with a year that isn't a leap year.
  ///
  /// In en, this message translates to:
  /// **'{year} isn’t a leap year, so February ends on the 28th.'**
  String profileDayNotInYear(int year);

  /// Your profile: the error under a year that can't be a birth year.
  ///
  /// In en, this message translates to:
  /// **'Use a year from {earliest} to {latest}, or leave it off.'**
  String profileYearNotPlausible(int earliest, int latest);

  /// Your profile: the problem toast when saving fails for any reason but the name.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your profile. Check your connection and try again.'**
  String get profileSaveFailed;

  /// Join or start a group: the title-1 heading (MvpGroup).
  ///
  /// In en, this message translates to:
  /// **'Last step: find your crew'**
  String get joinTitle;

  /// Join or start a group: the line under the heading.
  ///
  /// In en, this message translates to:
  /// **'Join the group a friend already made, or start your own.'**
  String get joinNote;

  /// Join or start a group: the first card's heading.
  ///
  /// In en, this message translates to:
  /// **'Join a group'**
  String get joinCardTitle;

  /// Join or start a group: the first card's line. Replaces the board's link and QR line (Sprint 1 note, approved wording).
  ///
  /// In en, this message translates to:
  /// **'Type the code a friend sent you.'**
  String get joinCardNote;

  /// Join or start a group: the code field's label. The board's "Invite link or code" loses "link" until invite links come.
  ///
  /// In en, this message translates to:
  /// **'Invite code'**
  String get joinCodeLabel;

  /// Join or start a group: the second card's heading.
  ///
  /// In en, this message translates to:
  /// **'Start a new group'**
  String get joinStartTitle;

  /// Join or start a group: the second card's line.
  ///
  /// In en, this message translates to:
  /// **'Name it, then invite your friends.'**
  String get joinStartNote;

  /// Join or start a group: the group name field's label.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get joinGroupNameLabel;

  /// Join or start a group: the main button, disabled, while both fields are empty.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get joinContinue;

  /// Join or start a group: the main button once a code is typed (MvpGroupBadCode).
  ///
  /// In en, this message translates to:
  /// **'Join group'**
  String get joinJoinGroup;

  /// Join or start a group: the main button while it joins.
  ///
  /// In en, this message translates to:
  /// **'Joining'**
  String get joinJoining;

  /// Join or start a group: the main button once a group name is typed (MvpGroupNew).
  ///
  /// In en, this message translates to:
  /// **'Create {groupName}'**
  String joinCreateGroup(String groupName);

  /// Join or start a group: the main button while the group is made.
  ///
  /// In en, this message translates to:
  /// **'Creating {groupName}'**
  String joinCreating(String groupName);

  /// Join or start a group: the error under a code no invite has (MvpGroupBadCode).
  ///
  /// In en, this message translates to:
  /// **'That code didn’t work. Check it with whoever sent it.'**
  String get joinCodeNotFound;

  /// Join or start a group: the error under a code that has expired or was replaced (Sprint 1 note, approved wording).
  ///
  /// In en, this message translates to:
  /// **'That code has expired. Ask for a new one.'**
  String get joinCodeExpired;

  /// Join or start a group: the error under the code when the person is already in a group (one group per person).
  ///
  /// In en, this message translates to:
  /// **'You’re already in another group, so you can’t join this one.'**
  String get joinAlreadyInGroup;

  /// Join or start a group: the error under the group name when the person is already in a group.
  ///
  /// In en, this message translates to:
  /// **'You’re already in a group, so you can’t start another.'**
  String get joinStartAlreadyInGroup;

  /// Join or start a group: the error when the person's profile isn't saved yet.
  ///
  /// In en, this message translates to:
  /// **'Save your profile first, then try again.'**
  String get joinNoProfile;

  /// Join or start a group: the problem toast when joining fails for any reason the screen can't name (CrewProblem.unreachable), no connection included. The person is not in the group. Proposed wording, waiting on Caleb.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t join the group. Check your connection and try again.'**
  String get joinJoinFailed;

  /// Join or start a group: the problem toast when starting a group fails for any reason the screen can't name (CrewProblem.unreachable), no connection included. No group was made. Proposed wording, waiting on Caleb.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t create {groupName}. Check your connection and try again.'**
  String joinStartFailed(String groupName);

  /// Join or start a group: the error under a group name that is too long. The number comes from app_config.
  ///
  /// In en, this message translates to:
  /// **'Keep it to {max} characters.'**
  String joinGroupNameTooLong(int max);

  /// Join or start a group: the error when the server refuses the group name.
  ///
  /// In en, this message translates to:
  /// **'That name can’t be shown. Use letters, numbers or emoji.'**
  String get joinGroupNameRefused;

  /// Crew tab: the heading over the member list.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get crewMembersHeading;

  /// Crew tab: the line under the group's name on its card.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Just you so far} other{{count} members}}'**
  String crewMemberCount(int count);

  /// Crew tab: the coral button on the group card. Opens Invite to group.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get crewInvite;

  /// Crew tab: your own row's name, first in the list.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get crewYou;

  /// Crew tab: the tag on the owner's row.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get crewOwner;

  /// Crew tab: a member's second line. The month and day in English, in the order of the phone's region (decision 22): Mar 9 in the US, 9 Mar in the UK. Never the year.
  ///
  /// In en, this message translates to:
  /// **'Birthday {date}'**
  String crewBirthday(DateTime date);

  /// Crew tab, just you: the empty state's heading (MvpCrewSolo).
  ///
  /// In en, this message translates to:
  /// **'Your crew shows up here'**
  String get crewSoloTitle;

  /// Crew tab, just you: the empty state's line.
  ///
  /// In en, this message translates to:
  /// **'Invite friends to see their birthdays and settle up in one tap.'**
  String get crewSoloMessage;

  /// Crew tab, just you: the empty state's button. Opens Invite to group.
  ///
  /// In en, this message translates to:
  /// **'Invite friends'**
  String get crewSoloAction;

  /// Crew tab: the error state when the first load fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your crew'**
  String get crewLoadFailedTitle;

  /// Crew tab: the error state's line.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again. Nothing has been lost.'**
  String get crewLoadFailedMessage;

  /// Invite to group: the title-1 heading.
  ///
  /// In en, this message translates to:
  /// **'Invite friends'**
  String get inviteTitle;

  /// Invite to group: the line under the heading (Sprint 1 note, approved wording).
  ///
  /// In en, this message translates to:
  /// **'Anyone with the code joins {groupName}.'**
  String inviteNote(String groupName);

  /// Invite to group: the code row's label.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get inviteCodeLabel;

  /// Invite to group: what a screen reader hears for the Copy button.
  ///
  /// In en, this message translates to:
  /// **'Copy the code'**
  String get inviteCopyCodeLabel;

  /// Invite to group: the main button. Opens the phone's share sheet.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get inviteShare;

  /// Invite to group: the footnote with the day the code stops working, from its expiry, in the phone's time zone (decision 3), in English in the order of the phone's region (decision 22): Sat, Dec 5 in the US, Sat 5 Dec in the UK.
  ///
  /// In en, this message translates to:
  /// **'Works until {date}.'**
  String inviteWorksUntil(DateTime date);

  /// Invite to group: the message the share sheet opens with (Sprint 1 note, approved wording). The app name comes from the app config.
  ///
  /// In en, this message translates to:
  /// **'Join {groupName} on {appName} with the code {code}.'**
  String inviteShareMessage(String groupName, String appName, String code);

  /// Invite to group: the error state when the code can't be loaded or made.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t get an invite code'**
  String get inviteLoadFailedTitle;

  /// Invite to group: the error state's line.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get inviteLoadFailedMessage;

  /// Invite to group: the problem toast when the share sheet won't open.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the share sheet. Copy the code instead.'**
  String get inviteShareFailed;

  /// Home, new group: the overline on the group card. Shown in upper case.
  ///
  /// In en, this message translates to:
  /// **'Your group'**
  String get homeNewYourGroup;

  /// Home, new group, just you: the line under the group's name.
  ///
  /// In en, this message translates to:
  /// **'Just you so far'**
  String get homeNewJustYou;

  /// Home, new group, friends in: the line beside the avatar stack on the group card, and the stack's screen reader label.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 friend joined} other{{count} friends joined}}'**
  String homeNewFriendsJoined(int count);

  /// Home, new group: the heading over the two steps.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get homeNewGetStarted;

  /// Home, new group: step 1's title.
  ///
  /// In en, this message translates to:
  /// **'Invite friends'**
  String get homeNewInviteTitle;

  /// Home, new group, just you: step 1's line (Sprint 1 note, approved wording).
  ///
  /// In en, this message translates to:
  /// **'Send them the group code.'**
  String get homeNewInviteNote;

  /// Home, new group, friends in: what a screen reader hears for step 1's mint check.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get homeNewInviteDone;

  /// Home, new group, just you: step 1's coral button. Opens Invite to group on the Crew tab.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get homeNewInvite;

  /// Home, new group, friends in: step 1's button once it is ticked.
  ///
  /// In en, this message translates to:
  /// **'Invite more'**
  String get homeNewInviteMore;

  /// Home, new group: step 1's line once one friend has joined.
  ///
  /// In en, this message translates to:
  /// **'{name} is in.'**
  String homeNewJoinedOne(String name);

  /// Home, new group: step 1's line once two friends have joined.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second} are in.'**
  String homeNewJoinedTwo(String first, String second);

  /// Home, new group: step 1's line once three friends have joined (MvpHomeNewJoined).
  ///
  /// In en, this message translates to:
  /// **'{first}, {second} and {third} are in.'**
  String homeNewJoinedThree(String first, String second, String third);

  /// Home, new group: step 1's line once four or more friends have joined; count is the friends not named.
  ///
  /// In en, this message translates to:
  /// **'{first}, {second}, {third} and {count} more are in.'**
  String homeNewJoinedMore(
    String first,
    String second,
    String third,
    int count,
  );

  /// Home, new group: step 2's title.
  ///
  /// In en, this message translates to:
  /// **'Start an event'**
  String get homeNewEventTitle;

  /// Home, new group: step 2's line.
  ///
  /// In en, this message translates to:
  /// **'Pick a day and tell the crew.'**
  String get homeNewEventNote;

  /// Home, new group: step 2's button. Shown but disabled until Create event comes in Sprint 2 (decision 8).
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get homeNewStart;

  /// Home, new group, just you: the footnote under the steps.
  ///
  /// In en, this message translates to:
  /// **'Plans, birthdays and who owes who show up here once your crew is in.'**
  String get homeNewFootnoteSolo;

  /// Home, new group, friends in: the footnote under the steps.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned yet. The first event shows up here.'**
  String get homeNewFootnoteJoined;

  /// Home: the toast on the first Home after starting or joining a group (Motion 23).
  ///
  /// In en, this message translates to:
  /// **'You’re in {groupName}'**
  String homeNewYoureIn(String groupName);

  /// Home: the error state when the first load fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your group'**
  String get homeLoadFailedTitle;

  /// Home: the error state's line (MvpHomeError's line).
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again. Nothing has been lost.'**
  String get homeLoadFailedMessage;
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
