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
  String get eventsEmptyTitle => 'No plans yet';

  @override
  String eventsEmptyMessage(String groupName) {
    return 'Start something and everyone in $groupName gets the invite.';
  }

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

  @override
  String get topBarBackAlone => 'Back';

  @override
  String stepDotsLabel(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get copyButtonCopy => 'Copy';

  @override
  String get copyButtonCopied => 'Copied';

  @override
  String get refreshingLabel => 'Refreshing';

  @override
  String get refreshFailed =>
      'Couldn’t refresh. Check your connection and pull again.';

  @override
  String get monthPickerDone => 'Done';

  @override
  String get wheelPreviousField => 'Previous field';

  @override
  String get wheelNextField => 'Next field';

  @override
  String get wheelMonthLabel => 'Month';

  @override
  String get wheelDayLabel => 'Day';

  @override
  String get wheelYearLabel => 'Year';

  @override
  String get wheelNoYear => 'No year';

  @override
  String get wheelHourLabel => 'Hour';

  @override
  String get wheelMinuteLabel => 'Minute';

  @override
  String get wheelPeriodLabel => 'AM or PM';

  @override
  String get setupFailedTitle => 'Couldn’t load your account';

  @override
  String get setupFailedMessage =>
      'Check your connection and try again. Nothing has been lost.';

  @override
  String get profileName => 'Your profile';

  @override
  String get profileTitle => 'What should friends call you?';

  @override
  String get profileNote =>
      'This is what shows up on invites and in the group.';

  @override
  String get profileFirstNameLabel => 'First name';

  @override
  String get profileBirthdayHeading => 'Birthday';

  @override
  String get profileMonthLabel => 'Month';

  @override
  String get profileDayLabel => 'Day';

  @override
  String get profileYearLabel => 'Year';

  @override
  String get profileYearNote =>
      'The year is optional. Leave it off and your age stays private.';

  @override
  String get profileContinue => 'Continue';

  @override
  String get profileSaving => 'Saving';

  @override
  String get profileFirstNameMissing =>
      'Add your first name so friends know it’s you.';

  @override
  String profileFirstNameTooLong(int max) {
    return 'Keep it to $max characters.';
  }

  @override
  String get profileFirstNameRefused =>
      'That name can’t be shown. Use letters, numbers or emoji.';

  @override
  String get profileMonthMissing => 'Pick the month of your birthday.';

  @override
  String get profileDayMissing => 'Add the day of your birthday.';

  @override
  String profileDayNotValid(int days) {
    return 'Use a day from 1 to $days.';
  }

  @override
  String profileDayNotInMonth(String month, int days) {
    return '$month only has $days days.';
  }

  @override
  String profileDayNotInYear(int year) {
    return '$year isn’t a leap year, so February ends on the 28th.';
  }

  @override
  String profileYearNotPlausible(int earliest, int latest) {
    return 'Use a year from $earliest to $latest, or leave it off.';
  }

  @override
  String get profileSaveFailed =>
      'Couldn’t save your profile. Check your connection and try again.';

  @override
  String get joinTitle => 'Last step: find your crew';

  @override
  String get joinNote =>
      'Join the group a friend already made, or start your own.';

  @override
  String get joinCardTitle => 'Join a group';

  @override
  String get joinCardNote => 'Type the code a friend sent you.';

  @override
  String get joinCodeLabel => 'Invite code';

  @override
  String get joinStartTitle => 'Start a new group';

  @override
  String get joinStartNote => 'Name it, then invite your friends.';

  @override
  String get joinGroupNameLabel => 'Group name';

  @override
  String get joinContinue => 'Continue';

  @override
  String get joinJoinGroup => 'Join group';

  @override
  String get joinJoining => 'Joining';

  @override
  String joinCreateGroup(String groupName) {
    return 'Create $groupName';
  }

  @override
  String joinCreating(String groupName) {
    return 'Creating $groupName';
  }

  @override
  String get joinCodeNotFound =>
      'That code didn’t work. Check it with whoever sent it.';

  @override
  String get joinCodeExpired => 'That code has expired. Ask for a new one.';

  @override
  String get joinAlreadyInGroup =>
      'You’re already in another group, so you can’t join this one.';

  @override
  String get joinStartAlreadyInGroup =>
      'You’re already in a group, so you can’t start another.';

  @override
  String get joinNoProfile => 'Save your profile first, then try again.';

  @override
  String get joinJoinFailed =>
      'Couldn’t join the group. Check your connection and try again.';

  @override
  String joinStartFailed(String groupName) {
    return 'Couldn’t create $groupName. Check your connection and try again.';
  }

  @override
  String joinGroupNameTooLong(int max) {
    return 'Keep it to $max characters.';
  }

  @override
  String get joinGroupNameRefused =>
      'That name can’t be shown. Use letters, numbers or emoji.';

  @override
  String get crewMembersHeading => 'Members';

  @override
  String crewMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: 'Just you so far',
    );
    return '$_temp0';
  }

  @override
  String get crewInvite => 'Invite';

  @override
  String get crewYou => 'You';

  @override
  String get crewOwner => 'Owner';

  @override
  String crewBirthday(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Birthday $dateString';
  }

  @override
  String get crewSoloTitle => 'Your crew shows up here';

  @override
  String get crewSoloMessage =>
      'Invite friends to see their birthdays and settle up in one tap.';

  @override
  String get crewSoloAction => 'Invite friends';

  @override
  String get crewLoadFailedTitle => 'Couldn’t load your crew';

  @override
  String get crewLoadFailedMessage =>
      'Check your connection and try again. Nothing has been lost.';

  @override
  String get inviteTitle => 'Invite friends';

  @override
  String inviteNote(String groupName) {
    return 'Anyone with the code joins $groupName.';
  }

  @override
  String get inviteCodeLabel => 'Code';

  @override
  String get inviteCopyCodeLabel => 'Copy the code';

  @override
  String get inviteShare => 'Share';

  @override
  String inviteWorksUntil(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Works until $dateString.';
  }

  @override
  String inviteShareMessage(String groupName, String appName, String code) {
    return 'Join $groupName on $appName with the code $code.';
  }

  @override
  String get inviteLoadFailedTitle => 'Couldn’t get an invite code';

  @override
  String get inviteLoadFailedMessage => 'Check your connection and try again.';

  @override
  String get inviteShareFailed =>
      'Couldn’t open the share sheet. Copy the code instead.';

  @override
  String get homeNewYourGroup => 'Your group';

  @override
  String get homeNewJustYou => 'Just you so far';

  @override
  String homeNewFriendsJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count friends joined',
      one: '1 friend joined',
    );
    return '$_temp0';
  }

  @override
  String get homeNewGetStarted => 'Get started';

  @override
  String get homeNewInviteTitle => 'Invite friends';

  @override
  String get homeNewInviteNote => 'Send them the group code.';

  @override
  String get homeNewInviteDone => 'Done';

  @override
  String get homeNewInvite => 'Invite';

  @override
  String get homeNewInviteMore => 'Invite more';

  @override
  String homeNewJoinedOne(String name) {
    return '$name is in.';
  }

  @override
  String homeNewJoinedTwo(String first, String second) {
    return '$first and $second are in.';
  }

  @override
  String homeNewJoinedThree(String first, String second, String third) {
    return '$first, $second and $third are in.';
  }

  @override
  String homeNewJoinedMore(
    String first,
    String second,
    String third,
    int count,
  ) {
    return '$first, $second, $third and $count more are in.';
  }

  @override
  String get homeNewEventTitle => 'Start an event';

  @override
  String get homeNewEventNote => 'Pick a day and tell the crew.';

  @override
  String get homeNewStart => 'Start';

  @override
  String get homeNewFootnoteSolo =>
      'Plans, birthdays and who owes who show up here once your crew is in.';

  @override
  String get homeNewFootnoteJoined =>
      'Nothing planned yet. The first event shows up here.';

  @override
  String homeNewYoureIn(String groupName) {
    return 'You’re in $groupName';
  }

  @override
  String get homeLoadFailedTitle => 'Couldn’t load your plans';

  @override
  String get homeLoadFailedMessage =>
      'Check your connection and try again. Nothing has been lost.';

  @override
  String get homeLoadingLabel => 'Loading your plans';

  @override
  String get homeUpNext => 'Up next';

  @override
  String get eventsNewEvent => 'New event';

  @override
  String get eventsStartEvent => 'Start an event';

  @override
  String get eventsThisWeek => 'This week';

  @override
  String eventsMonth(DateTime month) {
    final intl.DateFormat monthDateFormat = intl.DateFormat.MMMM(localeName);
    final String monthString = monthDateFormat.format(month);

    return '$monthString';
  }

  @override
  String eventsMonthOfYear(DateTime month) {
    final intl.DateFormat monthDateFormat = intl.DateFormat.yMMMM(localeName);
    final String monthString = monthDateFormat.format(month);

    return '$monthString';
  }

  @override
  String get eventsLoadFailedTitle => 'Couldn’t load your events';

  @override
  String get eventsLoadFailedMessage =>
      'Check your connection and try again. Nothing has been lost.';

  @override
  String get eventsLoadingLabel => 'Loading your events';

  @override
  String eventGoingCount(int count) {
    return '$count going';
  }

  @override
  String eventDetailsTwo(String first, String second) {
    return '$first · $second';
  }

  @override
  String eventDetailsThree(String first, String second, String third) {
    return '$first · $second · $third';
  }

  @override
  String eventCardDay(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMMEEEEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String get eventChipGoing => 'Going';

  @override
  String get eventChipMaybe => 'Maybe';

  @override
  String get eventChipCantGo => 'Can’t go';

  @override
  String get eventChipReply => 'Reply';

  @override
  String get eventMoreOptions => 'More options';

  @override
  String eventDay(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String eventDayAndTime(DateTime day, String time) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString · $time';
  }

  @override
  String eventTimeOnTheHour(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat('h a', localeName);
    final String timeString = timeDateFormat.format(time);

    return '$timeString';
  }

  @override
  String eventTimeWithMinutes(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat(
      'h:mm a',
      localeName,
    );
    final String timeString = timeDateFormat.format(time);

    return '$timeString';
  }

  @override
  String eventTime24Hour(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.Hm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$timeString';
  }

  @override
  String eventHostedBy(String name) {
    return 'Hosted by $name';
  }

  @override
  String get eventYoureHosting => 'You’re hosting';

  @override
  String eventNote(String note) {
    return '“$note”';
  }

  @override
  String get eventWhosComing => 'Who’s coming';

  @override
  String eventCounts(int going, int maybe, int noReply) {
    return '$going going · $maybe maybe · $noReply no reply';
  }

  @override
  String get eventRsvpLabel => 'Your RSVP';

  @override
  String get eventRsvpGoing => 'Going';

  @override
  String get eventRsvpMaybe => 'Maybe';

  @override
  String get eventRsvpCantGo => 'Can’t go';

  @override
  String get eventRsvpFailed =>
      'Couldn’t save your RSVP. Check your connection and try again.';

  @override
  String eventMenuSubtitle(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString · You’re hosting';
  }

  @override
  String get eventMenuEdit => 'Edit event';

  @override
  String get eventLoadFailedTitle => 'Couldn’t load this event';

  @override
  String get eventLoadFailedMessage =>
      'Check your connection and try again. Nothing has been lost.';

  @override
  String get eventNotFoundTitle => 'Couldn’t find this event';

  @override
  String get eventNotFoundMessage =>
      'It may be for a group you’re not in any more.';

  @override
  String eventNotFoundBack(String screen) {
    return 'Back to $screen';
  }

  @override
  String get eventFormNewTitle => 'New event';

  @override
  String get eventFormEditTitle => 'Edit event';

  @override
  String get eventFormNameLabel => 'Event name';

  @override
  String get eventFormDateLabel => 'Date';

  @override
  String get eventFormPickADay => 'Pick a day';

  @override
  String eventFormDay(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String eventFormDayOtherYear(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String get eventFormTimeLabel => 'Time';

  @override
  String get eventFormAddATime => 'Add a time';

  @override
  String eventFormTime(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat(
      'h:mm a',
      localeName,
    );
    final String timeString = timeDateFormat.format(time);

    return '$timeString';
  }

  @override
  String eventFormTime24Hour(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.Hm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$timeString';
  }

  @override
  String get eventFormClearTime => 'Clear the time';

  @override
  String get eventFormWhereLabel => 'Where';

  @override
  String get eventFormWhereTitle => 'Where is it?';

  @override
  String get eventFormPlaceNameLabel => 'Place name';

  @override
  String get eventFormAddressLabel => 'Address';

  @override
  String get eventFormWhereDone => 'Done';

  @override
  String get eventFormNoteLabel => 'Note to guests';

  @override
  String get eventFormAddHeading => 'Add to this event';

  @override
  String get eventFormSecretSanta => 'Secret Santa';

  @override
  String get eventFormSecretSantaNote => 'Draw names and set a budget.';

  @override
  String eventFormSendTo(String groupName) {
    return 'Send to $groupName';
  }

  @override
  String get eventFormSend => 'Send';

  @override
  String get eventFormSending => 'Sending';

  @override
  String get eventFormSendHint => 'Add a name and a day to send it.';

  @override
  String get eventFormSendFailed =>
      'Couldn’t send the event. Check your connection and try again.';

  @override
  String get eventFormSave => 'Save changes';

  @override
  String get eventFormSaving => 'Saving';

  @override
  String get eventFormSaveHint => 'Add a name to save it.';

  @override
  String get eventFormSaveFailed =>
      'Couldn’t save your changes. Check your connection and try again.';

  @override
  String get eventFormTextRefused =>
      'Some of the text has characters that can’t be shown. Take them out and try again.';

  @override
  String get eventFormNotYours =>
      'Couldn’t save your changes. Only the person who made this event can edit it.';

  @override
  String get eventFormLoadFailedTitle => 'Couldn’t load this event';

  @override
  String get eventFormLoadFailedMessage =>
      'Check your connection and try again. Nothing has been lost.';

  @override
  String get eventFormLoadingLabel => 'Loading the event';

  @override
  String get eventFormDiscardTitle => 'Discard this event?';

  @override
  String get eventFormDiscardNote => 'Nothing has been sent yet.';

  @override
  String get eventFormDiscardChangesTitle => 'Discard your changes?';

  @override
  String get eventFormDiscardChangesNote =>
      'Friends still see the event as it was.';

  @override
  String get eventFormDiscard => 'Discard';

  @override
  String get eventFormKeepEditing => 'Keep editing';

  @override
  String get eventFormOnlyHost =>
      'Only the person who made this event can edit it.';

  @override
  String tileRemoveLink(String name) {
    return 'Remove $name';
  }

  @override
  String get santaMatchEyebrow => 'Your match';

  @override
  String get santaMatchDot => '•';

  @override
  String get santaMatchTapToReveal => 'Tap to reveal';

  @override
  String get santaMatchOnlyYou => 'Only you can see this.';

  @override
  String get santaMatchYouGot => 'You got';

  @override
  String get santaMatchKeepSecret => 'Shh. Keep it secret.';

  @override
  String get santaMatchHide => 'Hide';

  @override
  String get santaDrawingNames => 'Drawing names';
}
