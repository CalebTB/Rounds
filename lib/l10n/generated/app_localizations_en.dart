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
  String get tabMoney => 'Money';

  @override
  String moneyAmountWhole(double amount) {
    final intl.NumberFormat amountNumberFormat = intl.NumberFormat.currency(
      locale: localeName,
      name: 'USD',
      symbol: '\$',
      decimalDigits: 0,
    );
    final String amountString = amountNumberFormat.format(amount);

    return '$amountString';
  }

  @override
  String moneyAmountCents(double amount) {
    final intl.NumberFormat amountNumberFormat = intl.NumberFormat.currency(
      locale: localeName,
      name: 'USD',
      symbol: '\$',
      decimalDigits: 2,
    );
    final String amountString = amountNumberFormat.format(amount);

    return '$amountString';
  }

  @override
  String get homeBalancesHeading => 'Balances';

  @override
  String get homeBalancesSettleUp => 'Settle up';

  @override
  String homeBalancesRowYouOwe(String name) {
    return 'You owe $name';
  }

  @override
  String homeBalancesRowOwesYou(String name) {
    return '$name owes you';
  }

  @override
  String memberMoneyPayHeading(String name) {
    return 'Pay $name';
  }

  @override
  String get memberMoneyBetweenHeading => 'Between you two';

  @override
  String get memberMoneySquareTitle => 'All square';

  @override
  String get memberMoneySquareMessage => 'Nothing owed either way.';

  @override
  String get moneyTabAddExpense => 'Add expense';

  @override
  String get moneyTabYouOweTotal => 'You owe';

  @override
  String get moneyTabOwedTotal => 'You’re owed';

  @override
  String get moneyTabYouOweHeading => 'You owe';

  @override
  String get moneyTabOwedHeading => 'Owed to you';

  @override
  String get moneyTabActivityHeading => 'Activity';

  @override
  String moneyTabEventsJoin(String before, String next) {
    return '$before, $next';
  }

  @override
  String get moneyTabPay => 'Pay';

  @override
  String moneyTabRowYouOwe(String name, String amount) {
    return 'You owe $name $amount';
  }

  @override
  String moneyTabRowOwesYou(String name, String amount) {
    return '$name owes you $amount';
  }

  @override
  String moneyTabActivityDetail(String event, String amount) {
    return '$event · $amount';
  }

  @override
  String get moneyTabActivityPaid => 'Paid';

  @override
  String moneyTabActivityOwes(String name, String amount) {
    return '$name owes $amount';
  }

  @override
  String moneyTabActivityOweCount(int count, String amount) {
    return '$count owe $amount';
  }

  @override
  String moneyTabActivityYouOwe(String amount) {
    return 'You owe $amount';
  }

  @override
  String get moneyTabSquareTitle => 'All square';

  @override
  String get moneyTabSquareMessage => 'Nobody owes anybody.';

  @override
  String get moneyTabEmptyTitle => 'No costs yet';

  @override
  String moneyTabEmptyMessage(String appName) {
    return 'Paid for something at an event? Add it and $appName splits it evenly between everyone going.';
  }

  @override
  String get moneyTabEmptyAction => 'Add an expense';

  @override
  String get moneyTabLoadFailedTitle => 'Couldn’t load your money';

  @override
  String get moneyTabLoadFailedMessage =>
      'Check your connection and try again. Nothing has been lost.';

  @override
  String expenseScreenDetail(String event, String name) {
    return '$event · $name paid';
  }

  @override
  String expenseScreenDetailYou(String event) {
    return '$event · You paid';
  }

  @override
  String expenseScreenSplit(int count, String each) {
    return 'Split evenly between $count · $each each';
  }

  @override
  String get expenseScreenWhosIn => 'Who’s in';

  @override
  String get expenseScreenYou => 'You';

  @override
  String get expenseScreenPaidForIt => 'Paid for it';

  @override
  String get expenseScreenPaid => 'Paid';

  @override
  String expenseScreenOwes(String amount) {
    return 'Owes $amount';
  }

  @override
  String expenseScreenOnlyPayer(String name) {
    return 'Only $name can change this expense, and only until someone pays their share.';
  }

  @override
  String get expenseScreenOnlyYou =>
      'Only you can change this expense, and only until someone pays their share.';

  @override
  String expenseScreenLocked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count friends have paid, so this expense can’t be changed or deleted any more.',
      two:
          'Two friends have paid, so this expense can’t be changed or deleted any more.',
      one:
          'One friend has paid, so this expense can’t be changed or deleted any more.',
    );
    return '$_temp0';
  }

  @override
  String get expenseScreenEdit => 'Edit expense';

  @override
  String get expenseScreenLoadFailedTitle => 'Couldn’t load this expense';

  @override
  String get expenseScreenLoadFailedMessage =>
      'Check your connection and try again. Nothing has been lost.';

  @override
  String get expenseScreenNotFoundTitle => 'Couldn’t find this expense';

  @override
  String get expenseScreenNotFoundMessage =>
      'It may have been deleted, or be for a group you’re not in any more.';

  @override
  String get expenseScreenBackOwed => 'Owed to you';

  @override
  String expenseScreenNotFoundBack(String screen) {
    return 'Back to $screen';
  }

  @override
  String settleYouOwe(String name) {
    return 'You owe $name';
  }

  @override
  String settleItemLine(int count, String event, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$event · $total split $count ways',
      one: '$event · $total',
    );
    return '$_temp0';
  }

  @override
  String settlePayWith(String name) {
    return 'Pay $name with';
  }

  @override
  String get settlePayVenmo => 'Venmo';

  @override
  String get settlePayCashApp => 'Cash App';

  @override
  String get settlePayZelle => 'Zelle';

  @override
  String get settlePayVenmoMark => 'V';

  @override
  String get settlePayCashAppMark => '\$';

  @override
  String get settlePayZelleMark => 'Z';

  @override
  String get settlePayOpen => 'Open';

  @override
  String get settlePayCopy => 'Copy';

  @override
  String settlePayOpenFailed(String payApp) {
    return 'Couldn’t open $payApp. Try again.';
  }

  @override
  String get settleNoPayLinks => 'No pay links yet';

  @override
  String settleNoPayLinksDetail(String name) {
    return '$name can add them in their profile.';
  }

  @override
  String settleZelleCopied(String name, String amount) {
    return 'Copied. Send $name $amount from your bank app.';
  }

  @override
  String get settleZelleCopiedPlain => 'Copied';

  @override
  String get settleMarkPaid => 'Mark as paid';

  @override
  String get settleMarkingPaid => 'Marking as paid';

  @override
  String settleCaptionBoth(String amount, String name, String app) {
    return 'Venmo and Cash App open with $amount filled in. Come back and mark it paid so $name knows. $app never touches the money.';
  }

  @override
  String settleCaptionOne(
    String payApp,
    String amount,
    String name,
    String app,
  ) {
    return '$payApp opens with $amount filled in. Come back and mark it paid so $name knows. $app never touches the money.';
  }

  @override
  String settleCaptionZelle(String amount, String name, String app) {
    return 'Copy $name’s Zelle and send $amount from your bank app. Come back and mark it paid so $name knows. $app never touches the money.';
  }

  @override
  String settleCaptionNone(String name, String app) {
    return 'Pay $name your own way, then mark it paid so they know. $app never touches the money.';
  }

  @override
  String settlePaidTitle(String name) {
    return 'You and $name are all square';
  }

  @override
  String settlePaidStillOwedTitle(String name) {
    return 'You don’t owe $name anything now';
  }

  @override
  String settlePaidLine(String amount, String events, String name) {
    return '$amount for $events, marked paid just now. $name has been told.';
  }

  @override
  String settlePaidEventsTwo(String first, String second) {
    return '$first and $second';
  }

  @override
  String settlePaidEventsMore(int count) {
    return '$count events';
  }

  @override
  String get settlePaidTickLabel => 'Done';

  @override
  String get settleDone => 'Done';

  @override
  String get settleUndo => 'Undo';

  @override
  String get settleUndoing => 'Undoing';

  @override
  String settleNothingLine(String name) {
    return 'Nothing left to pay $name. It was marked paid already.';
  }

  @override
  String get settleMarkFailed =>
      'Couldn’t mark it paid. Check your connection and try again.';

  @override
  String get settleUndoFailed =>
      'Couldn’t undo. Check your connection and try again.';

  @override
  String get settleOfflineDetail => 'Pay when you’re back';

  @override
  String get settleLoadFailedTitle => 'Couldn’t load what you owe';

  @override
  String get settleLoadFailedMessage => 'Check your connection and try again.';

  @override
  String settlePayNoteJoin(String first, String rest) {
    return '$first, $rest';
  }

  @override
  String owedOwesYou(String name) {
    return '$name owes you';
  }

  @override
  String owedNudge(String name) {
    return 'Nudge $name';
  }

  @override
  String owedNudging(String name) {
    return 'Nudging $name';
  }

  @override
  String get owedNudgedToday => 'Nudged today';

  @override
  String owedNudgeSent(String name) {
    return 'Nudge sent to $name';
  }

  @override
  String owedCaption(String name) {
    return 'A nudge sends $name one reminder. You can nudge again tomorrow. Mark it paid if $name already paid you.';
  }

  @override
  String owedPaidTitleStillOwed(String name) {
    return '$name doesn’t owe you anything now';
  }

  @override
  String owedPaidLine(String amount, String name, String events) {
    return '$amount from $name for $events, marked paid just now. $name has been told.';
  }

  @override
  String owedNothingLine(String name) {
    return 'Nothing left for $name to pay you. It was marked paid already.';
  }

  @override
  String get memberMoneyOfflineDetail => 'Pay when you’re back';

  @override
  String get owedOfflineDetail => 'Nudge when you’re back';

  @override
  String get owedLoadFailedTitle => 'Couldn’t load what you’re owed';

  @override
  String get costsCardTitle => 'Costs';

  @override
  String costsCardLine(String note, String amount, String share) {
    return '$note $amount · your share $share';
  }

  @override
  String costsCardLineNotIn(String note, String amount) {
    return '$note $amount';
  }

  @override
  String get costsMenuAddExpense => 'Add expense';

  @override
  String get costsPastSpent => 'spent';

  @override
  String get costsSettled => 'Settled';

  @override
  String get costsPastAllPaidBack => 'all paid back';

  @override
  String get costsPastStillOwed => 'still owed';

  @override
  String costsPastPaidBy(String name, String amount, String each) {
    return '$name paid $amount · $each each';
  }

  @override
  String costsPastYouOwe(String name, String amount, String owe) {
    return '$name paid $amount · you owe $owe';
  }

  @override
  String costsPastYouPaid(String amount, String each) {
    return 'You paid $amount · $each each';
  }

  @override
  String get costsSomeone => 'Someone';

  @override
  String get eventFormCostLabel => 'Cost per person';

  @override
  String eventFormCostValue(String amount) {
    return 'About $amount';
  }

  @override
  String get eventFormCostNone => 'None';

  @override
  String get eventCostSheetNote =>
      'About what each person will pay. Everyone sees it before they answer.';

  @override
  String get eventCostSheetAmountLabel => 'Each person';

  @override
  String get eventCostSheetDone => 'Done';

  @override
  String get eventCostSheetRemove => 'Remove';

  @override
  String eventHostLineWithCost(String hosting, String amount) {
    return '$hosting · about $amount each';
  }

  @override
  String costsEstimateLine(String amount, String name) {
    return 'About $amount each · $name’s estimate';
  }

  @override
  String costsEstimateYours(String amount) {
    return 'About $amount each · your estimate';
  }

  @override
  String costsEstimateNoHost(String amount) {
    return 'About $amount each · the host’s estimate';
  }

  @override
  String costsYouOweLine(
    String note,
    String amount,
    String name,
    String share,
  ) {
    return '$note $amount · you owe $name $share';
  }

  @override
  String costsPaidRow(String note, String amount) {
    return '$note $amount · Paid';
  }

  @override
  String costsUnpaidLine(String note, String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count haven’t paid',
      one: '1 hasn’t paid',
    );
    return '$note $amount · $_temp0';
  }

  @override
  String costsEveryonePaid(String note, String amount) {
    return '$note $amount · everyone’s paid';
  }

  @override
  String costsYouOweTotal(String amount) {
    return 'You owe $amount in all';
  }

  @override
  String eventPayTitle(String name, String amount) {
    return 'You owe $name $amount';
  }

  @override
  String eventPayTitleTotal(String amount) {
    return 'You owe $amount';
  }

  @override
  String eventPaySubtitle(String event, String note) {
    return '$event · $note';
  }

  @override
  String eventPayPersonHeading(String name, String amount) {
    return '$name · $amount';
  }

  @override
  String eventPayCostLine(String note, String share) {
    return '$note · $share';
  }

  @override
  String get eventPayWays => 'Ways to pay';

  @override
  String get eventPayVenmo => 'Pay with Venmo';

  @override
  String get eventPayCashApp => 'Pay with Cash App';

  @override
  String eventPayZelle(String name) {
    return 'Copy $name’s Zelle';
  }

  @override
  String eventPayOpensWith(String payApp, String amount) {
    return 'Opens $payApp with $amount filled in';
  }

  @override
  String get eventPayZelleNote =>
      'Zelle has no pay link, so the handle is copied';

  @override
  String get eventPayVenmoMark => 'V';

  @override
  String get eventPayCashAppMark => 'C';

  @override
  String get eventPayZelleMark => 'Z';

  @override
  String get inboxPay => 'Pay';

  @override
  String get expenseFormNewTitle => 'Add expense';

  @override
  String get expenseFormChangeTitle => 'Change expense';

  @override
  String get expenseFormYouPaid => 'You paid';

  @override
  String get expenseFormAmountLabel => 'Amount you paid';

  @override
  String expenseFormAmountTyping(String amount) {
    return '\$$amount';
  }

  @override
  String get expenseFormNoteLabel => 'What was it for?';

  @override
  String get expenseFormEventLabel => 'Event';

  @override
  String get expenseFormPickAnEvent => 'Pick an event';

  @override
  String get expenseFormSplitHeading => 'Split evenly between';

  @override
  String get expenseFormSplitGroupLabel => 'Who is in on this cost';

  @override
  String get expenseFormPickEventFirst =>
      'Pick the event first. The cost is split between the members who are going, and you can leave anyone out.';

  @override
  String get expenseFormYou => 'You';

  @override
  String expenseFormEach(String amount) {
    return '$amount each';
  }

  @override
  String expenseFormPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '· $count people',
      one: '· 1 person',
    );
    return '$_temp0';
  }

  @override
  String get expenseFormPickSomeone => 'Pick at least one person';

  @override
  String get expenseFormAddAnAmount => 'Add an amount';

  @override
  String get expenseFormAdd => 'Add expense';

  @override
  String get expenseFormAdding => 'Adding expense';

  @override
  String get expenseFormAddHint =>
      'Add an amount, what it was for and the event.';

  @override
  String get expenseFormAddNote =>
      'Everyone else owes you their share. They’re told right away.';

  @override
  String get expenseFormSomeoneElseHint =>
      'Pick at least one friend to split it with.';

  @override
  String get expenseFormSave => 'Save changes';

  @override
  String get expenseFormSaving => 'Saving';

  @override
  String get expenseFormSaveNote =>
      'Everyone’s share is worked out again. Nobody is told.';

  @override
  String get expenseFormAddFailed => 'Couldn’t add the expense.';

  @override
  String get expenseFormSaveFailed => 'Couldn’t save your changes.';

  @override
  String get expenseFormEventClosed =>
      'This event can’t take costs now. Pick another.';

  @override
  String get expenseFormLoadingLabel => 'Loading the form';

  @override
  String get expenseFormLoadFailedTitle => 'Couldn’t load the form';

  @override
  String get expenseFormLoadFailedMessage =>
      'Check your connection and try again.';

  @override
  String get expenseFormAlreadyPaid =>
      'Someone paid their share, so this expense can’t be changed.';

  @override
  String get expenseFormGone => 'This expense was deleted.';

  @override
  String get expenseFormNotYours =>
      'Only the person who paid can change this expense.';

  @override
  String get expenseFormDelete => 'Delete expense';

  @override
  String get expenseFormDeleteTitle => 'Delete this expense?';

  @override
  String get expenseFormDeleteNote =>
      'Everyone’s share goes with it. This can’t be undone.';

  @override
  String get expenseFormDeleteConfirm => 'Delete';

  @override
  String get expenseFormDeleteKeep => 'Keep it';

  @override
  String get expenseFormDeleting => 'Deleting';

  @override
  String get expenseFormDeleteFailed => 'Couldn’t delete the expense.';

  @override
  String get expenseFormDeleted => 'Expense deleted';

  @override
  String get expenseFormEventSheetTitle => 'Which event?';

  @override
  String get expenseFormEventSheetNote =>
      'The cost is split between the members who are going.';

  @override
  String get expenseFormEventSheetEmpty =>
      'No events with a day yet. A cost goes on an event.';

  @override
  String get expenseFormEventSheetFailed => 'Couldn’t load your events.';

  @override
  String get expenseFormEventSheetRetry => 'Try again';

  @override
  String get expenseFormEventPicked => 'Picked';

  @override
  String expenseFormEventLine(String when, String people) {
    return '$when · $people';
  }

  @override
  String expenseFormGoing(int count) {
    return '$count going';
  }

  @override
  String expenseFormWent(int count) {
    return '$count went';
  }

  @override
  String get expenseFormWhenToday => 'Today';

  @override
  String get expenseFormWhenTomorrow => 'Tomorrow';

  @override
  String get expenseFormWhenYesterday => 'Yesterday';

  @override
  String expenseFormWhenThis(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);

    return 'This $dayString';
  }

  @override
  String expenseFormWhenNext(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);

    return 'Next $dayString';
  }

  @override
  String expenseFormWhenDate(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String expenseFormWhenDateYear(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String expenseFormWhenDaysAgo(int days) {
    return '$days days ago';
  }

  @override
  String get expenseFormWhenLastWeek => 'Last week';

  @override
  String expenseFormWhenWeeksAgo(int weeks) {
    return '$weeks weeks ago';
  }

  @override
  String get expenseFormWhenLastMonth => 'Last month';

  @override
  String get payLinksName => 'Pay links';

  @override
  String get payLinksTitle => 'How do friends pay you back?';

  @override
  String payLinksNote(String appName) {
    return 'Add any you use. When you cover the pizza, paying you back is one tap. $appName never touches the money.';
  }

  @override
  String get payLinksWhoSees =>
      'Only people in your group can see these. You can change them any time in your profile.';

  @override
  String get payLinksVenmo => 'Venmo';

  @override
  String get payLinksCashApp => 'Cash App';

  @override
  String get payLinksVenmoMark => 'V';

  @override
  String get payLinksCashAppMark => '\$';

  @override
  String get payLinksZelleMark => 'Z';

  @override
  String get payLinksZelle => 'Zelle phone or email';

  @override
  String get payLinksSkip => 'Skip';

  @override
  String get payLinksContinue => 'Continue';

  @override
  String get payLinksSaving => 'Saving';

  @override
  String get payLinksSaveFailed => 'Couldn’t save your pay links.';

  @override
  String get payLinksSheetNote =>
      'Add at least one so paying you is one tap. You can skip this.';

  @override
  String get payLinksSheetSave => 'Save and add expense';

  @override
  String get payLinksSheetNotNow => 'Not now';

  @override
  String get eventsEmptyTitle => 'No plans yet';

  @override
  String eventsEmptyMessage(String groupName) {
    return 'Start something and everyone in $groupName gets the invite.';
  }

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
  String get accountButtonHint => 'Opens your profile';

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
  String get joinCodeTooManyTries =>
      'Too many wrong codes. Try again in an hour.';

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
    return 'Anyone with the QR, the code or the link joins $groupName.';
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
  String inviteShareMessage(
    String groupName,
    String appName,
    String link,
    String code,
  ) {
    return 'Join $groupName on $appName: $link or type the code $code.';
  }

  @override
  String get inviteLoadFailedTitle => 'Couldn’t get an invite code';

  @override
  String get inviteLoadFailedMessage => 'Check your connection and try again.';

  @override
  String get inviteShareFailed =>
      'Couldn’t open the share sheet. Copy the code instead.';

  @override
  String crewInviteLinkQrLabel(String groupName) {
    return 'QR code to join $groupName';
  }

  @override
  String get crewInviteLinkQrHint => 'Scan with a phone camera';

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
  String get inboxTitle => 'Notifications';

  @override
  String get inboxBell => 'Notifications';

  @override
  String inboxBellNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Notifications, $count new',
      one: 'Notifications, 1 new',
    );
    return '$_temp0';
  }

  @override
  String get inboxSectionNew => 'New';

  @override
  String get inboxSectionEarlier => 'Earlier';

  @override
  String get inboxNewDot => 'New';

  @override
  String get inboxReply => 'Reply';

  @override
  String get inboxLoadingLabel => 'Loading notifications';

  @override
  String get inboxLoadFailedTitle => 'Couldn’t load what’s new';

  @override
  String get inboxLoadFailedMessage =>
      'Check your connection and try again. Nothing has been lost.';

  @override
  String get inboxEmptyTitle => 'Nothing new';

  @override
  String get inboxEmptyMessage =>
      'Invites, plan changes and paybacks show up here, even if you turn pushes off.';

  @override
  String get inboxSomeone => 'Someone';

  @override
  String inboxEventNew(String name, String title, String when) {
    return '$name invited you to $title, $when.';
  }

  @override
  String inboxEventMoved(String name, String title, String when) {
    return '$name moved $title to $when.';
  }

  @override
  String inboxEventNewPlace(String name, String title) {
    return '$name changed the place for $title.';
  }

  @override
  String inboxEventMovedAndNewPlace(String name, String title, String when) {
    return '$name moved $title to $when, at a new place.';
  }

  @override
  String inboxEventChanged(String name, String title) {
    return '$name changed $title.';
  }

  @override
  String inboxEventCancelled(String name, String title, String when) {
    return '$name cancelled $title, $when.';
  }

  @override
  String inboxRsvpNudge(String name, String title, String when) {
    return '$name nudged you to reply to $title, $when.';
  }

  @override
  String inboxSantaNudge(String name, String title) {
    return '$name nudged you to answer the Secret Santa for $title.';
  }

  @override
  String inboxSantaDrawn(String name, String title) {
    return '$name drew names for the Secret Santa at $title.';
  }

  @override
  String inboxSlotRemoved(String name, String label, String title) {
    return '$name took $label off the bring list for $title.';
  }

  @override
  String inboxReminderWeek(String title, String when) {
    return '$title is a week away, $when.';
  }

  @override
  String inboxReminderDay(String title, String when) {
    return '$title is a day away, $when.';
  }

  @override
  String inboxReminderHours(String title, String when) {
    return '$title starts in 2 hours, at $when.';
  }

  @override
  String inboxDayAt(DateTime day, String time) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString at $time';
  }

  @override
  String get inboxJustNow => 'Just now';

  @override
  String inboxMinutesAgo(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes ago',
      one: '1 minute ago',
    );
    return '$_temp0';
  }

  @override
  String inboxHoursAgo(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours ago',
      one: '1 hour ago',
    );
    return '$_temp0';
  }

  @override
  String get inboxYesterday => 'Yesterday';

  @override
  String inboxWeekday(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String get inboxLastWeek => 'Last week';

  @override
  String inboxDate(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String inboxDateWithYear(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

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
  String get placesRecentHeading => 'Recent places';

  @override
  String get placesUndo => 'Undo';

  @override
  String placesRemove(String place) {
    return 'Remove $place from recent places';
  }

  @override
  String placesUseOwn(String words) {
    return 'Use “$words”';
  }

  @override
  String get eventFormNoteLabel => 'Note to guests';

  @override
  String get eventFormAddHeading => 'Add to this event';

  @override
  String get eventFormBringList => 'Bring list';

  @override
  String get eventFormBringListNote => 'Friends claim what they\'re bringing.';

  @override
  String get eventFormSecretSanta => 'Secret Santa';

  @override
  String get eventFormSecretSantaNote => 'Draw names and set a budget.';

  @override
  String eventFormSendTo(String groupName) {
    return 'Send to $groupName';
  }

  @override
  String get whosItForLabel => 'Who’s it for';

  @override
  String get whosItForGroupLine => 'Everyone in the group is invited.';

  @override
  String whosItForCircleLine(String groupName, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'A circle in $groupName. Just its $count people are invited.',
      one: 'A circle in $groupName. Just its 1 person is invited.',
    );
    return '$_temp0';
  }

  @override
  String get whosItForPicked => 'Picked';

  @override
  String whosItForSendTo(String circleName) {
    return 'Send to $circleName';
  }

  @override
  String get whosItForCircleGone =>
      'That circle isn’t there any more, so this is back to the whole group. Check who it’s for, then send.';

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

  @override
  String get eventSantaTitle => 'Secret Santa';

  @override
  String get eventBringTitle => 'Bring list';

  @override
  String get eventBringNothingYet => 'Nothing yet';

  @override
  String eventBringMore(int count) {
    return '$count more';
  }

  @override
  String get bringClaim => 'Claim';

  @override
  String get bringUndo => 'Undo';

  @override
  String get bringStillOpen => 'Still open';

  @override
  String get bringYou => 'You';

  @override
  String bringRemove(String label) {
    return 'Remove $label';
  }

  @override
  String bringClaimedCount(int claimed, int total) {
    return '$claimed of $total claimed';
  }

  @override
  String get bringCouldntSave =>
      'Couldn’t save. Check your connection and try again.';

  @override
  String bringTakenBy(String name) {
    return '$name claimed it first.';
  }

  @override
  String get bringTakenBySomeone => 'A friend claimed it first.';

  @override
  String get eventSantaAsk => 'Are you in?';

  @override
  String get eventSantaYoureIn => 'You’re in';

  @override
  String get eventSantaNotThisYear => 'Not this year';

  @override
  String get eventSantaDrawn => 'Names are drawn';

  @override
  String eventSantaSummaryOpen(int count) {
    return '$count in · names not drawn yet';
  }

  @override
  String eventSantaSummaryOpenWithLimit(int limit, int count) {
    final intl.NumberFormat limitNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String limitString = limitNumberFormat.format(limit);

    return '\$$limitString limit · $count in · names not drawn yet';
  }

  @override
  String eventSantaSummaryDrawn(int count) {
    return '$count in · names are drawn';
  }

  @override
  String eventSantaSummaryDrawnWithLimit(int limit, int count) {
    final intl.NumberFormat limitNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String limitString = limitNumberFormat.format(limit);

    return '\$$limitString limit · $count in · names are drawn';
  }

  @override
  String get eventSantaQuestionTitle => 'Join Secret Santa?';

  @override
  String eventSantaQuestionLine(int limit, int count) {
    final intl.NumberFormat limitNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String limitString = limitNumberFormat.format(limit);

    return 'Open to everyone, coming or not. \$$limitString limit · $count in';
  }

  @override
  String eventSantaQuestionLineNoLimit(int count) {
    return 'Open to everyone, coming or not. $count in';
  }

  @override
  String get eventSantaQuestionIn => 'I’m in';

  @override
  String get eventSantaQuestionOut => 'Not this year';

  @override
  String get santaTitle => 'Secret Santa';

  @override
  String santaLineOpen(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return 'Swap on $dayString';
  }

  @override
  String santaLineOpenWithLimit(int limit, DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dayString = dayDateFormat.format(day);

    final intl.NumberFormat limitNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String limitString = limitNumberFormat.format(limit);

    return '\$$limitString limit · swap on $dayString';
  }

  @override
  String santaLineDrawn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Names are drawn · $count are in',
      one: 'Names are drawn · 1 is in',
    );
    return '$_temp0';
  }

  @override
  String santaLineDrawnWithLimit(int count, int limit) {
    final intl.NumberFormat limitNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String limitString = limitNumberFormat.format(limit);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '\$$limitString limit · names are drawn · $count are in',
      one: '\$$limitString limit · names are drawn · 1 is in',
    );
    return '$_temp0';
  }

  @override
  String get santaAnswerFailed =>
      'Couldn’t save your answer. Check your connection and try again.';

  @override
  String get santaAnswerJustDrawn => 'Names were just drawn';

  @override
  String santaInSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count in so far',
      zero: 'Nobody’s in yet',
    );
    return '$_temp0';
  }

  @override
  String get santaWaitingNobody => 'Everyone has answered.';

  @override
  String get santaWaitingYou => 'You haven’t answered.';

  @override
  String santaWaitingOne(String name) {
    return '$name hasn’t answered.';
  }

  @override
  String santaWaitingYouAndOne(String name) {
    return 'You and $name haven’t answered.';
  }

  @override
  String santaWaitingTwo(String first, String second) {
    return '$first and $second haven’t answered.';
  }

  @override
  String santaWaitingYouAndMore(int count) {
    return 'You and $count others haven’t answered.';
  }

  @override
  String santaWaitingMore(String name, int count) {
    return '$name and $count others haven’t answered.';
  }

  @override
  String get santaYourWishList => 'Your wish list';

  @override
  String get santaWishNoteLabel => 'Things you’d like';

  @override
  String get santaWishFootnote =>
      'Optional. Only the friend who draws your name sees it. Paste a link into the note and it moves down here as a tile.';

  @override
  String get santaWishLinks => 'Your links';

  @override
  String get santaWishSaveFailed =>
      'Couldn’t save your wish list. Check your connection and try again.';

  @override
  String get santaWishRowNote => 'Your Santa can see it.';

  @override
  String get santaAddLinkTile => 'Add a link';

  @override
  String get santaAddLinkTitle => 'Add a link';

  @override
  String get santaAddLinkSubtitle =>
      'Copy it from the store’s page. Your Santa taps the tile to open it.';

  @override
  String get santaLinkLabel => 'Link';

  @override
  String get santaLinkNameLabel => 'What is it?';

  @override
  String get santaLinkNameHelper =>
      'Optional. Left empty, the tile shows the site’s name.';

  @override
  String get santaAddLinkButton => 'Add link';

  @override
  String get santaLinkEmpty => 'Paste the link from the store’s page.';

  @override
  String get santaLinkNotALink =>
      'That isn’t a web link. Copy it from the store’s page.';

  @override
  String get santaLinkTooLong =>
      'That link is too long. Copy a shorter one from the store’s page.';

  @override
  String get santaLinkAlready => 'That link is already on your list.';

  @override
  String get santaLinkOpenFailed => 'Couldn’t open the link.';

  @override
  String get wishlistYoursHeading => 'Your wishlist';

  @override
  String get wishlistYoursFootnote =>
      'Friends can claim one before your birthday. You never see who claimed what.';

  @override
  String get wishlistAddTile => 'Add a link';

  @override
  String get wishlistAddTitle => 'Add a link';

  @override
  String get wishlistAddSubtitle =>
      'Copy it from the store’s page. Friends tap the tile to open it.';

  @override
  String get wishlistAddButton => 'Add link';

  @override
  String get wishlistChangeTitle => 'Change this link';

  @override
  String get wishlistChangeButton => 'Save';

  @override
  String get wishlistSaveFailed => 'Couldn’t save your wishlist.';

  @override
  String get wishlistRefused => 'That link can’t go on your wishlist.';

  @override
  String get wishlistLoadFailedLine => 'Couldn’t load your wishlist.';

  @override
  String wishlistFriendTitle(String name) {
    return '$name’s wishlist';
  }

  @override
  String wishlistFriendNote(String name) {
    return 'Claim one so nobody doubles up. $name never sees who claimed what.';
  }

  @override
  String get wishlistClaim => 'Claim';

  @override
  String get wishlistTaken => 'Taken';

  @override
  String get wishlistYours => 'You’re getting this';

  @override
  String get wishlistUndo => 'Undo';

  @override
  String wishlistUndoLabel(String wish) {
    return 'Undo your claim on $wish';
  }

  @override
  String wishlistNoneYet(String name) {
    return '$name hasn’t added any yet.';
  }

  @override
  String get wishlistTakenFirst => 'Someone else claimed that one first.';

  @override
  String get wishlistWishGone => 'That one isn’t on the list any more.';

  @override
  String get wishlistClaimFailed => 'Couldn’t save your claim.';

  @override
  String get wishlistLoadingLabel => 'Loading the wishlist';

  @override
  String get wishlistLoadFailedTitle => 'Couldn’t load the wishlist';

  @override
  String get wishlistLoadFailedMessage =>
      'Check your connection and try again.';

  @override
  String get wishlistGoneTitle => 'This plan has closed';

  @override
  String get wishlistGoneMessage =>
      'A birthday plan’s wishlist stays open for a week after the day.';

  @override
  String wishlistGoneBack(String place) {
    return 'Back to $place';
  }

  @override
  String get wishlistRowTitle => 'Wishlist';

  @override
  String wishlistRowLine(int count, int taken) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count things',
      one: '1 thing',
    );
    return '$_temp0 · $taken taken';
  }

  @override
  String get wishlistRowFailed => 'Couldn’t load it. Open it to try again.';

  @override
  String get santaTheirWishList => 'Their wish list';

  @override
  String get santaRevealToSee =>
      'Reveal your match to see what they’re hoping for.';

  @override
  String santaNamedWishList(String name) {
    return '$name’s wish list';
  }

  @override
  String get santaNoWishYet =>
      'Nothing on their list yet. Check back closer to the swap.';

  @override
  String get santaSomeoneWhoLeft => 'Someone who left';

  @override
  String get santaNotInDrawTitle => 'Names are drawn';

  @override
  String get santaNotInDrawMessage =>
      'You weren’t in this year’s draw, so there’s no match for you.';

  @override
  String get santaLoadFailedTitle => 'Couldn’t load Secret Santa';

  @override
  String get santaLoadFailedMessage =>
      'Check your connection and try again. Nothing has been lost.';

  @override
  String get santaOffTitle => 'Secret Santa is off';

  @override
  String get santaOffMessage => 'The host switched it off for this event.';

  @override
  String get santaNotFoundTitle => 'Couldn’t find this Secret Santa';

  @override
  String get santaNotFoundMessage =>
      'It may be for a group you’re not in any more.';

  @override
  String santaLineHost(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return 'You’re running this one · swap on $dayString';
  }

  @override
  String get santaHostYou => 'You';

  @override
  String get santaHostSomeone => 'Someone';

  @override
  String get santaHostGiftLimit => 'Gift limit';

  @override
  String get santaHostGiftLimitNone => 'None';

  @override
  String santaHostDollars(String amount) {
    return '\$$amount';
  }

  @override
  String santaHostGiftLimitTooHigh(int max) {
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return 'Make it \$$maxString or less, in whole dollars.';
  }

  @override
  String get santaHostGiftLimitTooHighNoMax =>
      'That gift limit is too high. Try a smaller one, in whole dollars.';

  @override
  String get santaHostGiftLimitFailed =>
      'Couldn’t save the gift limit. Check your connection and try again.';

  @override
  String get santaHostCantDraw => 'Can’t draw each other';

  @override
  String santaHostPairNames(String first, String second) {
    return '$first and $second';
  }

  @override
  String santaHostRemovePair(String pair) {
    return 'Remove $pair';
  }

  @override
  String get santaHostAddPair => 'Add a pair';

  @override
  String get santaHostPairsImpossible =>
      'These pairs leave no way to draw names. Remove one, then draw again.';

  @override
  String get santaHostAddPairFailed =>
      'Couldn’t add the pair. Check your connection and try again.';

  @override
  String get santaHostRemovePairFailed =>
      'Couldn’t remove the pair. Check your connection and try again.';

  @override
  String get santaHostPairTitle => 'Who can’t draw each other?';

  @override
  String get santaHostPairNote => 'Tap two people, like a couple.';

  @override
  String get santaHostPairPeople => 'People who are in';

  @override
  String santaHostPairWontDraw(String pair) {
    return '$pair won’t draw each other.';
  }

  @override
  String santaHostPairAlready(String pair) {
    return '$pair already can’t draw each other.';
  }

  @override
  String get santaHostAddThisPair => 'Add this pair';

  @override
  String get santaHostWhosIn => 'Who’s in';

  @override
  String santaHostInCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count are in',
      one: '1 is in',
      zero: 'Nobody’s in yet',
    );
    return '$_temp0';
  }

  @override
  String santaHostNotAnswered(String name) {
    return '$name hasn’t answered';
  }

  @override
  String get santaHostYouNotAnswered => 'You haven’t answered';

  @override
  String get santaHostDrawNames => 'Draw names';

  @override
  String santaHostDrawHint(int count) {
    return 'Needs at least $count people. Once names are drawn, nothing here can be changed.';
  }

  @override
  String get santaHostDrawLocks =>
      'Once names are drawn, nothing here can be changed.';

  @override
  String santaHostDrawTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Draw names for $count people?',
      one: 'Draw names for 1 person?',
    );
    return '$_temp0';
  }

  @override
  String get santaHostDrawBody =>
      'Everyone who’s in gets their match right away. After this nobody can join or drop out, and the pairs can’t be changed.';

  @override
  String get santaHostDrawNotYet => 'Not yet';

  @override
  String get santaHostDrawFailed =>
      'Couldn’t draw names. Nothing changed. Check your connection and try again.';

  @override
  String get santaHostDrawTooFew =>
      'Not enough people are in to draw names yet.';

  @override
  String get santaHostAlreadyDrawn =>
      'Names are already drawn, so setup can’t change.';

  @override
  String get santaHostSetupGone =>
      'This Secret Santa can’t be changed right now.';

  @override
  String get santaHostNotInGroup => 'One of them isn’t in the group any more.';

  @override
  String get welcomeLine =>
      'Plans, birthdays and who owes who, for your whole crew in one place.';

  @override
  String get welcomeContinueWithEmail => 'Continue with email';

  @override
  String get welcomeContinueWithApple => 'Continue with Apple';

  @override
  String get appleSignInOr => 'or';

  @override
  String get appleSignInFailed =>
      'Couldn’t sign in with Apple. Check your connection and try again.';

  @override
  String get welcomeContinueWithGoogle => 'Continue with Google';

  @override
  String get welcomeLogIn => 'Log in';

  @override
  String welcomeTerms(String terms) {
    return 'By continuing you agree to the $terms.';
  }

  @override
  String get welcomeTermsLink => 'Terms and Privacy Policy';

  @override
  String get welcomeSignInAsTestPerson => 'Sign in as a test person';

  @override
  String get signInTitle => 'What’s your email?';

  @override
  String get signInNote =>
      'We’ll send a link and a 6-digit code to sign you in. No password to remember.';

  @override
  String get logInTitle => 'Welcome back';

  @override
  String get logInNote =>
      'Enter the email you signed up with and we’ll send a link and a code.';

  @override
  String get signInEmailLabel => 'Email';

  @override
  String get signInSendCode => 'Send link';

  @override
  String get signInSendingCode => 'Sending link';

  @override
  String get signInInvalidEmail =>
      'That email is missing its ending, like .com.';

  @override
  String get signInTooManyTries =>
      'Too many tries. Wait a couple of minutes, then ask for a new link.';

  @override
  String signInTryAgainIn(String time) {
    return 'Try again in $time';
  }

  @override
  String get signInSendFailed =>
      'Couldn’t send the link. Check your connection and try again.';

  @override
  String get signInPasswordLabel => 'Password';

  @override
  String get signInWithPassword => 'Sign in';

  @override
  String get signInSigningIn => 'Signing in';

  @override
  String get signInWrongPassword =>
      'That password isn’t right. Check it and try again.';

  @override
  String get signInPasswordFailed =>
      'Couldn’t sign in. Check your connection and try again.';

  @override
  String get codeTitle => 'Check your email';

  @override
  String codeNote(String email) {
    return 'We sent a link and a 6-digit code to $email. Tap the link on this phone, or type the code.';
  }

  @override
  String get codeLabel => '6-digit code';

  @override
  String get codeHelp => 'Nothing yet? Check your spam folder.';

  @override
  String codeResendIn(String time) {
    return 'You can ask for a new one in $time.';
  }

  @override
  String get codeChecking => 'Checking the code';

  @override
  String get codeAccepted => 'That’s the one. Signing you in.';

  @override
  String get codeWrong =>
      'That code didn’t match. Check the email and try again.';

  @override
  String get codeUseDifferentEmail => 'Use a different email';

  @override
  String get codeSendNew => 'Send a new code';

  @override
  String get codeSendingNew => 'Sending a new code';

  @override
  String get codeCheckFailed =>
      'Couldn’t check the code. Check your connection and try again.';

  @override
  String get signInLinkExpired =>
      'That sign-in link has expired or was used. Retry to get a new one.';

  @override
  String get signInLinkFailed =>
      'Couldn’t sign in with the link. Check your connection and try again.';

  @override
  String get codeExpiredTitle => 'That code has expired';

  @override
  String codeExpiredNote(String email) {
    return 'Links and codes only last a short while. We can send a fresh one to $email.';
  }

  @override
  String get signedOutTitle => 'You’ve been signed out';

  @override
  String signedOutMessage(String appName) {
    return '$appName couldn’t keep you signed in on this phone. Your plans and balances are safe.';
  }

  @override
  String get signedOutSignInAgain => 'Sign in again';

  @override
  String get noConnectionTitle => 'No connection';

  @override
  String noConnectionMessage(String appName) {
    return '$appName can’t load your plans without the internet. Check your Wi-Fi or mobile data, then try again.';
  }

  @override
  String updateRequiredTitle(String appName) {
    return '$appName needs an update';
  }

  @override
  String get updateRequiredMessage =>
      'This version is too old to work with your group’s plans. Update to keep going. Nothing was lost.';

  @override
  String updateRequiredButton(String appName) {
    return 'Update $appName';
  }

  @override
  String get updateRequiredOpenFailed => 'Couldn’t open the store. Try again.';

  @override
  String get eventFormRepeatsLabel => 'Repeats';

  @override
  String get eventRepeatNever => 'Never';

  @override
  String get eventRepeatWeekly => 'Every week';

  @override
  String get eventRepeatFortnightly => 'Every 2 weeks';

  @override
  String get eventRepeatMonthly => 'Every month';

  @override
  String get eventRepeatYearly => 'Every year';

  @override
  String get eventRepeatCustom => 'Custom';

  @override
  String get eventRepeatNeverNote => 'Just this once';

  @override
  String get eventRepeatCustomNote => 'Set your own';

  @override
  String eventRepeatWeeklyNote(String weekday) {
    String _temp0 = intl.Intl.selectLogic(weekday, {
      '1': 'On Mondays',
      '2': 'On Tuesdays',
      '3': 'On Wednesdays',
      '4': 'On Thursdays',
      '5': 'On Fridays',
      '6': 'On Saturdays',
      'other': 'On Sundays',
    });
    return '$_temp0';
  }

  @override
  String eventRepeatFortnightlyNote(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);

    return 'Every other $dayString';
  }

  @override
  String eventRepeatMonthlyNote(String nth, DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);

    String _temp0 = intl.Intl.selectLogic(nth, {
      'first': 'First $dayString',
      'second': 'Second $dayString',
      'third': 'Third $dayString',
      'fourth': 'Fourth $dayString',
      'other': 'Last $dayString',
    });
    return '$_temp0';
  }

  @override
  String eventRepeatYearlyNote(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMd(localeName);
    final String dayString = dayDateFormat.format(day);

    return 'On $dayString';
  }

  @override
  String get eventRepeatWeeklyNoDay => 'Same day each week';

  @override
  String get eventRepeatFortnightlyNoDay => 'Every other week';

  @override
  String get eventRepeatMonthlyNoDay => 'Once a month';

  @override
  String get eventRepeatYearlyNoDay => 'Once a year';

  @override
  String eventRepeatEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count days',
      one: 'Every day',
    );
    return '$_temp0';
  }

  @override
  String eventRepeatEveryWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count weeks',
      one: 'Every week',
    );
    return '$_temp0';
  }

  @override
  String eventRepeatEveryMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count months',
      one: 'Every month',
    );
    return '$_temp0';
  }

  @override
  String eventRepeatEveryYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count years',
      one: 'Every year',
    );
    return '$_temp0';
  }

  @override
  String get eventRepeatsTitle => 'Repeats';

  @override
  String get eventRepeatsNote => 'The next one is added after each event.';

  @override
  String get eventRepeatUnitLabel => 'Repeat in';

  @override
  String get eventRepeatDays => 'Days';

  @override
  String get eventRepeatWeeks => 'Weeks';

  @override
  String get eventRepeatMonths => 'Months';

  @override
  String get eventRepeatEvery => 'Every';

  @override
  String get stepperFewer => 'One fewer';

  @override
  String get stepperMore => 'One more';

  @override
  String get eventCancel => 'Cancel event';

  @override
  String eventCancelTitle(String title) {
    return 'Cancel $title?';
  }

  @override
  String get eventCancelBody =>
      'Everyone who was invited will be told. The chat and the bring list go with it. This can’t be undone.';

  @override
  String get eventCancelConfirm => 'Cancel event';

  @override
  String get eventCancelKeep => 'Keep event';

  @override
  String eventCancelDone(String title) {
    return '$title cancelled';
  }

  @override
  String get eventCancelFailed =>
      'Couldn’t cancel this event. Check your connection and try again.';

  @override
  String get eventCancelDrawn =>
      'Names are drawn, so this event can’t be cancelled.';

  @override
  String get eventCancelOnlyHost =>
      'Only the person who made this event can cancel it.';

  @override
  String get eventFormCancelledRefused =>
      'Couldn’t save your changes. This event was cancelled.';

  @override
  String get eventFormDrawnRefused =>
      'Couldn’t save your changes. Names are drawn, so Secret Santa stays on.';

  @override
  String get eventChipCancelled => 'Cancelled';

  @override
  String eventCardCancelledBy(String name) {
    return 'Cancelled by $name';
  }

  @override
  String get eventCardCancelledByYou => 'Cancelled by you';

  @override
  String get eventCardCancelledNoHost => 'Cancelled';

  @override
  String eventCancelledBanner(String name) {
    return '$name cancelled this event';
  }

  @override
  String get eventCancelledBannerYou => 'You cancelled this event';

  @override
  String get eventCancelledBannerNoHost => 'This event was cancelled';

  @override
  String get eventCancelledTold => 'Everyone who replied has been told.';

  @override
  String get eventWhoWasComing => 'Who was coming';

  @override
  String get eventBringingAnyone => 'Bringing anyone?';

  @override
  String get eventBringingJustYou => 'Just you for now.';

  @override
  String eventBringingGuests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You and $count guests.',
      one: 'You and 1 guest.',
    );
    return '$_temp0';
  }

  @override
  String eventBringingValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count',
      zero: '0',
    );
    return '$_temp0';
  }

  @override
  String eventBringingSpoken(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count guests',
      one: '1 guest',
      zero: 'No guests',
    );
    return '$_temp0';
  }

  @override
  String get eventBringingFewer => 'One fewer guest';

  @override
  String get eventBringingMore => 'One more guest';

  @override
  String get eventBringingFailed =>
      'Couldn’t save your guests. Check your connection and try again.';

  @override
  String get eventSeeAll => 'See all';

  @override
  String get eventDirections => 'Directions';

  @override
  String get eventAddressHint => 'Opens a maps app';

  @override
  String get eventAddressCopied => 'Address copied';

  @override
  String get eventMapsCopyAddress => 'Copy address';

  @override
  String get eventMapsCancel => 'Cancel';

  @override
  String get eventMapsAppleMaps => 'Apple Maps';

  @override
  String get eventMapsGoogleMaps => 'Google Maps';

  @override
  String get eventMapsWaze => 'Waze';

  @override
  String get eventMapsFailed =>
      'Couldn’t open a maps app, so the address is copied.';

  @override
  String get eventMenuCopyInviteLink => 'Copy invite link';

  @override
  String get eventMenuCopyInviteLinkCopied => 'Invite link copied';

  @override
  String get eventMenuCopyInviteLinkFailed =>
      'Couldn’t get the invite link. Check your connection and try again.';

  @override
  String get eventMenuAddToCalendar => 'Add to calendar';

  @override
  String get eventCalendarFailed => 'Couldn’t open your calendar.';

  @override
  String eventCalendarPlace(String place, String address) {
    return '$place, $address';
  }

  @override
  String eventMenuSubtitleHostedBy(DateTime day, String name) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString · Hosted by $name';
  }

  @override
  String eventMenuSubtitleDay(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String get guestsTitle => 'Who’s coming';

  @override
  String guestsCountsWithGuests(int going, int guests, int maybe, int noReply) {
    String _temp0 = intl.Intl.pluralLogic(
      guests,
      locale: localeName,
      other: '$guests of them guests',
      one: '1 of them a guest',
    );
    return '$going going, $_temp0 · $maybe maybe · $noReply no reply';
  }

  @override
  String guestsNoReplySection(int count) {
    return 'No reply yet · $count';
  }

  @override
  String guestsGoingSection(int count) {
    return 'Going · $count';
  }

  @override
  String guestsMaybeSection(int count) {
    return 'Maybe · $count';
  }

  @override
  String guestsCantGoSection(int count) {
    return 'Can’t go · $count';
  }

  @override
  String get guestsYou => 'You';

  @override
  String get guestsHost => 'Host';

  @override
  String guestsBringing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count guests',
      one: '+1 guest',
    );
    return '$_temp0';
  }

  @override
  String guestsLineTwo(String first, String second) {
    return '$first · $second';
  }

  @override
  String guestsInvited(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Invited $days days ago',
      one: 'Invited yesterday',
      zero: 'Invited today',
    );
    return '$_temp0';
  }

  @override
  String get guestsLoadingLabel => 'Loading who’s coming';

  @override
  String get nudgeButton => 'Nudge';

  @override
  String get nudgeButtonNudged => 'Nudged';

  @override
  String nudgeButtonLabel(String name) {
    return 'Nudge $name';
  }

  @override
  String nudgeButtonNudgedLabel(String name) {
    return 'You nudged $name';
  }

  @override
  String nudgeFailed(String name) {
    return 'Couldn’t nudge $name. Check your connection and try again.';
  }

  @override
  String nudgeTooSoon(String name) {
    return '$name already got a nudge today';
  }

  @override
  String nudgeAnswered(String name) {
    return '$name just answered, so there’s no need to nudge';
  }

  @override
  String nudgeCancelled(String name) {
    return 'Couldn’t nudge $name. This event was cancelled.';
  }

  @override
  String nudgeDrawn(String name) {
    return 'Couldn’t nudge $name. Names are already drawn.';
  }

  @override
  String nudgeOutOfDate(String name) {
    return 'Couldn’t nudge $name. Something changed since this loaded.';
  }

  @override
  String inboxEventNudge(String name, String title, String when) {
    return '$name nudged you about $title, $when.';
  }

  @override
  String inboxEventNudgeAuto(String title, String when) {
    return 'A reminder about $title, $when.';
  }

  @override
  String waitingButton(int count) {
    return 'Waiting on $count';
  }

  @override
  String get waitingTitle => 'Still waiting on';

  @override
  String waitingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people. One push each, even for someone on two lists.',
      one: '1 person. One push each, even for someone on two lists.',
    );
    return '$_temp0';
  }

  @override
  String get waitingNobody =>
      'Nobody right now. Everyone has answered, paid and claimed something.';

  @override
  String waitingAnswerSection(int count) {
    return 'No answer yet · $count';
  }

  @override
  String waitingPaySection(int count) {
    return 'Haven’t paid · $count';
  }

  @override
  String waitingBringSection(int count) {
    return 'Bringing nothing yet · $count';
  }

  @override
  String waitingAsked(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Asked $days days ago',
      one: 'Asked yesterday',
      zero: 'Asked today',
    );
    return '$_temp0';
  }

  @override
  String get waitingNothingClaimed => 'Nothing claimed';

  @override
  String waitingTileLabel(String name, String line) {
    return '$name, $line';
  }

  @override
  String get waitingLoadingLabel => 'Loading who hasn’t answered';

  @override
  String nudgeAllButton(int count) {
    return 'Nudge all $count';
  }

  @override
  String get nudgeAllSending => 'Nudging everyone';

  @override
  String get nudgeAllDone => 'Nudged today';

  @override
  String nudgeAllDoneLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people got one push each. You can nudge again tomorrow.',
      one: '1 person got one push. You can nudge again tomorrow.',
      zero: 'You can nudge again tomorrow.',
    );
    return '$_temp0';
  }

  @override
  String get nudgeAllTooSoon =>
      'You nudged everyone today. You can nudge again tomorrow.';

  @override
  String get nudgeAllNobody => 'Nobody to nudge now. Everyone’s caught up.';

  @override
  String get nudgeAllFailed =>
      'Couldn’t nudge everyone. Check your connection and try again.';

  @override
  String get nudgeAllOutOfDate =>
      'Couldn’t nudge everyone. Something changed since this loaded.';

  @override
  String get eventsViewLabel => 'Which events';

  @override
  String get eventsViewUpcoming => 'Upcoming';

  @override
  String get eventsViewPast => 'Past';

  @override
  String eventsPastWent(int count) {
    return '$count went';
  }

  @override
  String get eventsPastEmptyTitle => 'Nothing past yet';

  @override
  String get eventsPastEmptyMessage =>
      'Events show up here once their day is over.';

  @override
  String get pastEventChip => 'Past';

  @override
  String pastEventDayAndPlace(DateTime day, String place) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString · $place';
  }

  @override
  String pastEventDayAndPlaceOfYear(DateTime day, String place) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString · $place';
  }

  @override
  String pastEventDayOfYear(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String pastEventWentCount(int count) {
    return '$count';
  }

  @override
  String get pastEventWent => 'went';

  @override
  String get pastEventWhoCame => 'Who came';

  @override
  String pastEventCameOne(String first) {
    return '$first';
  }

  @override
  String pastEventCameTwo(String first, String second) {
    return '$first and $second';
  }

  @override
  String pastEventCameThree(String first, String second, String third) {
    return '$first, $second and $third';
  }

  @override
  String pastEventCameFour(
    String first,
    String second,
    String third,
    String fourth,
  ) {
    return '$first, $second, $third and $fourth';
  }

  @override
  String pastEventCameOneMore(String first, int count) {
    return '$first and $count more';
  }

  @override
  String pastEventCameTwoMore(String first, String second, int count) {
    return '$first, $second and $count more';
  }

  @override
  String pastEventCameThreeMore(
    String first,
    String second,
    String third,
    int count,
  ) {
    return '$first, $second, $third and $count more';
  }

  @override
  String pastEventCameFourMore(
    String first,
    String second,
    String third,
    String fourth,
    int count,
  ) {
    return '$first, $second, $third, $fourth and $count more';
  }

  @override
  String pastEventCameOneGuests(String first, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count guests',
      one: '1 guest',
    );
    return '$first and $_temp0';
  }

  @override
  String pastEventCameTwoGuests(String first, String second, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count guests',
      one: '1 guest',
    );
    return '$first, $second and $_temp0';
  }

  @override
  String pastEventCameThreeGuests(
    String first,
    String second,
    String third,
    int count,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count guests',
      one: '1 guest',
    );
    return '$first, $second, $third and $_temp0';
  }

  @override
  String pastEventCameFourGuests(
    String first,
    String second,
    String third,
    String fourth,
    int count,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count guests',
      one: '1 guest',
    );
    return '$first, $second, $third, $fourth and $_temp0';
  }

  @override
  String get pastEventNobodyCame => 'Nobody said they were going.';

  @override
  String get pastEventDoItAgain => 'Do it again';

  @override
  String pastEventChatCleared(DateTime day, int days) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMd(localeName);
    final String dayString = dayDateFormat.format(day);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'The chat was cleared on $dayString, $_temp0 after the event. Here’s what’s kept.';
  }

  @override
  String pastEventChatClearedOfYear(DateTime day, int days) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dayString = dayDateFormat.format(day);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'The chat was cleared on $dayString, $_temp0 after the event. Here’s what’s kept.';
  }

  @override
  String get homeComingUp => 'Coming up';

  @override
  String get homeSeeAll => 'See all';

  @override
  String get homeRsvpCant => 'Can’t';

  @override
  String get homeChangeRsvp => 'Change your RSVP';

  @override
  String pushEventNewTitle(String title) {
    return '$title';
  }

  @override
  String pushEventNewBody(String name, String when) {
    return '$name invited you. $when.';
  }

  @override
  String pushEventChangedTimeTitle(String title) {
    return '$title';
  }

  @override
  String pushEventChangedTimeBody(String name, String when) {
    return '$name moved it to $when.';
  }

  @override
  String pushEventChangedPlaceTitle(String title) {
    return '$title';
  }

  @override
  String pushEventChangedPlaceBody(String name, String when) {
    return '$name changed the place. $when.';
  }

  @override
  String pushEventChangedTimeAndPlaceTitle(String title) {
    return '$title';
  }

  @override
  String pushEventChangedTimeAndPlaceBody(String name, String when) {
    return '$name moved it to $when and changed the place.';
  }

  @override
  String pushEventCancelledTitle(String title) {
    return '$title';
  }

  @override
  String pushEventCancelledBody(String name) {
    return '$name cancelled it.';
  }

  @override
  String pushRsvpNudgeTitle(String title) {
    return '$title';
  }

  @override
  String pushRsvpNudgeBody(String name, String when) {
    return '$name nudged you to reply. $when.';
  }

  @override
  String pushSantaNudgeTitle(String title) {
    return '$title';
  }

  @override
  String pushSantaNudgeBody(String name) {
    return '$name nudged you about Secret Santa. Are you in?';
  }

  @override
  String pushSantaDrawnTitle(String title) {
    return '$title';
  }

  @override
  String get pushSantaDrawnBody =>
      'Names are drawn for Secret Santa. See who you got.';

  @override
  String pushReminderWeekTitle(String title) {
    return '$title';
  }

  @override
  String pushReminderWeekBody(String when) {
    return 'A week to go. $when.';
  }

  @override
  String pushReminderDayTitle(String title) {
    return '$title';
  }

  @override
  String pushReminderDayBody(String when) {
    return 'It’s tomorrow. $when.';
  }

  @override
  String pushReminderHoursTitle(String title) {
    return '$title';
  }

  @override
  String pushReminderHoursBody(String when) {
    return 'Starts in 2 hours. $when.';
  }

  @override
  String pushPollNewTitle(String title) {
    return '$title';
  }

  @override
  String pushPollNewBody(String name) {
    return '$name wants to find a date. Which days work for you?';
  }

  @override
  String pushPollNudgeTitle(String title) {
    return '$title';
  }

  @override
  String pushPollNudgeBody(String name) {
    return '$name nudged you to vote. Which days work for you?';
  }

  @override
  String pushPollPickedTitle(String title) {
    return '$title';
  }

  @override
  String pushPollPickedBody(String name, String when) {
    return '$name set the date. $when.';
  }

  @override
  String get notifyTitle => 'Stay in the loop';

  @override
  String notifyNote(String appName) {
    return 'Turn on notifications and $appName tells you when something needs you. You choose which ones in Settings.';
  }

  @override
  String get notifyRemindersTitle => 'Reminders before plans';

  @override
  String get notifyRemindersNote => 'A week, a day and 2 hours ahead.';

  @override
  String get notifyAnswersTitle => 'Answers and changes';

  @override
  String get notifyAnswersNote => 'When someone RSVPs or a plan moves.';

  @override
  String get notifyBirthdaysTitle => 'Birthdays';

  @override
  String get notifyBirthdaysNote => 'A heads-up before a friend’s big day.';

  @override
  String get notifyPaybacksTitle => 'Paybacks';

  @override
  String get notifyPaybacksNote => 'A nudge when you owe or get paid.';

  @override
  String get notifyTurnOn => 'Turn on notifications';

  @override
  String get notifyNotNow => 'Not now';

  @override
  String get inAppBannerNow => 'now';

  @override
  String get newEventSheetTitle => 'New event';

  @override
  String get newEventSheetSubtitle => 'Two ways to get it going.';

  @override
  String get newEventSheetSetADate => 'Set a date';

  @override
  String get newEventSheetSetADateNote =>
      'You pick the day. Friends say if they can make it.';

  @override
  String get newEventSheetPoll => 'Poll the group';

  @override
  String get newEventSheetPollNote =>
      'Offer a few days. Friends vote, then you pick.';

  @override
  String get pollFormTitle => 'Find a date';

  @override
  String get pollFormDaysHeading => 'Days to offer';

  @override
  String pollFormTileWeekday(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.E(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String pollFormTileMonth(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMM(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String pollFormDay(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMMEEEEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String pollFormRemoveDay(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMMEEEEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return 'Remove $dayString';
  }

  @override
  String get pollFormAddDay => 'Add a day';

  @override
  String get pollFormAdd => 'Add';

  @override
  String get pollFormTimeNote => 'The same for every day.';

  @override
  String pollFormSendTo(String groupName) {
    return 'Send poll to $groupName';
  }

  @override
  String get pollFormSend => 'Send poll';

  @override
  String get pollFormSentNote =>
      'Friends vote on the day. You pick when you’re ready.';

  @override
  String pollFormHint(int minDays, int maxDays) {
    String _temp0 = intl.Intl.pluralLogic(
      minDays,
      locale: localeName,
      other: '$minDays days',
      one: '1 day',
    );
    return 'Add a name and at least $_temp0. You can offer up to $maxDays.';
  }

  @override
  String get pollFormSendFailed =>
      'Couldn’t send the poll. Check your connection and try again.';

  @override
  String get pollFormDayPassed =>
      'One of the days is already over. Take it out and try again.';

  @override
  String get pollFormLoadFailedTitle => 'Couldn’t start a poll';

  @override
  String get pollFormLoadingLabel => 'Getting the poll ready';

  @override
  String get eventCardPollDay => '?';

  @override
  String eventCardPollLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Picking a day · $count to choose from',
      one: 'Picking a day · 1 to choose from',
    );
    return '$_temp0';
  }

  @override
  String get eventCardPollVote => 'Vote';

  @override
  String inboxPollNew(String name, String title) {
    return '$name wants to find a date for $title.';
  }

  @override
  String inboxPollNudge(String name, String title) {
    return '$name nudged you to vote on $title.';
  }

  @override
  String inboxPollPicked(String name, String title, String when) {
    return '$name set the date for $title: $when.';
  }

  @override
  String get inboxPollVote => 'Vote';

  @override
  String get pollAnswersTitle => 'Everyone’s answers';

  @override
  String pollAnswersAnswered(int answered, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      answered,
      locale: localeName,
      other: '$answered of $total have answered.',
      one: '1 of $total has answered.',
    );
    return '$_temp0';
  }

  @override
  String pollAnswersAhead(String day) {
    return '$day is ahead.';
  }

  @override
  String pollAnswersTiedTwo(String first, String second) {
    return '$first and $second are tied.';
  }

  @override
  String pollAnswersTiedMany(int count) {
    return '$count days are tied.';
  }

  @override
  String get pollAnswersNobodyCan => 'Nobody can make any day yet.';

  @override
  String pollAnswersLine(String answered, String standing) {
    return '$answered $standing';
  }

  @override
  String pollAnswersWeekday(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String pollAnswersDate(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String pollAnswersAllAt(String time) {
    return 'All $time';
  }

  @override
  String pollAnswersDaySpoken(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMMEEEEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String pollAnswersBestSpoken(String day) {
    return '$day, most can make it';
  }

  @override
  String get pollAnswersYou => 'You';

  @override
  String get pollAnswersCan => 'Can';

  @override
  String get pollAnswersCant => 'Can’t';

  @override
  String get pollAnswersNoAnswer => 'No answer yet';

  @override
  String get pollAnswersNoAnswerMark => '–';

  @override
  String get pollAnswersTotal => 'Can make it';

  @override
  String pollAnswersTotalSpoken(int count) {
    return '$count can make it';
  }

  @override
  String get pollAnswersLoadingLabel => 'Loading everyone’s answers';

  @override
  String get pollPickingChip => 'Picking a day';

  @override
  String get pollDayNotSet => 'Day not set yet';

  @override
  String pollDayNotSetAt(String time) {
    return 'Day not set yet · $time';
  }

  @override
  String get pollVoteHeading => 'Which days work for you?';

  @override
  String pollVoteHostPicks(String name) {
    return '$name picks the day once the votes are in.';
  }

  @override
  String get pollVoteHostPicksNoHost =>
      'The host picks the day once the votes are in.';

  @override
  String get pollVoteYours =>
      'Yours count too. Change any until you pick the day.';

  @override
  String get pollVoteStart => 'Answer each day. Your votes save as you tap.';

  @override
  String pollVoteLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count left to answer.',
      one: '1 left to answer.',
    );
    return '$_temp0';
  }

  @override
  String pollVoteAllAnswered(String name) {
    return 'All answered. $name picks the day and you’ll get the invite.';
  }

  @override
  String get pollVoteAllAnsweredNoHost =>
      'All answered. You’ll get the invite once the day is picked.';

  @override
  String get pollCan => 'Can';

  @override
  String get pollCant => 'Can’t';

  @override
  String pollWeekday(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String pollDayLabel(DateTime weekday, DateTime day) {
    final intl.DateFormat weekdayDateFormat = intl.DateFormat.EEEE(localeName);
    final String weekdayString = weekdayDateFormat.format(weekday);
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$weekdayString, $dayString';
  }

  @override
  String pollCanCount(int can, int total) {
    return '$can of $total can';
  }

  @override
  String pollCanCountMost(int can, int total) {
    return '$can of $total can · most so far';
  }

  @override
  String get pollAnswersLink => 'See everyone’s answers';

  @override
  String get pollPickHeading => 'Pick the day';

  @override
  String pollPickAnswered(int answered, int total) {
    return '$answered of $total have answered. You can pick whenever you’re ready.';
  }

  @override
  String get pollPick => 'Pick';

  @override
  String pollPickLabel(DateTime weekday, DateTime day) {
    final intl.DateFormat weekdayDateFormat = intl.DateFormat.EEEE(localeName);
    final String weekdayString = weekdayDateFormat.format(weekday);
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMd(localeName);
    final String dayString = dayDateFormat.format(day);

    return 'Pick $weekdayString, $dayString';
  }

  @override
  String pollNotAnswered(String name) {
    return '$name hasn’t answered';
  }

  @override
  String pollAsked(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Asked $days days ago',
      one: 'Asked yesterday',
      zero: 'Asked today',
    );
    return '$_temp0';
  }

  @override
  String pollPickTitle(DateTime weekday, DateTime day) {
    final intl.DateFormat weekdayDateFormat = intl.DateFormat.EEEE(localeName);
    final String weekdayString = weekdayDateFormat.format(weekday);
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMd(localeName);
    final String dayString = dayDateFormat.format(day);

    return 'Set it for $weekdayString, $dayString?';
  }

  @override
  String pollPickGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The $count friends who can make it are marked Going.',
      one: 'You’re marked Going.',
    );
    return '$_temp0';
  }

  @override
  String pollPickRestOne(String name) {
    return '$name is asked to reply.';
  }

  @override
  String pollPickRestTwo(String first, String second) {
    return '$first and $second are asked to reply.';
  }

  @override
  String get pollPickRestMany => 'The rest are asked to reply.';

  @override
  String pollPickBody(String going, String rest) {
    return '$going $rest Everyone is told the day.';
  }

  @override
  String pollPickBodyAll(String going) {
    return '$going Everyone is told the day.';
  }

  @override
  String get pollPickConfirm => 'Set the date';

  @override
  String get pollPickNotYet => 'Not yet';

  @override
  String pollPickDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Date set. $count friends are marked Going.',
      one: 'Date set. You’re marked Going.',
    );
    return '$_temp0';
  }

  @override
  String get pollPickFailed =>
      'Couldn’t set the date. Check your connection and try again.';

  @override
  String get pollPickDayPassed => 'That day is over now. Pick another one.';

  @override
  String get pollVoteFailed =>
      'Couldn’t save your vote. Check your connection and try again.';

  @override
  String get pollMenuSubtitle => 'Picking a day · You’re hosting';

  @override
  String get birthdaysHeading => 'Birthdays';

  @override
  String birthdayCountdown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count days',
      one: 'Tomorrow',
      zero: 'Today',
    );
    return '$_temp0';
  }

  @override
  String birthdayCountdownAfter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count days',
      one: 'tomorrow',
      zero: 'today',
    );
    return '$_temp0';
  }

  @override
  String crewBirthdayCountdownLabel(
    String name,
    DateTime date,
    String countdown,
  ) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$name’s birthday, $dateString, $countdown';
  }

  @override
  String homeBirthdayTitle(String name) {
    return '$name’s birthday';
  }

  @override
  String get homeBirthdayYours => 'Your birthday';

  @override
  String homeBirthdayDetail(DateTime weekday, String countdown) {
    final intl.DateFormat weekdayDateFormat = intl.DateFormat.EEEE(localeName);
    final String weekdayString = weekdayDateFormat.format(weekday);

    return '$weekdayString · $countdown';
  }

  @override
  String memberOwnerOf(String groupName) {
    return 'Owner of $groupName';
  }

  @override
  String memberIn(String groupName) {
    return 'In $groupName';
  }

  @override
  String get memberBirthdayLabel => 'Birthday';

  @override
  String memberBirthdayLine(DateTime weekday, DateTime date, String countdown) {
    final intl.DateFormat weekdayDateFormat = intl.DateFormat.EEEE(localeName);
    final String weekdayString = weekdayDateFormat.format(weekday);
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$weekdayString, $dateString · $countdown';
  }

  @override
  String memberMoreLabel(String name) {
    return 'More for $name';
  }

  @override
  String memberBlockAction(String name) {
    return 'Block $name';
  }

  @override
  String memberBlockActionDetail(String name) {
    return 'Hide $name’s chat messages from you.';
  }

  @override
  String memberReportAction(String name) {
    return 'Report $name';
  }

  @override
  String memberReportActionDetail(String appName) {
    return 'Tell the $appName team about a problem.';
  }

  @override
  String memberBlockTitle(String name) {
    return 'Block $name?';
  }

  @override
  String memberBlockMessage(String name, String groupName) {
    return 'You won’t see $name’s chat messages, and $name isn’t told. You both stay in $groupName and still see the same events. You can unblock from $name’s profile any time.';
  }

  @override
  String memberBlockedTitle(String name) {
    return 'You blocked $name';
  }

  @override
  String get memberBlockedMessage => 'Their chat messages are hidden for you.';

  @override
  String get memberUnblock => 'Unblock';

  @override
  String memberBlockFailed(String name) {
    return 'Couldn’t block $name. Check your connection and try again.';
  }

  @override
  String memberUnblockFailed(String name) {
    return 'Couldn’t unblock $name. Check your connection and try again.';
  }

  @override
  String memberReportTitle(String name) {
    return 'Report $name?';
  }

  @override
  String memberReportMessage(String appName, String name) {
    return 'The $appName team will take a look. $name isn’t told.';
  }

  @override
  String get memberReported => 'Reported. Thanks for telling us.';

  @override
  String get memberReportFailed =>
      'Couldn’t send the report. Check your connection and try again.';

  @override
  String get memberGoneTitle => 'Not in your group anymore';

  @override
  String get memberGoneMessage => 'They can come back with a new invite.';

  @override
  String get memberLoadFailedTitle => 'Couldn’t load this profile';

  @override
  String get memberLoadFailedMessage => 'Check your connection and try again.';

  @override
  String get manageTitle => 'Group settings';

  @override
  String get manageOpenLabel => 'Group settings';

  @override
  String manageYouOwn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return 'You own this group · $_temp0';
  }

  @override
  String manageOwnedBy(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return '$name owns this group · $_temp0';
  }

  @override
  String get manageGroupName => 'Group name';

  @override
  String get manageGroupPhoto => 'Group photo';

  @override
  String get manageAddPhoto => 'Add';

  @override
  String get manageChangePhoto => 'Change';

  @override
  String get manageTransfer => 'Transfer ownership';

  @override
  String get manageTransferDetail => 'Hand the group to another member.';

  @override
  String get manageLeave => 'Leave group';

  @override
  String get manageLeaveOwnerDetail => 'Transfer ownership first.';

  @override
  String get manageDelete => 'Delete group';

  @override
  String get manageDeleteOwedDetail => 'Settle up first.';

  @override
  String manageDeleteTitle(String groupName) {
    return 'Delete $groupName?';
  }

  @override
  String get manageDeleteMessage =>
      'It’s gone for everyone, right away: its events, chats, bring lists and Secret Santa. This can’t be undone.';

  @override
  String manageDeleteFailed(String groupName) {
    return 'Couldn’t delete $groupName. Check your connection and try again.';
  }

  @override
  String get manageOwnerHeading => 'Owner';

  @override
  String get manageOnlyOwner =>
      'Only the owner can rename the group, change its photo or remove members.';

  @override
  String get manageRemove => 'Remove';

  @override
  String get manageRemoving => 'Removing';

  @override
  String manageRemoveLabel(String name) {
    return 'Remove $name';
  }

  @override
  String manageRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String manageRemoveMessage(String name, String groupName) {
    return '$name loses $groupName’s events and chats right away and can only come back with a new invite. Anything $name owes or is owed stays on the books until it’s settled.';
  }

  @override
  String manageRemoveFailed(String name) {
    return 'Couldn’t remove $name. Check your connection and try again.';
  }

  @override
  String manageLeaveTitle(String groupName) {
    return 'Leave $groupName?';
  }

  @override
  String get manageLeaveMessage =>
      'You lose its events and chats right away and can only come back with a new invite. Anything you owe or are owed stays on the books until it’s settled.';

  @override
  String manageLeaveFailed(String groupName) {
    return 'Couldn’t leave $groupName. Check your connection and try again.';
  }

  @override
  String manageTransferMessage(String groupName) {
    return 'Pick who runs $groupName next. You stay in the group as a member.';
  }

  @override
  String manageTransferTo(String name) {
    return 'Make $name the owner';
  }

  @override
  String get manageTransferPickFirst => 'Pick a member';

  @override
  String manageTransferred(String name, String groupName) {
    return '$name owns $groupName now';
  }

  @override
  String get manageTransferFailed =>
      'Couldn’t transfer ownership. Check your connection and try again.';

  @override
  String get manageRenameTitle => 'Rename group';

  @override
  String get manageRenameSave => 'Save';

  @override
  String get manageRenameFailed =>
      'Couldn’t rename the group. Check your connection and try again.';

  @override
  String get managePhotoTake => 'Take photo';

  @override
  String get managePhotoChoose => 'Choose photo';

  @override
  String get managePhotoRemove => 'Remove photo';

  @override
  String get managePhotoFailed =>
      'Couldn’t save the photo. Check your connection and try again.';

  @override
  String managePhotoLabel(String groupName) {
    return 'Photo of $groupName';
  }

  @override
  String get manageNotOwner => 'Only the owner can do that now.';

  @override
  String manageMemberGone(String name) {
    return '$name isn’t in the group anymore.';
  }

  @override
  String get manageLoadFailedTitle => 'Couldn’t load group settings';

  @override
  String get manageLoadFailedMessage => 'Check your connection and try again.';

  @override
  String get inviteNewCode => 'Make a new link';

  @override
  String get inviteNewCodeTitle => 'Make a new link?';

  @override
  String get inviteNewCodeMessage =>
      'The old QR, code and link stop working right away. Friends who already joined aren’t affected.';

  @override
  String get inviteNewCodeConfirm => 'Make a new link';

  @override
  String get inviteNewCodeMade => 'New link made. The old one no longer works.';

  @override
  String get inviteNewCodeFailed =>
      'Couldn’t make a new link. Check your connection and try again.';

  @override
  String pushBirthdayTitle(String name) {
    return '$name’s birthday';
  }

  @override
  String pushBirthdayBody(String name) {
    return '$name’s birthday is a week from today.';
  }

  @override
  String inboxBirthday(String name) {
    return '$name’s birthday is in a week.';
  }

  @override
  String get memberCancel => 'Cancel';

  @override
  String get manageRenameSaving => 'Saving';

  @override
  String crewBirthdayDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String crewBirthdayYoursLabel(DateTime date, String countdown) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Your birthday, $dateString, $countdown';
  }

  @override
  String get inviteNewCodeCancel => 'Cancel';

  @override
  String get manageAddPhotoLabel => 'Add a group photo';

  @override
  String get manageChangePhotoLabel => 'Change the group photo';

  @override
  String pushChatMessageTitle(String title) {
    return '$title';
  }

  @override
  String pushChatMessageBody(String name, String message) {
    return '$name: $message';
  }

  @override
  String pushChatReactionLikeTitle(String title) {
    return '$title';
  }

  @override
  String pushChatReactionLikeBody(String name, String message) {
    return '$name liked: $message';
  }

  @override
  String pushChatReactionLoveTitle(String title) {
    return '$title';
  }

  @override
  String pushChatReactionLoveBody(String name, String message) {
    return '$name loved: $message';
  }

  @override
  String pushChatReactionDislikeTitle(String title) {
    return '$title';
  }

  @override
  String pushChatReactionDislikeBody(String name, String message) {
    return '$name disliked: $message';
  }

  @override
  String pushChatReactionHahaTitle(String title) {
    return '$title';
  }

  @override
  String pushChatReactionHahaBody(String name, String message) {
    return '$name laughed at: $message';
  }

  @override
  String pushChatReactionWowTitle(String title) {
    return '$title';
  }

  @override
  String pushChatReactionWowBody(String name, String message) {
    return '$name was amazed by: $message';
  }

  @override
  String pushChatReactionQuestionTitle(String title) {
    return '$title';
  }

  @override
  String pushChatReactionQuestionBody(String name, String message) {
    return '$name questioned: $message';
  }

  @override
  String pushChatMentionTitle(String title) {
    return '$title';
  }

  @override
  String pushChatMentionBody(String name, String message) {
    return '$name mentioned you: $message';
  }

  @override
  String pushCrewMessageTitle(String title) {
    return '$title';
  }

  @override
  String pushCrewMessageBody(String name, String message) {
    return '$name: $message';
  }

  @override
  String pushCrewHeadcountTitle(String title) {
    return '$title';
  }

  @override
  String pushCrewHeadcountBody(String name, String message) {
    return '$name asked who’s free: $message';
  }

  @override
  String pushChatPollTitle(String title) {
    return '$title';
  }

  @override
  String pushChatPollBody(String name, String message) {
    return '$name started a poll: $message';
  }

  @override
  String inboxChatMessage(int others, String name, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      others,
      locale: localeName,
      other: '$name and $others others wrote in the $title chat.',
      one: '$name and 1 other wrote in the $title chat.',
      zero: '$name wrote in the $title chat.',
    );
    return '$_temp0';
  }

  @override
  String inboxCrewMessage(int others, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      others,
      locale: localeName,
      other: '$name and $others others wrote in the crew chat.',
      one: '$name and 1 other wrote in the crew chat.',
      zero: '$name wrote in the crew chat.',
    );
    return '$_temp0';
  }

  @override
  String get crewChatTitle => 'Crew chat';

  @override
  String get crewChatNotice => 'Messages clear after a year';

  @override
  String crewChatSayHi(String groupName) {
    return 'Say hi to $groupName';
  }

  @override
  String get crewChatEmptyMessage =>
      'Everyone in the group can read this chat. Messages clear after a year.';

  @override
  String get crewChatAskWhosFree => 'Ask who’s free';

  @override
  String crewChatCardSender(String name) {
    return '$name:';
  }

  @override
  String get chatTitle => 'Chat';

  @override
  String get chatMute => 'Mute this chat';

  @override
  String get chatUnmute => 'Unmute this chat';

  @override
  String chatClearsAfter(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Chat clears $days days after the event',
      one: 'Chat clears 1 day after the event',
    );
    return '$_temp0';
  }

  @override
  String chatClearsIn(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Chat clears in $days days',
      one: 'Chat clears in 1 day',
      zero: 'Chat clears today',
    );
    return '$_temp0';
  }

  @override
  String get chatMuted => 'Muted';

  @override
  String get chatNew => 'New';

  @override
  String get chatNewLabel => 'New messages';

  @override
  String get chatToday => 'Today';

  @override
  String chatFriendLine(String name, String time) {
    return '$name · $time';
  }

  @override
  String get chatYou => 'You';

  @override
  String get chatWaiting => 'Waiting to send';

  @override
  String get chatNotSent => 'Not sent. Tap to retry.';

  @override
  String get chatReportedMessage => 'You reported this message';

  @override
  String chatUnknownKind(String appName) {
    return 'Update $appName to see this';
  }

  @override
  String get chatComposerPlaceholder => 'Message';

  @override
  String get chatSend => 'Send';

  @override
  String chatMessageTooLong(int max) {
    return 'Keep it to $max characters.';
  }

  @override
  String get chatEmptyTitle => 'No messages yet';

  @override
  String chatEmptyMessage(String groupName) {
    return 'Sort out rides, snacks and who’s bringing what. Everyone in $groupName can see this chat.';
  }

  @override
  String get chatOfflineDetail => 'Messages send later';

  @override
  String get chatMenuLabel => 'Message actions';

  @override
  String get chatCopy => 'Copy';

  @override
  String get chatReport => 'Report';

  @override
  String get chatDelete => 'Delete';

  @override
  String get chatPlanBring => 'Add to bring list';

  @override
  String get chatPlanSplit => 'Split it';

  @override
  String get chatPlanEvent => 'Make an event';

  @override
  String get chatPlanPoll => 'Start a date poll';

  @override
  String get chatBringTitle => 'Add to the bring list';

  @override
  String chatBringFromYours(String text) {
    return 'From your message “$text”';
  }

  @override
  String chatBringFromTheirs(String name, String text) {
    return 'From $name’s message “$text”';
  }

  @override
  String get chatBringNeeded => 'What’s needed';

  @override
  String get chatBringIt => 'I’m bringing it';

  @override
  String chatBringWillShow(String item) {
    return 'You’ll show as bringing $item.';
  }

  @override
  String chatBringSwapOn(String item, String mine) {
    return 'You’ll bring $item instead of $mine.';
  }

  @override
  String chatBringSwap(String mine) {
    return 'You’re bringing $mine. Turn this on to swap.';
  }

  @override
  String get chatBringLeaveOpen => 'It goes on the list as open.';

  @override
  String get chatBringOpenNote =>
      'It goes on the list as open, so anyone can claim it in one tap.';

  @override
  String chatBringAdd(String item) {
    return 'Add $item';
  }

  @override
  String get chatBringAdding => 'Adding…';

  @override
  String chatBringFoot(String event) {
    return 'It goes on $event’s list, and the chat shows a line.';
  }

  @override
  String get chatPlanGone => 'That message is gone, so nothing was added.';

  @override
  String chatMadeBring(String name, String item) {
    return '$name added $item to the bring list';
  }

  @override
  String chatMadeBringNone(String name) {
    return '$name added something to the bring list';
  }

  @override
  String chatMadeCost(String name, String cost, int count) {
    return '$name split $cost among $count';
  }

  @override
  String chatMadeCostWhat(String amount, String note) {
    return '$amount for $note';
  }

  @override
  String chatMadeCostNone(String name) {
    return '$name split a cost';
  }

  @override
  String chatMadeEvent(String name, String title, String when) {
    return '$name made $title, $when';
  }

  @override
  String chatMadeEventNoDay(String name, String title) {
    return '$name made $title';
  }

  @override
  String chatMadeEventNone(String name) {
    return '$name made an event';
  }

  @override
  String chatMadeWhenSoon(DateTime day, String time) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.E(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString at $time';
  }

  @override
  String chatMadeDaySoon(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.E(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String chatMadePoll(String name, String title) {
    return '$name started a date poll for $title';
  }

  @override
  String chatMadePollNone(String name) {
    return '$name started a date poll';
  }

  @override
  String get chatSuggestEvent => 'Make it an event';

  @override
  String get chatSuggestNotNow => 'Not now';

  @override
  String get chatSuggestOnlyYou => 'Suggestions, only you see these';

  @override
  String get chatCopied => 'Message copied';

  @override
  String get chatReply => 'Reply';

  @override
  String chatReplyingTo(String name) {
    return 'Replying to $name';
  }

  @override
  String get chatReplyingToYourself => 'Replying to yourself';

  @override
  String get chatStopReplying => 'Stop replying';

  @override
  String chatQuoteGoTo(String name) {
    return 'Go to $name’s message';
  }

  @override
  String get chatQuoteGoToYours => 'Go to your message';

  @override
  String get chatQuoteDeleted => 'Message deleted';

  @override
  String get chatQuoteHidden => 'Message hidden';

  @override
  String get chatMentionListLabel => 'People in this chat';

  @override
  String get chatMentionGoing => 'Going';

  @override
  String get chatMentionMaybe => 'Maybe';

  @override
  String get chatMentionCantGo => 'Can’t go';

  @override
  String get chatMentionNoReply => 'No reply yet';

  @override
  String chatNewBelow(int count) {
    return '$count new';
  }

  @override
  String get chatBackToNewest => 'Back to newest';

  @override
  String get chatReactLabel => 'React';

  @override
  String get chatReactionLike => 'Like';

  @override
  String get chatReactionLove => 'Love';

  @override
  String get chatReactionDislike => 'Dislike';

  @override
  String get chatReactionHaha => 'Ha ha';

  @override
  String get chatReactionWow => 'Wow';

  @override
  String get chatReactionQuestion => 'Question';

  @override
  String get chatReactOffline =>
      'You’re offline. Reactions come back when you are.';

  @override
  String get chatReactFailed =>
      'Couldn’t save your reaction. Check your connection and try again.';

  @override
  String chatReactionCount(int count) {
    return '$count';
  }

  @override
  String chatReactionCountMore(int max) {
    return '$max+';
  }

  @override
  String chatReactionBadgeLabel(String reaction, int count) {
    return '$reaction, $count';
  }

  @override
  String chatReactionBadgeLabelYours(String reaction, int count) {
    return '$reaction, $count, including you';
  }

  @override
  String get chatWhoReactedTitle => 'Reactions';

  @override
  String chatWhoReactedOn(String name, String message) {
    return 'On $name’s “$message”';
  }

  @override
  String chatWhoReactedOnYours(String message) {
    return 'On your “$message”';
  }

  @override
  String chatWhoReactedAll(int count) {
    return 'All $count';
  }

  @override
  String chatWhoReactedAllLabel(int count) {
    return 'All, $count';
  }

  @override
  String get chatWhoReactedTakeBack => 'Tap to take back';

  @override
  String get chatDeleteTitle => 'Delete this message?';

  @override
  String get chatDeleteMessage =>
      'It’s removed for everyone in the chat. This can’t be undone.';

  @override
  String get chatDeleteConfirm => 'Delete message';

  @override
  String get chatSheetCancel => 'Cancel';

  @override
  String get chatReportTitle => 'Report this message?';

  @override
  String chatReportMessage(String appName, String name) {
    return 'It’s hidden for you right away and sent to the $appName team to review. $name isn’t told who reported it.';
  }

  @override
  String get chatReportConfirm => 'Report message';

  @override
  String chatLineMovedTime(String name, String when) {
    return '$name moved the time to $when';
  }

  @override
  String chatLineMovedPlace(String name, String place) {
    return '$name moved it to $place';
  }

  @override
  String chatLineMovedTimeAndPlace(String name, String when, String place) {
    return '$name moved it to $when, at $place';
  }

  @override
  String chatLineChangedPlace(String name) {
    return '$name changed the place';
  }

  @override
  String chatLineMovedTimeChangedPlace(String name, String when) {
    return '$name moved the time to $when and changed the place';
  }

  @override
  String chatLineCancelled(String name) {
    return '$name cancelled the event';
  }

  @override
  String chatLinePicked(String name, String when) {
    return '$name picked $when';
  }

  @override
  String get chatLoadFailedTitle => 'Couldn’t load this chat';

  @override
  String get chatNotFoundTitle => 'Couldn’t find this chat';

  @override
  String get chatSendFailed =>
      'Couldn’t send your message. Check your connection and try again.';

  @override
  String get chatSendCancelled =>
      'Couldn’t send your message. This event was cancelled.';

  @override
  String get chatSendRefused =>
      'Couldn’t send your message. Some of its characters can’t be shown.';

  @override
  String get chatDeleteFailed =>
      'Couldn’t delete the message. Check your connection and try again.';

  @override
  String get chatReportFailed =>
      'Couldn’t send the report. Check your connection and try again.';

  @override
  String get chatMessageGone => 'That message was already deleted.';

  @override
  String get chatMuteFailed =>
      'Couldn’t mute this chat. Check your connection and try again.';

  @override
  String get chatUnmuteFailed =>
      'Couldn’t unmute this chat. Check your connection and try again.';

  @override
  String get chatCardTitle => 'Chat';

  @override
  String chatCardLast(String name, String text) {
    return '$name: $text';
  }

  @override
  String get chatCardEmpty => 'No messages yet';

  @override
  String chatCardNewLabel(int count) {
    return '$count new';
  }

  @override
  String pushExpenseNewTitle(String title) {
    return '$title';
  }

  @override
  String pushExpenseNewBody(
    String name,
    String amount,
    String note,
    String share,
  ) {
    return '$name added $amount for $note. Your share is $share.';
  }

  @override
  String pushBalancePaidByDebtorTitle(String name) {
    return '$name paid you back';
  }

  @override
  String pushBalancePaidByDebtorBody(String name, String amount) {
    return '$name marked the $amount they owed you as paid.';
  }

  @override
  String pushBalancePaidByCreditorTitle(String name) {
    return '$name marked it paid';
  }

  @override
  String pushBalancePaidByCreditorBody(String name, String amount) {
    return '$name marked the $amount you owed them as paid.';
  }

  @override
  String pushBalanceNudgeTitle(String name) {
    return '$name nudged you';
  }

  @override
  String pushBalanceNudgeBody(String name, String amount) {
    return 'You owe $name $amount. Pay them back when you can.';
  }

  @override
  String pushGuestGoingTitle(String title) {
    return '$title';
  }

  @override
  String pushGuestGoingBody(String name) {
    return '$name is going.';
  }

  @override
  String pushGuestMaybeTitle(String title) {
    return '$title';
  }

  @override
  String pushGuestMaybeBody(String name) {
    return '$name might come.';
  }

  @override
  String pushGuestCantGoTitle(String title) {
    return '$title';
  }

  @override
  String pushGuestCantGoBody(String name) {
    return '$name can\'t make it.';
  }

  @override
  String pushSlotRemovedTitle(String title) {
    return '$title';
  }

  @override
  String pushSlotRemovedBody(String name, String label) {
    return '$name took $label off the bring list.';
  }

  @override
  String pushNudgeTitle(String title) {
    return '$title';
  }

  @override
  String pushNudgeSoonTitle(String title, String days) {
    return '$title is in $days days';
  }

  @override
  String pushNudgeTomorrowTitle(String title) {
    return '$title is tomorrow';
  }

  @override
  String pushNudgeTodayTitle(String title) {
    return '$title is today';
  }

  @override
  String pushNudgeAnswerBody(String name) {
    return '$name is checking who’s in. Are you going?';
  }

  @override
  String pushNudgePayNoteBody(String name, String note) {
    return '$name sent a reminder about $note. Open Rounds to see your share.';
  }

  @override
  String pushNudgePayBody(String name) {
    return '$name sent a reminder about your share. Open Rounds to see it.';
  }

  @override
  String pushNudgeAnswerAndPayBody(String name) {
    return '$name is checking who’s in and about your share. Are you going?';
  }

  @override
  String pushNudgePayAndBringBody(String name) {
    return '$name is checking in about your share and the bring list.';
  }

  @override
  String pushNudgeBringOneBody(String label) {
    return '$label still needs someone. Can you bring it?';
  }

  @override
  String pushNudgeBringTwoBody(String label, String label2) {
    return '$label and $label2 still need someone. Can you bring one?';
  }

  @override
  String pushNudgeBringMoreBody(String label, String label2) {
    return '$label, $label2 and more still need someone. Can you bring one?';
  }

  @override
  String get pushNudgeAutoAnswerBody =>
      'You haven’t answered yet. Are you going?';

  @override
  String get pushNudgeAutoPayBody =>
      'Your share is still open. Open Rounds to see it.';

  @override
  String get pushNudgeAutoAnswerAndPayBody =>
      'You haven’t answered yet, and your share is still open. Are you going?';

  @override
  String get pushNudgeAutoPayAndBringBody =>
      'Your share and the bring list are waiting on you. Open Rounds to see them.';

  @override
  String inboxExpenseNew(
    String name,
    String amount,
    String note,
    String title,
    String share,
  ) {
    return '$name added $amount for $note at $title. Your share is $share.';
  }

  @override
  String inboxBalancePaidByDebtor(String name, String amount) {
    return '$name marked the $amount they owed you as paid.';
  }

  @override
  String inboxBalancePaidByCreditor(String name, String amount) {
    return '$name marked the $amount you owed them as paid.';
  }

  @override
  String inboxBalanceNudge(String name, String amount) {
    return '$name nudged you about $amount.';
  }

  @override
  String get calendarFeedBack => 'Settings';

  @override
  String get calendarFeedTitle => 'Calendar feed';

  @override
  String calendarFeedIntro(String appName) {
    return 'Your $appName plans in the calendar you already use. It keeps itself up to date.';
  }

  @override
  String get calendarFeedLinkTitle => 'Your private link';

  @override
  String get calendarFeedLinkLabel => 'Your private calendar link';

  @override
  String get calendarFeedCopyLabel => 'Copy your private calendar link';

  @override
  String get calendarFeedAddApple => 'Add to Apple Calendar';

  @override
  String get calendarFeedAddGoogle => 'Add to Google Calendar';

  @override
  String get calendarFeedGoogleDelay =>
      'Google Calendar can take up to a day to show changes.';

  @override
  String get calendarFeedOpenFailed =>
      'Couldn’t open the calendar. Copy the link and add it there instead.';

  @override
  String get calendarFeedWhatsIn => 'What’s in it';

  @override
  String get calendarFeedEvents => 'Events';

  @override
  String get calendarFeedEventsDetail => 'Everything you haven’t said no to.';

  @override
  String get calendarFeedAlways => 'Always';

  @override
  String get calendarFeedBirthdays => 'Friends’ birthdays';

  @override
  String get calendarFeedBirthdaysDetail => 'One all-day entry each.';

  @override
  String get calendarFeedBirthdaysFailed =>
      'Couldn’t save that. Check your connection and try again.';

  @override
  String get calendarFeedPrivate =>
      'Anyone with this link can see your plans, so keep it to yourself.';

  @override
  String get calendarFeedNewLink => 'Make a new link';

  @override
  String get calendarFeedNewLinkTitle => 'Make a new link?';

  @override
  String get calendarFeedNewLinkMessage =>
      'The old link stops working right away. Any calendar that uses it stops updating until you add the new one.';

  @override
  String get calendarFeedNewLinkConfirm => 'Make a new link';

  @override
  String get calendarFeedNewLinkCancel => 'Cancel';

  @override
  String get calendarFeedNewLinkMaking => 'Making a new link';

  @override
  String get calendarFeedNewLinkMade =>
      'New link made. The old one no longer works.';

  @override
  String get calendarFeedNewLinkFailed =>
      'Couldn’t make a new link. Check your connection and try again.';

  @override
  String get calendarFeedLoadFailedTitle => 'Couldn’t load your calendar feed';

  @override
  String get calendarFeedLoadFailedMessage =>
      'Check your connection and try again.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsBack => 'Profile';

  @override
  String get settingsNotifyHeading => 'Notify me about';

  @override
  String get settingsEventReminders => 'Event reminders';

  @override
  String get settingsEventRemindersDetail => 'Before plans you’re going to.';

  @override
  String get settingsRsvpNudges => 'RSVP nudges';

  @override
  String get settingsRsvpNudgesDetail =>
      'When a host is waiting on your answer.';

  @override
  String get settingsChatMessages => 'Chat messages';

  @override
  String get settingsChatMessagesDetail => 'New messages in an event’s chat.';

  @override
  String get settingsBalanceReminders => 'Balance reminders';

  @override
  String get settingsBalanceRemindersDetail =>
      'When you owe, or someone pays you.';

  @override
  String get settingsLeadHeading => 'Remind me before an event';

  @override
  String get settingsLeadLabel => 'Reminder times';

  @override
  String get settingsLeadWeek => '1 week';

  @override
  String get settingsLeadDay => '1 day';

  @override
  String get settingsLeadHours => '2 hours';

  @override
  String get settingsAppearanceHeading => 'Appearance';

  @override
  String get settingsAppearanceAutomatic => 'Automatic';

  @override
  String get settingsAppearanceLight => 'Light';

  @override
  String get settingsAppearanceDark => 'Dark';

  @override
  String get settingsAppearanceNote => 'Automatic matches your phone.';

  @override
  String get settingsAppIcon => 'App icon';

  @override
  String get appIconBack => 'Settings';

  @override
  String get appIconTitle => 'App icon';

  @override
  String appIconIntro(String appName) {
    return 'How $appName looks on your Home Screen. Only your phone changes.';
  }

  @override
  String get appIconStandard => 'Standard';

  @override
  String get appIconStandardDetail => 'The one everyone has';

  @override
  String get appIconCoral => 'Coral';

  @override
  String get appIconMono => 'Mono';

  @override
  String get appIconParty => 'Party';

  @override
  String get appIconDaylight => 'Daylight';

  @override
  String get appIconMidnight => 'Midnight';

  @override
  String appIconOnNow(String name) {
    return '$name, on now';
  }

  @override
  String appIconFoot(String group) {
    return 'All but Standard come with Rounds+ in $group. If it ends, your icon goes back to Standard.';
  }

  @override
  String get appIconFailed => 'Couldn’t change your icon.';

  @override
  String get appIconLoadFailedTitle => 'Couldn’t load your icons';

  @override
  String get appIconLoadFailedMessage => 'Check your connection and try again.';

  @override
  String get settingsCalendarFeed => 'Calendar feed';

  @override
  String get settingsCalendarFeedDetail =>
      'See your plans in Apple or Google Calendar.';

  @override
  String get settingsHelp => 'Help and contact';

  @override
  String settingsHelpDetail(String appName) {
    return 'Email the $appName team.';
  }

  @override
  String get settingsPrivacy => 'Privacy policy';

  @override
  String get settingsTerms => 'Terms';

  @override
  String get settingsOpenFailed => 'Couldn’t open that.';

  @override
  String get settingsSignOut => 'Sign out';

  @override
  String get settingsDeleteAccount => 'Delete account';

  @override
  String settingsFooter(String appName, String version) {
    return '$appName $version';
  }

  @override
  String settingsFooterSignedIn(String appName, String version, String email) {
    return '$appName $version · signed in as $email';
  }

  @override
  String settingsPushesOffTitle(String appName) {
    return 'Pushes are off for $appName';
  }

  @override
  String get settingsPushesOffDetail =>
      'Your choices below are kept for when you turn them on.';

  @override
  String get settingsPushesTurnOn => 'Turn on';

  @override
  String get settingsSaveFailed => 'Couldn’t save that change.';

  @override
  String get settingsOfflineDetail => 'Change these when you’re back';

  @override
  String get settingsPrefsLoadFailedTitle => 'Couldn’t load your choices';

  @override
  String get settingsPrefsLoadFailedMessage =>
      'Check your connection and try again.';

  @override
  String get settingsSignOutTitle => 'Sign out?';

  @override
  String get settingsSignOutBody =>
      'Nothing is deleted. You’ll sign back in with your email or with Apple.';

  @override
  String get settingsSignOutBodyEmail =>
      'Nothing is deleted. You’ll sign back in with your email.';

  @override
  String get settingsSignOutConfirm => 'Sign out';

  @override
  String get settingsSignOutFailed =>
      'Couldn’t sign out. You’re still signed in.';

  @override
  String get settingsCancel => 'Cancel';

  @override
  String get settingsDeleteTitle => 'Delete your account?';

  @override
  String settingsDeleteBody(String group) {
    return 'Your profile, pay links, RSVPs and chat messages are removed and you leave $group. Anything you owe or are owed stays on the group’s books until it’s settled. This can’t be undone.';
  }

  @override
  String settingsDeleteBodySoleOwner(String group) {
    return 'Your profile, pay links, RSVPs and chat messages are removed, and $group is deleted with its plans, chat and costs, since nobody else is in it. This can’t be undone.';
  }

  @override
  String get settingsDeleteConfirm => 'Delete account';

  @override
  String get settingsDeleting => 'Deleting account';

  @override
  String get settingsDeleteFailed =>
      'Couldn’t delete your account. Nothing was removed.';

  @override
  String settingsOwnerTitle(String group) {
    return 'Give $group to someone else first';
  }

  @override
  String settingsOwnerBody(String group) {
    return 'You own $group. Transfer it in the group’s settings, then you can delete your account.';
  }

  @override
  String get settingsOwnerConfirm => 'Open group settings';

  @override
  String get youEdit => 'Edit';

  @override
  String get youPayHeading => 'How friends pay you';

  @override
  String get youPayNotAdded => 'Not added';

  @override
  String get youPayAdd => 'Add';

  @override
  String youGroupLine(int count, String owner) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: 'Just you so far',
    );
    return '$_temp0 · $owner owns it';
  }

  @override
  String youGroupLineYours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: 'Just you so far',
    );
    return '$_temp0 · You own it';
  }

  @override
  String get youSettings => 'Settings';

  @override
  String get youSettingsDetail => 'Notifications, calendar feed, account';

  @override
  String get youLoadFailedTitle => 'Couldn’t load your profile';

  @override
  String get youLoadFailedMessage => 'Check your connection and try again.';

  @override
  String get editProfileTitle => 'Edit profile';

  @override
  String get editProfileSave => 'Save';

  @override
  String get editProfileSaving => 'Saving';

  @override
  String get editProfilePhotoLabel => 'Change your photo';

  @override
  String get editProfileRemindersTitle => 'Birthday reminders';

  @override
  String get editProfileRemindersDetail =>
      'Your group gets a heads-up a week before.';

  @override
  String get editProfilePayNote => 'Only people in your group can see these.';

  @override
  String get editProfileSaveFailed =>
      'Couldn’t save your profile. Check your connection and try again.';

  @override
  String get editProfileLoadFailedTitle => 'Couldn’t load your profile';

  @override
  String get editProfileLoadFailedMessage =>
      'Check your connection and try again.';

  @override
  String get bringTitle => 'Bring list';

  @override
  String get bringLineEmpty =>
      'Add what’s needed. Anyone can, and friends each claim one thing.';

  @override
  String bringLine(int claimed, int total) {
    return '$claimed of $total claimed. One thing each, so it all gets covered.';
  }

  @override
  String bringLineMine(int claimed, int total, String label) {
    return '$claimed of $total claimed. You’re bringing $label.';
  }

  @override
  String bringLineHost(int claimed, int total) {
    return '$claimed of $total claimed. You’re hosting, so you can remove anything.';
  }

  @override
  String get bringFoot =>
      'Anyone can add something. You can take back what you added until a friend claims it.';

  @override
  String get bringFootMine =>
      'One thing each. Undo yours if you’d rather bring something else.';

  @override
  String get bringFootHost =>
      'Removing something a friend has claimed tells them.';

  @override
  String get bringEmptyTitle => 'Nothing on the list yet';

  @override
  String get bringEmptyFoot =>
      'Turkey, two sides, dessert, drinks. Or a ride, or a board game.';

  @override
  String get bringAdd => 'Add';

  @override
  String get bringAddHint => 'What’s needed?';

  @override
  String get bringAddNote => 'Type it, then press return.';

  @override
  String bringRemoveTitle(String label) {
    return 'Remove $label?';
  }

  @override
  String bringRemoveBody(String name) {
    return '$name will be told.';
  }

  @override
  String get bringRemoveBodySomeone => 'Whoever claimed it will be told.';

  @override
  String get bringRemoveConfirm => 'Remove';

  @override
  String get bringRemoveKeep => 'Keep it';

  @override
  String get bringAlreadyClaimed =>
      'You’re already bringing something. Undo it first.';

  @override
  String get bringOff => 'The host switched the bring list off.';

  @override
  String get bringCancelled => 'This event was cancelled.';

  @override
  String get bringGone => 'That’s no longer on the list.';

  @override
  String get bringNotYours => 'Only the host can remove that now.';

  @override
  String get bringFull => 'The list is full.';

  @override
  String get bringBadLabel => 'That’s too long for the list.';

  @override
  String get bringLoadFailedTitle => 'Couldn’t load the bring list';

  @override
  String get bringLoadFailedMessage =>
      'Check your connection and try again. Nothing has been lost.';

  @override
  String get bringOffTitle => 'The bring list is off';

  @override
  String get bringOffMessage => 'The host switched it off for this event.';

  @override
  String get bringNotFoundTitle => 'Couldn’t find this bring list';

  @override
  String get bringNotFoundMessage =>
      'It may be for a group you’re not in any more.';

  @override
  String get bringCancelledTitle => 'This event was cancelled';

  @override
  String get bringCancelledMessage => 'Its bring list went with it.';

  @override
  String invitePreviewInvitedBy(String name) {
    return '$name invited you to';
  }

  @override
  String invitePreviewMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count friends are already here',
      one: '1 friend is already here',
    );
    return '$_temp0';
  }

  @override
  String get invitePreviewUpNext => 'Up next';

  @override
  String invitePreviewWeekday(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.E(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String invitePreviewJoin(String group) {
    return 'Join $group';
  }

  @override
  String get invitePreviewAccountFirst =>
      'You’ll make a quick account first. It takes about a minute.';

  @override
  String get invitePreviewSheetTitle => 'Make your account';

  @override
  String invitePreviewSheetSubtitle(String group) {
    return 'Then you’re in $group.';
  }

  @override
  String get invitePreviewSheetEmail => 'Continue with email';

  @override
  String invitePreviewSheetTerms(String terms) {
    return 'By continuing you agree to the $terms.';
  }

  @override
  String get invitePreviewSheetTermsLink => 'Terms and Privacy Policy';

  @override
  String get invitePreviewExpiredTitle => 'This invite has expired';

  @override
  String invitePreviewExpiredAsk(String name) {
    return 'Ask $name for a new link. If you have a code instead, you can type it in.';
  }

  @override
  String get invitePreviewExpiredAskNoName =>
      'Ask whoever sent it for a new link. If you have a code instead, you can type it in.';

  @override
  String invitePreviewExpiredAskInGroup(String name) {
    return 'Ask $name for a new link.';
  }

  @override
  String get invitePreviewExpiredAskNoNameInGroup =>
      'Ask whoever sent it for a new link.';

  @override
  String get invitePreviewEnterCode => 'Enter a code';

  @override
  String invitePreviewGoToApp(String app) {
    return 'Go to $app';
  }

  @override
  String invitePreviewMemberTitle(String group) {
    return 'You’re already in $group';
  }

  @override
  String get invitePreviewMemberMessage =>
      'This invite is for a group you’ve joined. Nothing else to do.';

  @override
  String invitePreviewOtherGroupMessage(String app) {
    return '$app is one group at a time, so this invite can’t add you to another.';
  }

  @override
  String invitePreviewOpenGroup(String group) {
    return 'Open $group';
  }

  @override
  String get invitePreviewLoadFailedTitle => 'Couldn’t open this invite';

  @override
  String get invitePreviewLoadFailedMessage =>
      'Check your connection and try again.';

  @override
  String get invitePreviewTooManyTitle => 'Too many tries';

  @override
  String get invitePreviewTooManyMessage =>
      'Wait a few minutes, then try again.';

  @override
  String get inviteJoiningFailedTitle => 'Couldn’t join the group';

  @override
  String get inviteJoiningFailedMessage =>
      'Check your connection and try again. Your invite is still here.';

  @override
  String groupSelectorLabel(String name) {
    return '$name. Switch group';
  }

  @override
  String get groupSelectorMenuLabel => 'Switch group';

  @override
  String get groupSelectorClose => 'Close';

  @override
  String get groupSelectorYourGroups => 'Your groups';

  @override
  String groupSelectorNext(String title, String day) {
    return 'Next: $title · $day';
  }

  @override
  String groupSelectorNextNoDay(String title) {
    return 'Next: $title';
  }

  @override
  String get groupSelectorNothingPlanned => 'Nothing planned';

  @override
  String groupSelectorWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count waiting on you',
    );
    return '$_temp0';
  }

  @override
  String get groupSelectorYouAreHere => 'You are here';

  @override
  String get groupSelectorStartOrJoin => 'Start or join a group';

  @override
  String inboxGroupAndWhen(String group, String when) {
    return '$group · $when';
  }

  @override
  String get groupAddTitle => 'Add a group';

  @override
  String get groupAddHeading => 'Join or start another group';

  @override
  String get groupAddNote =>
      'Join the group a friend already made, or start your own. You stay in the groups you’re already in.';

  @override
  String inviteJoinTitle(String group) {
    return 'Join $group?';
  }

  @override
  String inviteJoinMessage(String inviter, int count, String current) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return '$inviter invited you. $_temp0. You’ll stay in $current too.';
  }

  @override
  String inviteJoinFailed(String group) {
    return 'Couldn’t join $group. Check your connection and try again.';
  }

  @override
  String get inviteJoinNotNow => 'Not now';

  @override
  String get manageMuteTitle => 'Mute this group';

  @override
  String manageMuteDetail(String groupName) {
    return 'From $groupName, only mentions and changes to plans you’re going to. It all shows in the bell.';
  }

  @override
  String get manageMuteFailed =>
      'Couldn’t change that. Check your connection and try again.';

  @override
  String get manageNudgesTitle => 'Nudges';

  @override
  String get manageNudgesDetail =>
      'Asks to answer, pay or bring something. Event reminders still come.';

  @override
  String get manageNudgesFailed =>
      'Couldn’t change that. Check your connection and try again.';

  @override
  String get autoNudgesTitle => 'Automatic nudges';

  @override
  String autoNudgesOff(String appName) {
    return 'Off. $appName can ask for you.';
  }

  @override
  String autoNudgesOn(String what, String pace) {
    return 'On. $what, $pace at most.';
  }

  @override
  String autoNudgesWhat(String asks) {
    String _temp0 = intl.Intl.selectLogic(asks, {
      'a': 'Answers',
      'p': 'Payments',
      'b': 'The bring list',
      'ap': 'Answers and payments',
      'ab': 'Answers and the bring list',
      'pb': 'Payments and the bring list',
      'other': 'Answers, payments and the bring list',
    });
    return '$_temp0';
  }

  @override
  String autoNudgesPaceWords(String days) {
    String _temp0 = intl.Intl.selectLogic(days, {
      '1': 'once a day',
      '7': 'once a week',
      'other': 'every 2 days',
    });
    return '$_temp0';
  }

  @override
  String get autoNudgesLoadFailed => 'Couldn’t load this. Tap to try again.';

  @override
  String autoNudgesSheetNote(String appName, String title) {
    return '$appName asks for you, for $title only.';
  }

  @override
  String autoNudgesAsksLabel(String appName) {
    return 'What $appName asks about';
  }

  @override
  String get autoNudgesAnswers => 'Answers';

  @override
  String get autoNudgesAnswersNote =>
      'People who haven’t said if they’re coming';

  @override
  String get autoNudgesPayments => 'Payments';

  @override
  String get autoNudgesPaymentsNote => 'People who still owe for this event';

  @override
  String get autoNudgesBring => 'The bring list';

  @override
  String get autoNudgesBringNote => 'While things still need someone';

  @override
  String get autoNudgesPaceHeading => 'How often at most';

  @override
  String get autoNudgesDaily => 'Once a day';

  @override
  String autoNudgesDailyNote(String appName) {
    return 'The most $appName will ask';
  }

  @override
  String get autoNudgesEveryTwoDays => 'Every 2 days';

  @override
  String get autoNudgesEveryTwoDaysNote => 'A gentler pace';

  @override
  String get autoNudgesWeekly => 'Once a week';

  @override
  String get autoNudgesWeeklyNote => 'For plans that are far off';

  @override
  String get autoNudgesPicked => 'Picked';

  @override
  String get autoNudgesLimits =>
      'Three asks at most for each thing. Answers and the bring list stop when the event starts.';

  @override
  String get autoNudgesFailed =>
      'Couldn’t change automatic nudges. Check your connection and try again.';

  @override
  String get yourGroupsTitle => 'Your groups';

  @override
  String get yourGroupsIntro =>
      'One profile and one set of pay links for all of them. Open a group to mute it or leave it.';

  @override
  String get yourGroupsMuted => 'Muted';

  @override
  String yourGroupsIn(int count) {
    return 'In $count groups';
  }

  @override
  String yourGroupsNamesLast(String start, String last) {
    return '$start and $last';
  }

  @override
  String yourGroupsNamesNext(String start, String next) {
    return '$start, $next';
  }

  @override
  String get yourGroupsLoadFailedTitle => 'Couldn’t load your groups';

  @override
  String get yourGroupsLoadFailedMessage =>
      'Check your connection and try again.';

  @override
  String get circlesHeading => 'Circles';

  @override
  String circlePeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String get circleNew => 'New circle';

  @override
  String circleIntro(int count, String group) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'A circle in $group. Only the $count people in it can see it.',
      one: 'A circle in $group. Only the 1 person in it can see it.',
    );
    return '$_temp0';
  }

  @override
  String circleMembersHeading(int count) {
    return 'In this circle · $count';
  }

  @override
  String get circleMembersLabel => 'People in this circle';

  @override
  String get circleStartedIt => 'Started it';

  @override
  String get circleComingUp => 'Coming up';

  @override
  String get circleNothingComingUp => 'Nothing planned for this circle yet.';

  @override
  String circleNewEventFor(String name) {
    return 'New event for $name';
  }

  @override
  String get circleEdit => 'Edit';

  @override
  String get circleLoadFailedTitle => 'Couldn’t load this circle';

  @override
  String get circleLoadFailedMessage => 'Check your connection and try again.';

  @override
  String get circleGoneTitle => 'Couldn’t find this circle';

  @override
  String get circleGoneMessage =>
      'It may have been deleted, or you’re no longer in it.';

  @override
  String circleGoneBack(String screen) {
    return 'Back to $screen';
  }

  @override
  String get circleFormNewTitle => 'New circle';

  @override
  String get circleFormEditTitle => 'Edit circle';

  @override
  String get circleFormCancel => 'Cancel';

  @override
  String get circleFormName => 'Circle name';

  @override
  String circleFormWho(int count) {
    return 'Who’s in · $count picked';
  }

  @override
  String get circleFormWhoLabel => 'Who’s in';

  @override
  String circleFormNote(String group) {
    return 'You’re in it too. Only the people in a circle can see it, and the rest of $group aren’t told.';
  }

  @override
  String get circleFormCreate => 'Create circle';

  @override
  String get circleFormCreating => 'Creating circle';

  @override
  String get circleFormSave => 'Save';

  @override
  String get circleFormSaving => 'Saving';

  @override
  String get circleFormLoadFailedTitle => 'Couldn’t load this circle';

  @override
  String get circleFormLoadFailedMessage =>
      'Check your connection and try again.';

  @override
  String get circleFormDelete => 'Delete circle';

  @override
  String get circleDeleteTitle => 'Delete this circle?';

  @override
  String get circleDeleteNote =>
      'Its events stay, seen only by the people in it.';

  @override
  String get circleDeleteConfirm => 'Delete';

  @override
  String get circleDeleteKeep => 'Keep it';

  @override
  String get circleDeleted => 'Circle deleted';

  @override
  String get circleProblemNotAMember => 'You’re no longer in this group.';

  @override
  String get circleProblemNotFound =>
      'This circle is gone. It may have been deleted.';

  @override
  String get circleProblemNeedsPeople =>
      'Pick at least one person for the circle.';

  @override
  String get circleProblemNotCreator =>
      'Only the person who started this circle can change it.';

  @override
  String get circleProblemMemberGone =>
      'Someone you picked has left the group. Check who’s in and try again.';

  @override
  String get circleProblemNameRefused =>
      'That name can’t be used. Try a shorter one, on one line.';

  @override
  String get circleProblemUnreachable =>
      'Couldn’t save the circle. Check your connection and try again.';

  @override
  String get circleProblemDeleteUnreachable =>
      'Couldn’t delete the circle. Check your connection and try again.';

  @override
  String whosItForGroupAndGuests(String groupName) {
    return '$groupName + guests';
  }

  @override
  String get whosItForGroupAndGuestsLine =>
      'The group, plus anyone you send the link to. Guests see this event and nothing else.';

  @override
  String get whosItForGuestList => 'Just a guest list';

  @override
  String get whosItForGuestListLine =>
      'A one-off with no group. Only people with the link are invited.';

  @override
  String get eventFormCreateAndShare => 'Create and share the link';

  @override
  String get oneOffShareFailed =>
      'Couldn’t open sharing. Your link is on the Guests tab.';

  @override
  String oneOffShareMessage(String title, String link) {
    return 'You’re invited to $title. Answer here: $link';
  }

  @override
  String eventHostLineWithGuests(String hosting, String guests) {
    return '$hosting · $guests';
  }

  @override
  String get groupSelectorOneOffs => 'One-offs';

  @override
  String groupSelectorOneOffHosting(String day) {
    return '$day · You’re hosting';
  }

  @override
  String get groupSelectorOneOffHostingNoDay => 'You’re hosting';

  @override
  String groupSelectorOneOffOver(String day) {
    return 'Over · $day';
  }

  @override
  String get groupSelectorOneOffOverNoDay => 'Over';

  @override
  String get groupSelectorOneOffNoDay => 'Day not set yet';

  @override
  String get oneOffTabEvent => 'Event';

  @override
  String get oneOffTabGuests => 'Guests';

  @override
  String get oneOffGuestsTitle => 'Guests';

  @override
  String get oneOffGuestsLoadFailedTitle => 'Couldn’t load the guests';

  @override
  String get oneOffGuestsLoadFailedMessage =>
      'Check your connection and try again.';

  @override
  String get oneOffCostsNone => 'Nothing to split yet';

  @override
  String get oneOffMoneyTitle => 'Money';

  @override
  String get oneOffSettingsThis => 'This one-off';

  @override
  String oneOffSettingsLine(String hosting, String day) {
    return '$hosting · $day';
  }

  @override
  String get oneOffMuteTitle => 'Mute this one-off';

  @override
  String get oneOffMuteDetail =>
      'Only mentions, and changes if you’re going. It all shows in the bell.';

  @override
  String get oneOffMuteFailed =>
      'Couldn’t change Mute. Check your connection and try again.';

  @override
  String get oneOffLeave => 'Leave this one-off';

  @override
  String oneOffLeaveAskTitle(String title) {
    return 'Leave $title?';
  }

  @override
  String get oneOffLeaveAskGuest =>
      'It leaves your list, and you won’t hear about it again.';

  @override
  String get oneOffLeaveAskHost =>
      'It’s over, so it leaves your list for good.';

  @override
  String get oneOffLeaveConfirm => 'Leave';

  @override
  String get oneOffLeaveFailed =>
      'Couldn’t leave. Check your connection and try again.';

  @override
  String guestsGoingFromSection(String group, int count) {
    return 'Going from $group · $count';
  }

  @override
  String guestsLinkSection(int count) {
    return 'Guests · $count';
  }

  @override
  String get guestsAnsweredByLink => 'Answered by link';

  @override
  String guestsOnlyThisEvent(String group) {
    return 'Guests see this event and nothing else from $group.';
  }

  @override
  String guestsOnCounts(int going, int guests, int maybe, int noReply) {
    String _temp0 = intl.Intl.pluralLogic(
      guests,
      locale: localeName,
      other: '$guests of them guests',
      one: '1 of them a guest',
    );
    String _temp1 = intl.Intl.pluralLogic(
      maybe,
      locale: localeName,
      other: ' · $maybe maybe',
      zero: '',
    );
    String _temp2 = intl.Intl.pluralLogic(
      noReply,
      locale: localeName,
      other: ' · $noReply no reply',
      zero: '',
    );
    return '$going going, $_temp0$_temp1$_temp2';
  }

  @override
  String get guestLinkLabel => 'Invite link';

  @override
  String get guestLinkCopy => 'Copy';

  @override
  String get guestLinkCopied => 'Link copied';

  @override
  String get guestLinkShare => 'Share the link';

  @override
  String get guestLinkRetry => 'Try again';

  @override
  String get guestLinkLoadFailed => 'Couldn’t load the link';

  @override
  String get guestLinkNewLink => 'make a new link';

  @override
  String guestLinkHint(String newLink) {
    return 'Anyone with the link can answer. Tap a guest to remove them, or $newLink.';
  }

  @override
  String get guestLinkNewTitle => 'Make a new link?';

  @override
  String get guestLinkNewMessage =>
      'The old link stops working. Anyone who already answered stays on the list. Share the new one to invite more people.';

  @override
  String get guestLinkNewConfirm => 'Make a new link';

  @override
  String get guestLinkNewCancel => 'Cancel';

  @override
  String get guestLinkNewWorking => 'Making a new link';

  @override
  String get guestLinkNewMade => 'New link made. The old one no longer works';

  @override
  String get guestLinkNewFailed =>
      'Couldn’t make a new link. Check your connection and try again.';

  @override
  String guestRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String guestRemoveMessage(String name, String event) {
    return '$name comes off the guest list and can’t see $event any more. The invite link still works, so $name could answer again. Make a new link to end the old one.';
  }

  @override
  String guestRemoveConfirm(String name) {
    return 'Remove $name';
  }

  @override
  String guestRemoveFailed(String name) {
    return 'Couldn’t remove $name. Check your connection and try again.';
  }

  @override
  String guestRemoved(String name) {
    return '$name is off the guest list';
  }

  @override
  String get guestsOfflineDetail => 'Changes wait until you’re back';

  @override
  String oneOffMoneyEmptyMessage(String appName) {
    return 'Paid for something for this event? Add it and $appName splits it evenly between everyone going.';
  }

  @override
  String get pastEventMakeRound => 'Make it a round';

  @override
  String get roundSheetTitle => 'Make it a round';

  @override
  String roundSheetSubtitle(String title, int count) {
    return '$title · $count came';
  }

  @override
  String roundSheetGroup(int count) {
    return 'Start a group with these $count';
  }

  @override
  String get roundSheetGroupLine =>
      'Everyone who came is invited. This night becomes the group’s first past event.';

  @override
  String get roundGroupTitle => 'New group';

  @override
  String roundGroupWhosIn(int count) {
    return 'Who’s in · $count';
  }

  @override
  String roundGroupMembers(int count) {
    return 'Members · $count';
  }

  @override
  String get roundGroupOwner => 'Owner';

  @override
  String get roundGroupHasRounds => 'Has Rounds';

  @override
  String get roundGroupGetsLink => 'Gets the link';

  @override
  String get roundGroupMember => 'Member';

  @override
  String get roundGroupInviteSent => 'Invite sent';

  @override
  String roundGroupNote(String title) {
    return 'Friends with the app are added. The others get the group’s invite link. $title moves into the group’s past events.';
  }

  @override
  String roundGroupLinkSent(String names, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'don’t have Rounds yet. They got the group’s invite link.',
      one: 'doesn’t have Rounds yet. They got the group’s invite link.',
    );
    return '$names $_temp0';
  }

  @override
  String get roundGroupAllAdded => 'Everyone who came is in the group.';

  @override
  String get roundGroupStart => 'Start the group';

  @override
  String get roundGroupStarting => 'Starting the group';

  @override
  String roundGroupOpen(String name) {
    return 'Open $name';
  }

  @override
  String get roundGroupLoadFailedTitle => 'Couldn’t load who came';

  @override
  String get roundGroupLoadFailedMessage =>
      'Check your connection and try again.';

  @override
  String get roundStartFailed =>
      'Couldn’t start the group. Check your connection and try again.';

  @override
  String get roundShareFailed => 'Couldn’t open sharing for the invite link.';

  @override
  String listNext(String start, String next) {
    return '$start, $next';
  }

  @override
  String listLast(String start, String last) {
    return '$start and $last';
  }

  @override
  String groupSelectorOneOffInvited(String day, String host) {
    return '$day · $host invited you';
  }

  @override
  String groupSelectorOneOffInvitedNoDay(String host) {
    return '$host invited you';
  }

  @override
  String guestJoinTitle(String title) {
    return 'Join $title?';
  }

  @override
  String get guestJoinTitleNoName => 'Join this event?';

  @override
  String guestJoinMessage(String host) {
    return '$host is hosting. Everyone on the event will see your name, photo and pay links.';
  }

  @override
  String get guestJoinMessageNoHost =>
      'Everyone on the event will see your name, photo and pay links.';

  @override
  String get guestJoinConfirm => 'Join the event';

  @override
  String get guestJoinNotNow => 'Not now';

  @override
  String guestClaimTitle(String name) {
    return 'You’re in, $name';
  }

  @override
  String guestClaimAnswer(String answer, String title) {
    return 'Your $answer for $title came with you from the web page.';
  }

  @override
  String get guestClaimGoing => 'Going';

  @override
  String get guestClaimMaybe => 'Maybe';

  @override
  String get guestClaimCantGo => 'Can’t go';

  @override
  String guestClaimNoAnswer(String title) {
    return 'You’re on the guest list for $title.';
  }

  @override
  String get guestClaimOpen => 'Open the event';

  @override
  String get guestClaimFailedTitle => 'Couldn’t open the event';

  @override
  String get guestClaimFailedMessage => 'Check your connection and try again.';

  @override
  String get guestClaimBadLink =>
      'That link didn’t work. Ask the host to send it again.';

  @override
  String webAnswersCameOver(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count answers from the web came over.',
      one: 'Your answer from the web came over.',
    );
    return '$_temp0';
  }

  @override
  String get webAnswersNoneFound => 'No answers from the web use that email.';

  @override
  String get webAnswersRow => 'Answered an invite on the web?';

  @override
  String get webAnswersRowDetail => 'Bring it over with the email you used';

  @override
  String get webAnswersEmailTitle => 'Answered on the web?';

  @override
  String get webAnswersEmailNote =>
      'Type the email you kept your answer with on the invite page. We’ll send it a 6-digit code.';

  @override
  String get webAnswersSendCode => 'Send code';

  @override
  String get webAnswersSendingCode => 'Sending code';

  @override
  String get webAnswersSendFailed =>
      'Couldn’t send the code. Check your connection and try again.';

  @override
  String get webAnswersTooManyCodes =>
      'Too many codes for now. Wait a while, then try again.';

  @override
  String webAnswersCodeNote(String email) {
    return 'We sent a 6-digit code to $email. Type it here to bring your answers over.';
  }

  @override
  String get webAnswersCodeWrong =>
      'That code didn’t match, or it has run out. Try again or send a new one.';

  @override
  String get webAnswersCodeAccepted =>
      'That’s the one. Bringing your answers over.';

  @override
  String get eventLinkCantOpen => 'Couldn’t open that event.';

  @override
  String get chatAdd => 'Add';

  @override
  String get chatAddClose => 'Close';

  @override
  String get chatAddMenuLabel => 'Add to the chat';

  @override
  String get chatAddMakeEventLine => 'Lands in the chat for RSVPs';

  @override
  String get chatAddDatePollLine => 'Friends vote on the day';

  @override
  String get chatAddAskWhosFreeLine => 'In, Maybe or Out';

  @override
  String get chatHoldClose => 'Close';

  @override
  String get headcountQuestionLabel => 'Question';

  @override
  String get headcountDayLabel => 'Day';

  @override
  String get headcountDayOptional => 'Optional';

  @override
  String get headcountDayAdd => 'Add a day';

  @override
  String get headcountDayClear => 'Clear the day';

  @override
  String headcountAskNote(String groupName) {
    return 'Everyone in $groupName can answer In, Maybe or Out.';
  }

  @override
  String get headcountAsk => 'Ask';

  @override
  String get headcountAsking => 'Asking…';

  @override
  String get headcountAskFailed =>
      'Couldn’t ask. Check your connection and try again.';

  @override
  String get headcountAskRefused =>
      'That question can’t be asked. Try different words.';

  @override
  String headcountAsked(String name) {
    return '$name asked';
  }

  @override
  String get headcountIn => 'In';

  @override
  String get headcountMaybe => 'Maybe';

  @override
  String get headcountOut => 'Out';

  @override
  String headcountRow(String answer, int count) {
    return '$answer, $count';
  }

  @override
  String headcountRowYours(String answer, int count) {
    return '$answer, $count, your answer';
  }

  @override
  String headcountAnswered(int answered, int total) {
    return '$answered of $total answered';
  }

  @override
  String get headcountClosed => 'Closed';

  @override
  String get headcountMakeEvent => 'Make it an event';

  @override
  String headcountMakeEventAnyone(String groupName) {
    return 'Anyone in $groupName can do this.';
  }

  @override
  String get headcountMakeEventNobody =>
      'Once someone says In, anyone can make it an event.';

  @override
  String get headcountAnswerFailed => 'Couldn’t save your answer.';

  @override
  String get headcountCloseFailed => 'Couldn’t close the headcount.';

  @override
  String get headcountLoadFailed => 'Couldn’t load this.';

  @override
  String get headcountAlreadyEvent => 'It’s already an event.';

  @override
  String get headcountNowClosed => 'This headcount was closed.';

  @override
  String get headcountNobodyInNow => 'Nobody’s In anymore.';

  @override
  String headcountEventMade(String title, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people are Going.',
      one: '1 person is Going.',
    );
    return '$title is made. $_temp0';
  }

  @override
  String eventFromHeadcountSaidIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people said In.',
      one: '1 person said In.',
    );
    return '$_temp0';
  }

  @override
  String eventFromHeadcountInvite(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'They’ll be marked Going. The other $count get the invite.',
      one: 'They’ll be marked Going. The other 1 gets the invite.',
      zero: 'They’ll be marked Going.',
    );
    return '$_temp0';
  }

  @override
  String chatLineMadeEvent(String name, String title) {
    return '$name made $title an event';
  }

  @override
  String chatCardAsked(String name) {
    return '$name asked who’s free';
  }

  @override
  String chatCardMadeEvent(String name) {
    return '$name made an event';
  }

  @override
  String get chatAddPoll => 'Poll';

  @override
  String get chatAddPollLine => 'Ask a question with choices';

  @override
  String chatCardStartedPoll(String name) {
    return '$name started a poll';
  }

  @override
  String chatPollAsked(String name) {
    return '$name asked';
  }

  @override
  String get chatPollPickOne => 'Pick one';

  @override
  String get chatPollPickAny => 'Pick any';

  @override
  String chatPollRow(String choice, int count) {
    return '$choice, $count';
  }

  @override
  String chatPollRowYours(String choice, int count) {
    return '$choice, $count, your answer';
  }

  @override
  String chatPollVoted(int voted, int total) {
    return '$voted of $total voted';
  }

  @override
  String chatPollClosedWon(String choice) {
    return 'Closed. $choice won.';
  }

  @override
  String chatPollClosedTied(String choices) {
    return 'Closed. $choices tied.';
  }

  @override
  String get chatPollClosedNoVotes => 'Closed. No votes.';

  @override
  String chatPollListAnd(String before, String last) {
    return '$before and $last';
  }

  @override
  String chatPollListComma(String before, String next) {
    return '$before, $next';
  }

  @override
  String get chatPollVoteFailed => 'Couldn’t save your vote.';

  @override
  String get chatPollCloseFailed => 'Couldn’t close the poll.';

  @override
  String get chatPollLoadFailed => 'Couldn’t load this.';

  @override
  String get chatPollNew => 'New poll';

  @override
  String get chatPollQuestionLabel => 'Question';

  @override
  String get chatPollChoices => 'Choices';

  @override
  String get chatPollChoiceHint => 'Choice';

  @override
  String chatPollRemove(String choice) {
    return 'Remove $choice';
  }

  @override
  String get chatPollRemoveEmpty => 'Remove this choice';

  @override
  String get chatPollAddChoice => 'Add a choice';

  @override
  String get chatPollMany => 'People can pick more than one';

  @override
  String get chatPollNote =>
      'Everyone in this chat can vote, and change their vote until you close it.';

  @override
  String get chatPollSend => 'Send poll';

  @override
  String get chatPollSending => 'Sending…';

  @override
  String get chatPollFailed =>
      'Couldn’t send the poll. Check your connection and try again.';

  @override
  String get chatPollRefused => 'That poll can’t be sent. Try different words.';

  @override
  String get chatPollBadChoices => 'Check the choices and try again.';

  @override
  String get chatPollCancelled =>
      'This event was cancelled, so its chat takes no polls.';

  @override
  String get fromYourMessage => 'From your message';

  @override
  String fromTheirMessage(String name) {
    return 'From $name’s message';
  }

  @override
  String splitOfferWhen(String title, String when) {
    return '$title · $when';
  }

  @override
  String get splitOfferLastNight => 'last night';

  @override
  String get splitOfferToday => 'today';

  @override
  String splitOfferWeekday(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String get splitOfferTitle => 'Split the cost?';

  @override
  String splitOfferMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people came.',
      one: '1 person came.',
    );
    return '$_temp0 Add what you spent and it’s split evenly among them.';
  }

  @override
  String get splitOfferSplit => 'Split it';

  @override
  String get splitOfferNotThisTime => 'Not this time';

  @override
  String get splitOfferCloseFailed => 'Couldn’t close the offer.';

  @override
  String get splitTitle => 'Split the cost';

  @override
  String get splitNoteLabel => 'What it was for';

  @override
  String get splitTotalLabel => 'Total';

  @override
  String splitWhoCame(int count) {
    return 'Who came · $count';
  }

  @override
  String splitWhoCameAmong(int count, int among) {
    return 'Who came · $count, splitting among $among';
  }

  @override
  String get splitPeopleLabel => 'Who came';

  @override
  String get splitYou => 'You';

  @override
  String splitPaid(String amount) {
    return 'Paid · $amount';
  }

  @override
  String get splitLeftOut => 'Left out';

  @override
  String splitNote(String appName) {
    return 'Split evenly among the people who came. Tap someone to leave them out. $appName never moves the money.';
  }

  @override
  String splitButton(String amount, int count) {
    return 'Split $amount among $count';
  }

  @override
  String splitButtonNoAmount(int count) {
    return 'Split among $count';
  }

  @override
  String get splitWorking => 'Splitting';

  @override
  String get splitFailed => 'Couldn’t split the cost.';

  @override
  String get splitEventClosed => 'This event can’t take costs now.';

  @override
  String get splitLoadFailedTitle => 'Couldn’t load who came';

  @override
  String get splitLoadFailedMessage => 'Check your connection and try again.';

  @override
  String splitGoing(int count) {
    return 'Going · $count';
  }

  @override
  String splitGoingAmong(int count, int among) {
    return 'Going · $count, splitting among $among';
  }

  @override
  String splitNoteGoing(String appName) {
    return 'Split evenly among the people going. Tap someone to leave them out. $appName never moves the money.';
  }

  @override
  String get pollFormDaysFromMessage =>
      'The days in the message are filled in. Add more if you like.';

  @override
  String pollFormNoDaysFromMessage(int minDays) {
    String _temp0 = intl.Intl.pluralLogic(
      minDays,
      locale: localeName,
      other: 'Add $minDays days or more to send it.',
      two: 'Add two days or more to send it.',
      one: 'Add a day or more to send it.',
    );
    return '$_temp0';
  }

  @override
  String chatCardStartedDatePoll(String name) {
    return '$name started a date poll';
  }

  @override
  String chatCardGoingMaybe(int going, int maybe) {
    return '$going going · $maybe maybe';
  }

  @override
  String get chatCardNoAnswers => 'No answers yet';

  @override
  String chatCardPollAskAt(String time) {
    return 'Which days work for you? · $time';
  }

  @override
  String chatCardAnsweredHostPicks(int answered, int total, String name) {
    return '$answered of $total answered · $name picks the day';
  }

  @override
  String chatCardMoreDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'and $count more days',
      one: 'and 1 more day',
    );
    return '$_temp0';
  }

  @override
  String get chatCardOpen => 'Open';

  @override
  String chatCardOpenLabel(String title) {
    return 'Open $title';
  }

  @override
  String get chatCardCancelled => 'Cancelled. Nothing to answer any more.';

  @override
  String get chatCardPollGone => 'Cancelled. Nothing to vote on any more.';

  @override
  String get chatCardEventLabel => 'Event';

  @override
  String get chatCardPollLabel => 'Date poll';

  @override
  String hostRowWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count haven’t answered',
      one: '1 hasn’t answered',
    );
    return '$_temp0';
  }

  @override
  String get hostRowAsk => 'One push each. Rounds asks politely.';

  @override
  String hostRowNudge(int count) {
    return 'Nudge $count';
  }

  @override
  String get hostRowNudging => 'Nudging';

  @override
  String get hostRowNudgedToday => 'Nudged today';

  @override
  String get hostRowAgainTomorrow => 'You can nudge again tomorrow.';

  @override
  String hostRowAgainAt(String time) {
    return 'You can nudge again at $time.';
  }

  @override
  String get hostRowFailed =>
      'Couldn’t send the nudges. Check your connection and try again.';

  @override
  String get hostRowAllAnswered =>
      'Everyone has answered, so there’s no need to nudge';

  @override
  String get hostRowOutOfDate =>
      'Couldn’t nudge. Something changed since this loaded.';

  @override
  String get whatsNewTitle => 'What’s new';

  @override
  String whatsNewOverline(String version) {
    return 'What’s new in $version';
  }

  @override
  String get whatsNewClose => 'Close';

  @override
  String get whatsNewNext => 'Next';

  @override
  String get whatsNewDone => 'Done';

  @override
  String whatsNewCardOf(int n, int count) {
    return 'Card $n of $count';
  }

  @override
  String get whatsNewAlsoTitle => 'Also new';

  @override
  String get whatsNewAlsoLine => 'Smaller things in this update.';

  @override
  String get settingsWhatsNew => 'What’s new';

  @override
  String settingsWhatsNewDetail(String appName, String version) {
    return 'See what came in $appName $version.';
  }

  @override
  String get whatsNewReactReplyTitle => 'React and reply';

  @override
  String get whatsNewReactReplyLine =>
      'Answer any message with a reaction, or reply right under it.';

  @override
  String get whatsNewReactReplyWhere => 'In every chat';

  @override
  String get whatsNewReactReplyPictureLabel =>
      'A message in a chat with the reaction row open above it';

  @override
  String get whatsNewReactReplyPictureMessage =>
      'Turkey’s handled. Who’s doing snacks?';

  @override
  String get whatsNewCrewChatTitle => 'Crew chat';

  @override
  String get whatsNewCrewChatLine =>
      'Talk with your whole group, not just about one event.';

  @override
  String get whatsNewCrewChatWhere => 'Crew tab, under your group';

  @override
  String get whatsNewCrewChatPictureLabel =>
      'The Crew tab with the crew chat card';

  @override
  String whatsNewCrewChatPictureLast(String name) {
    return '$name: Anyone up for bowling Friday?';
  }

  @override
  String whatsNewCrewChatPictureFaces(int count, String groupName) {
    return '$count in $groupName';
  }

  @override
  String get whatsNewPlansTitle => 'Plans from a message';

  @override
  String get whatsNewPlansLine =>
      'Turn a message into a bring list item or a cost. In the crew chat, an event or date poll.';

  @override
  String get whatsNewPlansWhere => 'In every chat, under your message';

  @override
  String get whatsNewPlansPictureLabel =>
      'Your message I’ll bring chips, with a suggestion under it to add it to the bring list';

  @override
  String get whatsNewPlansPictureAsk => 'Who’s doing snacks?';

  @override
  String get whatsNewPlansPictureAnswer => 'I’ll bring chips';

  @override
  String get whatsNewBirthdayTitle => 'A card for every birthday';

  @override
  String get whatsNewBirthdayLine =>
      'Friends sign a secret card, see a wishlist and chip in on a gift. It opens on the day.';

  @override
  String get whatsNewBirthdayWhere => 'Home, two weeks before';

  @override
  String get whatsNewBirthdayPictureLabel =>
      'Priya’s birthday in two weeks, with a Sign the card button';

  @override
  String get whatsNewAlsoOneOffs =>
      'One-off plans with people outside your group';

  @override
  String get whatsNewAlsoPolls => 'Date polls and headcounts in the crew chat';

  @override
  String get whatsNewAlsoMention => 'Mention a friend with @, even past a mute';

  @override
  String get whatsNewAlsoNudge => 'Hosts: nudge everyone who hasn’t answered';

  @override
  String get whatsNewAlsoCost => 'Add a cost inside an event and split it';

  @override
  String get whatsNewPictureJordan => 'Jordan';

  @override
  String get whatsNewPicturePriya => 'Priya';

  @override
  String get whatsNewPictureSam => 'Sam';

  @override
  String get whatsNewPictureGroup => 'The Usuals';

  @override
  String tourOfferOverline(String appName) {
    return 'New to $appName';
  }

  @override
  String get tourOfferTitle => 'Take the tour';

  @override
  String get tourOfferHeading => 'A quick look around';

  @override
  String tourOfferLine(String group) {
    return 'A few short stops show where things are in $group. Skip any time, or take it later from Settings.';
  }

  @override
  String get tourOfferShowMe => 'Show me';

  @override
  String get tourOfferNotNow => 'Not now';

  @override
  String get tourSkip => 'Skip';

  @override
  String get tourNext => 'Next';

  @override
  String get tourDone => 'Done';

  @override
  String tourTipOf(int n, int count) {
    return 'Tip $n of $count';
  }

  @override
  String get settingsTour => 'Take the tour';

  @override
  String settingsTourDetail(String appName) {
    return 'A quick look around $appName.';
  }

  @override
  String get tourOfferPictureLabel =>
      'Home’s top bar with New ringed in coral and a tip under it';

  @override
  String get tourStopGroupsTitle => 'Switch group';

  @override
  String get tourStopGroupsLine =>
      'Move between your groups and one-offs, or start or join another group.';

  @override
  String get tourStopBellTitle => 'Notifications';

  @override
  String get tourStopBellLine =>
      'New invites, replies and reminders from all your groups land here.';

  @override
  String get tourStopNewEventTitle => 'New event';

  @override
  String get tourStopNewEventLine =>
      'Plan something for the whole group, or just a few of you, from here.';

  @override
  String get tourStopReplyTitle => 'Reply';

  @override
  String get tourStopReplyLine =>
      'Say Going, Maybe or Can’t right here, without opening the plan.';

  @override
  String get tourStopEventsTitle => 'Events';

  @override
  String get tourStopEventsLine =>
      'Every plan in the group, and the ones that already happened.';

  @override
  String get tourStopCrewTitle => 'Crew';

  @override
  String get tourStopCrewLine =>
      'Everyone in the group, their birthdays, and the crew chat.';

  @override
  String get tourStopCrewChatTitle => 'Crew chat';

  @override
  String get tourStopCrewChatLine =>
      'Talk with the whole group, not just about one plan.';

  @override
  String get tourStopCirclesTitle => 'Circles';

  @override
  String get tourStopCirclesLine =>
      'Smaller groups inside the crew. Only the people in a circle see it and its plans.';

  @override
  String get tourStopMoneyTitle => 'Money';

  @override
  String get tourStopMoneyLine =>
      'See who owes who across every plan, and settle up.';

  @override
  String birthdayPlanTitle(String name) {
    return '$name’s birthday';
  }

  @override
  String get birthdayOpenPlan => 'Open the birthday plan';

  @override
  String get birthdaySignCard => 'Sign the card';

  @override
  String birthdayCantSeePlan(String name) {
    return '$name can’t see the plan.';
  }

  @override
  String birthdaySignedSoFar(int count, int total) {
    return 'Signed so far · $count of $total';
  }

  @override
  String birthdayNoteLabel(String name, String words) {
    return '$name: $words';
  }

  @override
  String pushBirthdayHeadsUpTitle(String name) {
    return '$name’s birthday is in 2 weeks';
  }

  @override
  String pushBirthdayHeadsUpBody(String name) {
    return 'There’s a card to sign and a wishlist to look at. $name can’t see any of it.';
  }

  @override
  String pushBirthdayLastCallTitle(String name) {
    return '$name’s card goes out tomorrow';
  }

  @override
  String pushBirthdayLastCallBody(String signed, String total) {
    return '$signed of $total have signed. Add yours before it goes.';
  }

  @override
  String pushBirthdayCardTitle(String name) {
    return 'Happy birthday, $name';
  }

  @override
  String pushBirthdayCardBody(String group) {
    return '$group signed a card for you. Open it.';
  }

  @override
  String pushBirthdayCardUpdateTitle(String name) {
    return 'Happy birthday, $name';
  }

  @override
  String pushBirthdayCardUpdateBody(String group) {
    return '$group signed a card for you. Update Rounds to open it.';
  }

  @override
  String pushBirthdayTodayTitle(String name) {
    return 'It’s $name’s birthday';
  }

  @override
  String get pushBirthdayTodayBody => 'Say happy birthday in crew chat.';

  @override
  String pushBirthdayTodayCardTitle(String name) {
    return 'It’s $name’s birthday';
  }

  @override
  String pushBirthdayTodayCardBody(String count) {
    return 'The card went out with $count messages. Say happy birthday in crew chat.';
  }

  @override
  String pushBirthdayTodayCardOneTitle(String name) {
    return 'It’s $name’s birthday';
  }

  @override
  String get pushBirthdayTodayCardOneBody =>
      'The card went out with 1 message. Say happy birthday in crew chat.';

  @override
  String birthdayPlanCountdown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count days',
      one: 'tomorrow',
      zero: 'today',
    );
    return '$_temp0';
  }

  @override
  String birthdayPlanWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count weeks',
      one: 'in a week',
    );
    return '$_temp0';
  }

  @override
  String birthdayPlanAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: 'yesterday',
    );
    return '$_temp0';
  }

  @override
  String birthdayPlanDayLine(DateTime weekday, DateTime date, String when) {
    final intl.DateFormat weekdayDateFormat = intl.DateFormat.EEEE(localeName);
    final String weekdayString = weekdayDateFormat.format(weekday);
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$weekdayString, $dateString · $when';
  }

  @override
  String birthdayPlanWhoSees(String group, String name) {
    return 'Everyone in $group can see this page except $name.';
  }

  @override
  String birthdayPlanAfterSent(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'The card went out on the day. This plan stays open from $name’s profile until $dateString.';
  }

  @override
  String birthdayPlanAfterNone(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Nobody signed, so no card went out. This plan stays open from $name’s profile until $dateString.';
  }

  @override
  String get birthdayGroupCardTitle => 'Group card';

  @override
  String birthdayGroupCardNotSigned(int count, int total) {
    return '$count of $total have signed. You haven’t yet.';
  }

  @override
  String birthdayGroupCardSigned(int count, int total) {
    return '$count of $total have signed, you included.';
  }

  @override
  String birthdayGroupCardSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages',
      one: '1 message',
    );
    return 'Sent with $_temp0';
  }

  @override
  String birthdayGroupCardSentOpened(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages',
      one: '1 message',
    );
    return 'Sent with $_temp0 · $name opened it';
  }

  @override
  String get birthdayGroupCardNone => 'Nobody signed, so no card went out.';

  @override
  String birthdayHomeHeadsUpEyebrow(DateTime date, String countdown) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString · $countdown';
  }

  @override
  String birthdayHomeHeadsUpLine(String name) {
    return 'Sign the card, look at the wishlist or chip in on a gift. $name can’t see any of it.';
  }

  @override
  String birthdayHomeHeadsUpSignedLine(String name) {
    return 'You signed the card. $name can’t see any of it.';
  }

  @override
  String birthdayHomeLastEyebrow(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Tomorrow · $dateString';
  }

  @override
  String birthdayHomeLastTitle(String name) {
    return '$name’s card goes out tomorrow';
  }

  @override
  String get birthdayHomeTodayEyebrow => 'Today';

  @override
  String birthdayHomeTodaySent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages',
      one: '1 message',
    );
    return 'The card went out with $_temp0.';
  }

  @override
  String birthdayHomeTodayOpened(String sent, String name, String time) {
    return '$sent $name opened it at $time.';
  }

  @override
  String get birthdayHomeSayHappy => 'Say happy birthday';

  @override
  String birthdayCrewPlanLabel(String tile) {
    return '$tile. Birthday plan open.';
  }

  @override
  String birthdayCrewPlanUnsignedLabel(String tile) {
    return '$tile. Birthday plan open. You haven’t signed the card.';
  }

  @override
  String inboxBirthdayHeadsUp(String name) {
    return '$name’s birthday is in 2 weeks. There’s a card to sign and a wishlist to look at.';
  }

  @override
  String inboxBirthdayLastCall(String name) {
    return '$name’s card goes out tomorrow. Add yours before it goes.';
  }

  @override
  String inboxBirthdayToday(String name) {
    return 'It’s $name’s birthday. Say happy birthday in crew chat.';
  }

  @override
  String get birthdayPlanGoneTitle => 'This plan has closed';

  @override
  String get birthdayPlanGoneMessage =>
      'A birthday plan stays open for a week after the day.';

  @override
  String birthdayPlanGoneBack(String place) {
    return 'Back to $place';
  }

  @override
  String get birthdayPlanLoadFailedTitle => 'Couldn’t load this plan';

  @override
  String get birthdayPlanLoadFailedMessage =>
      'Check your connection and try again.';

  @override
  String get birthdayPlanLoadingLabel => 'Loading the birthday plan';

  @override
  String birthdaySignTitle(String name) {
    return 'Sign $name’s card';
  }

  @override
  String birthdaySignOpensOn(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$name opens it on the day, $dateString, and not before.';
  }

  @override
  String get birthdaySignField => 'Your message';

  @override
  String birthdaySignSoFar(int count) {
    return 'Signed so far · $count';
  }

  @override
  String get birthdaySignYouSigned => 'You signed';

  @override
  String birthdaySignChangeUntil(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'You can change it until the card goes out on $dateString.';
  }

  @override
  String get birthdaySignWentOut => 'Your note went out with the card.';

  @override
  String get birthdaySignEdit => 'Edit';

  @override
  String get birthdaySignEditLabel => 'Edit your message';

  @override
  String get birthdaySignSigned => 'Signed';

  @override
  String get birthdaySignSigning => 'Signing';

  @override
  String get birthdaySignYou => 'You';

  @override
  String birthdaySignStillToSign(String names, String appName) {
    return 'Still to sign: $names. $appName reminds them the day before.';
  }

  @override
  String birthdaySignStillToSignNow(String names) {
    return 'Still to sign: $names.';
  }

  @override
  String birthdaySignNamesPair(String first, String second) {
    return '$first and $second';
  }

  @override
  String birthdaySignNamesMore(String names, String next) {
    return '$names, $next';
  }

  @override
  String get birthdaySignFailed =>
      'Your message didn’t go through. Check your connection and try again.';

  @override
  String get birthdaySignTooLate =>
      'The card has gone out, so your message can’t change now.';

  @override
  String get birthdaySignLoading => 'Loading the card';

  @override
  String get birthdaySignLoadFailedTitle => 'Couldn’t load the card';

  @override
  String get birthdaySignNotFoundTitle => 'This plan isn’t open';

  @override
  String get birthdaySignNotFoundMessage =>
      'It may have closed, or you’re no longer in the group.';

  @override
  String birthdayCardDay(DateTime weekday, DateTime date) {
    final intl.DateFormat weekdayDateFormat = intl.DateFormat.EEEE(localeName);
    final String weekdayString = weekdayDateFormat.format(weekday);
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$weekdayString, $dateString';
  }

  @override
  String birthdayCardPlace(int at, int count) {
    return '$at of $count';
  }

  @override
  String birthdayGreeting(String name) {
    return 'Happy birthday, $name';
  }

  @override
  String get birthdayGreetingNoName => 'Happy birthday';

  @override
  String birthdayCardFrom(String group) {
    return 'A card from $group';
  }

  @override
  String birthdayCardSigners(String word, int count) {
    String _temp0 = intl.Intl.selectLogic(word, {
      'one': 'One friend signed it for you.',
      'two': 'Two friends signed it for you.',
      'three': 'Three friends signed it for you.',
      'four': 'Four friends signed it for you.',
      'five': 'Five friends signed it for you.',
      'six': 'Six friends signed it for you.',
      'seven': 'Seven friends signed it for you.',
      'eight': 'Eight friends signed it for you.',
      'nine': 'Nine friends signed it for you.',
      'ten': 'Ten friends signed it for you.',
      'other': '$count friends signed it for you.',
    });
    return '$_temp0';
  }

  @override
  String birthdayEnvelopePicture(String group, String name) {
    return 'A sealed envelope from $group, addressed to $name';
  }

  @override
  String birthdayEnvelopePictureNoName(String group) {
    return 'A sealed envelope from $group';
  }

  @override
  String get birthdayEnvelopeOpen => 'Open it';

  @override
  String get birthdayEnvelopeLater => 'Later';

  @override
  String birthdayCardSigned(String group) {
    return '$group signed a card for you.';
  }

  @override
  String get birthdayCardMessages => 'Messages';

  @override
  String get birthdayCardClose => 'Close';

  @override
  String get birthdayCardEnd =>
      'That’s everyone. The card stays on your profile.';

  @override
  String get birthdayCardSayThanks => 'Say thanks in crew chat';

  @override
  String get birthdayCardThanksDraft =>
      'Thank you, everyone! I loved the card.';

  @override
  String get birthdayYourDayOverline => 'Today · your birthday';

  @override
  String birthdayCardFromGroup(String group) {
    return 'A card from $group';
  }

  @override
  String birthdayMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages',
      one: '1 message',
    );
    return '$_temp0';
  }

  @override
  String birthdaySignersLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count friends signed it',
      one: '1 friend signed it',
    );
    return '$_temp0';
  }

  @override
  String get birthdayOpenYourCard => 'Open your card';

  @override
  String get youBirthdayCardsHeading => 'Birthday cards';

  @override
  String youBirthdayCardLine(DateTime day, int count) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dayString = dayDateFormat.format(day);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages',
      one: '1 message',
    );
    return '$dayString · $_temp0';
  }

  @override
  String get youBirthdayCardsOnlyYou => 'Only you see your cards.';

  @override
  String chatLineBirthdayToday(String name) {
    return '$name’s birthday is today';
  }

  @override
  String get chipInRowTitle => 'Gift chip-in';

  @override
  String get chipInRowStart => 'Start a chip-in';

  @override
  String chipInRowLine(String gift, String paid, String target, String name) {
    return '$gift · $paid of $target · $name’s organizing';
  }

  @override
  String chipInRowLineYours(String gift, String paid, String target) {
    return '$gift · $paid of $target · You’re organizing';
  }

  @override
  String get chipInRowFailed => 'Couldn’t load the chip-in. Tap to try again.';

  @override
  String chipInRowLabel(String line) {
    return 'Gift chip-in. $line';
  }

  @override
  String get chipInStartTitle => 'Start a chip-in';

  @override
  String get chipInChangeTitle => 'Change the chip-in';

  @override
  String get chipInGiftLabel => 'The gift';

  @override
  String get chipInLinkLabel => 'Link, if there is one';

  @override
  String get chipInTargetLabel => 'Target';

  @override
  String chipInStartNote(String appName, String name) {
    return 'You’re the organizer. Friends pay you with your pay links, and you buy the gift. $appName never moves the money. $name can’t see this.';
  }

  @override
  String get chipInStartButton => 'Start the chip-in';

  @override
  String get chipInStarting => 'Starting the chip-in';

  @override
  String get chipInSave => 'Save';

  @override
  String get chipInSaving => 'Saving';

  @override
  String get chipInCancelChipIn => 'Cancel the chip-in';

  @override
  String get chipInCancelling => 'Cancelling the chip-in';

  @override
  String get chipInCantCancel =>
      'Friends have chipped in, so it can’t be cancelled now.';

  @override
  String get chipInCancelAskTitle => 'Cancel the chip-in?';

  @override
  String get chipInCancelAskMessage => 'The plan goes back to Start a chip-in.';

  @override
  String get chipInCancelKeep => 'Keep it';

  @override
  String get chipInCancelled => 'Chip-in cancelled';

  @override
  String get chipInChange => 'Change the chip-in';

  @override
  String chipInOrganising(String name) {
    return '$name’s organizing';
  }

  @override
  String get chipInYouOrganise => 'You’re organizing';

  @override
  String chipInOrganisingWithLink(String who, String site) {
    return '$who · $site';
  }

  @override
  String chipInOpenLink(String site) {
    return 'Open $site';
  }

  @override
  String chipInOf(String target, String left) {
    return 'of $target · $left to go';
  }

  @override
  String chipInOfReached(String target) {
    return 'of $target';
  }

  @override
  String chipInProgressLabel(String paid, String target) {
    return '$paid of $target in';
  }

  @override
  String chipInWhoIn(int count) {
    return 'Who’s in · $count';
  }

  @override
  String get chipInNobodyYet => 'Nobody has chipped in yet.';

  @override
  String get chipInYou => 'You';

  @override
  String chipInShareLabel(String name, String amount) {
    return '$name, $amount';
  }

  @override
  String chipInPrivate(String name, String appName) {
    return '$name can’t see this. $appName never moves the money.';
  }

  @override
  String get chipInAddPayLinks => 'Add your pay links so friends can pay you.';

  @override
  String get chipInButton => 'Chip in';

  @override
  String get chipInChangeYours => 'Change your part';

  @override
  String chipInPayTitle(String gift) {
    return 'Chip in for the $gift';
  }

  @override
  String chipInPaySubtitle(String name) {
    return 'Pay $name, then mark it paid.';
  }

  @override
  String get chipInPaySubtitleOrganiser =>
      'You’re the organizer, so there’s nobody to pay. Mark your part paid.';

  @override
  String chipInPaySubtitleIn(String amount) {
    return 'You’re in for $amount. Change it or take it back.';
  }

  @override
  String get chipInYourAmount => 'Your amount';

  @override
  String chipInNoPayLinks(String name) {
    return '$name hasn’t added a way to be paid yet.';
  }

  @override
  String get chipInVenmoNote => 'Gift chip-in';

  @override
  String chipInPaidLine(String amount) {
    return 'You’re in for $amount.';
  }

  @override
  String chipInTakeBack(String amount) {
    return 'Take back your $amount';
  }

  @override
  String get chipInTakingBack => 'Taking it back';

  @override
  String get chipInLoading => 'Loading the chip-in';

  @override
  String get chipInLoadFailedTitle => 'Couldn’t load the chip-in';

  @override
  String get chipInGoneTitle => 'This chip-in isn’t open';

  @override
  String get chipInGoneMessage =>
      'It may have been cancelled, or the plan has closed.';

  @override
  String get chipInProblemStarted =>
      'Someone has just started one. Here it is.';

  @override
  String get chipInProblemNotOrganiser => 'Only the organizer can change this.';

  @override
  String get chipInProblemOthersPaid =>
      'Friends have chipped in, so it can’t be cancelled now.';

  @override
  String get chipInProblemRefused =>
      'That didn’t go through. Check the gift and amounts and try again.';

  @override
  String get chipInProblemNotFound => 'This chip-in isn’t open any more.';

  @override
  String chipInProblemUnreachable(String appName) {
    return 'Couldn’t reach $appName. Check your connection and try again.';
  }

  @override
  String get wishlistGroupChipIn => 'The group’s chip-in';

  @override
  String wishlistGroupChipInLabel(String wish) {
    return 'The group’s chip-in for $wish. Opens the chip-in.';
  }

  @override
  String photosMore(int count) {
    return '+$count';
  }

  @override
  String get photosEventPage => 'Photos';

  @override
  String photosEventPageCount(int count) {
    return 'Photos · $count';
  }

  @override
  String get photosEventPageAdding => 'Photos, adding';

  @override
  String get photosEventDetails => 'Details';

  @override
  String get photosEventPagesLabel => 'Event pages';

  @override
  String photosEventFromYou(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0 from you';
  }

  @override
  String photosEventFromOne(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0 from $name';
  }

  @override
  String photosEventFromOneAndYou(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0 from $name and you';
  }

  @override
  String photosEventFromTwo(int count, String first, String second) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0 from $first and $second';
  }

  @override
  String photosEventFromPeople(int count, int people) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    String _temp1 = intl.Intl.pluralLogic(
      people,
      locale: localeName,
      other: '$people people',
      one: '1 person',
    );
    return '$_temp0 from $_temp1';
  }

  @override
  String get photosEventAdd => 'Add';

  @override
  String get photosEventAddPhotos => 'Add photos';

  @override
  String get photosEventEmptyTitle => 'No photos yet';

  @override
  String get photosEventEmptyPast =>
      'Add yours. Everyone in this event can see and save them.';

  @override
  String get photosEventEmptyLive =>
      'Add them as the night goes on. Everyone in the event sees them right away.';

  @override
  String get photosEventErrorTitle => 'Couldn’t load the photos';

  @override
  String get photosEventErrorMessage =>
      'Check your connection and try again. Nothing has been lost.';

  @override
  String get photosEventLoading => 'Loading photos';

  @override
  String photosEventSheetLine(String event) {
    return 'To $event. Everyone in the event sees them.';
  }

  @override
  String get photosEventChoose => 'Choose from your phone';

  @override
  String photosEventChooseNote(int limit) {
    return 'Up to $limit at a time';
  }

  @override
  String get photosEventTake => 'Take a photo';

  @override
  String photosEventAdding(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Adding $count photos',
      one: 'Adding 1 photo',
    );
    return '$_temp0';
  }

  @override
  String photosEventAddingDone(int done) {
    return '$done done. You can leave, they keep going.';
  }

  @override
  String photosEventFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos didn’t upload',
      one: '1 photo didn’t upload',
    );
    return '$_temp0';
  }

  @override
  String photosEventFailedNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Only you see these.',
      two: 'Only you see these two.',
      one: 'Only you see this one.',
    );
    return '$_temp0';
  }

  @override
  String get photosEventTryAgain => 'Try again';

  @override
  String photosEventCantAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos can’t be added',
      one: '1 photo can’t be added',
    );
    return '$_temp0';
  }

  @override
  String get photosEventCantAddFull => 'This event is full.';

  @override
  String get photosEventCantAddEnded => 'Rounds+ has ended for this group.';

  @override
  String get photosEventCantAddCancelled => 'This event was cancelled.';

  @override
  String get photosEventCantAddOther =>
      'Your phone couldn’t read them, or the event is gone.';

  @override
  String get photosEventRemoveFailed => 'Remove';

  @override
  String get photosEventOfflineTitle => 'You’re offline';

  @override
  String photosEventOfflineNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos will add when you’re back.',
      one: '1 photo will add when you’re back.',
    );
    return '$_temp0';
  }

  @override
  String get photosEventFullTitle => 'This event is full';

  @override
  String photosEventFullNote(int limit) {
    return 'It holds $limit photos. Remove one to add another.';
  }

  @override
  String photosEventPhoto(String name) {
    return 'Photo from $name';
  }

  @override
  String get photosEventPhotoYours => 'Your photo';

  @override
  String get photosEventPhotoSomeone => 'Photo';

  @override
  String get photosEventUploading => 'Photo uploading';

  @override
  String get photosEventWaiting => 'Photo waiting to upload';

  @override
  String get photoOpenSave => 'Save';

  @override
  String get photoOpenSaved => 'Saved';

  @override
  String get photoOpenShare => 'Share';

  @override
  String get photoOpenClose => 'Close';

  @override
  String get photoOpenMore => 'More';

  @override
  String photoOpenCount(int position, int count) {
    return '$position of $count';
  }

  @override
  String get photoOpenYou => 'You';

  @override
  String get photoOpenSomeone => 'Someone';

  @override
  String photoOpenLabel(int position, int count, String name, String when) {
    return 'Photo $position of $count, added by $name, $when';
  }

  @override
  String photoOpenLabelYours(int position, int count, String when) {
    return 'Photo $position of $count, added by you, $when';
  }

  @override
  String get photoOpenSavedToast => 'Saved to your phone';

  @override
  String get photoOpenSaveFailed => 'Couldn’t save the photo. Try again.';

  @override
  String photoOpenSaveOffTitle(String appName) {
    return '$appName can’t save photos';
  }

  @override
  String photoOpenSaveOffMessage(String appName) {
    return 'Adding to your photos is turned off for $appName. Turn it on in Settings, then save again.';
  }

  @override
  String get photoOpenSaveOffSettings => 'Open Settings';

  @override
  String get photoOpenSaveOffNotNow => 'Not now';

  @override
  String photoOpenShareName(String event) {
    return 'Photo from $event';
  }

  @override
  String photoOpenShareNamePlain(String appName) {
    return '$appName photo';
  }

  @override
  String get photoOpenShareFailed =>
      'Couldn’t share the photo. Check your connection and try again.';

  @override
  String get photoOpenMenuYours => 'Your photo';

  @override
  String photoOpenMenuTheirs(String name) {
    return '$name’s photo';
  }

  @override
  String get photoOpenMenuSomeones => 'Someone’s photo';

  @override
  String get photoOpenReport => 'Report photo';

  @override
  String get photoOpenRemove => 'Remove photo';

  @override
  String get photoOpenRemoveTitle => 'Remove this photo?';

  @override
  String get photoOpenRemoveMessage =>
      'It’s removed for everyone in the group, and from the album. Copies people saved stay on their phones.';

  @override
  String get photoOpenCancel => 'Cancel';

  @override
  String get photoOpenRemovedToast => 'Photo removed';

  @override
  String get photoOpenRemoveFailed =>
      'Couldn’t remove the photo. Check your connection and try again.';

  @override
  String get photoOpenReportTitle => 'Report this photo?';

  @override
  String photoOpenReportMessage(String appName, String name) {
    return 'It’s hidden for you right away and sent to the $appName team to review. $name isn’t told who reported it.';
  }

  @override
  String photoOpenReportMessageSomeone(String appName) {
    return 'It’s hidden for you right away and sent to the $appName team to review. Whoever added it isn’t told who reported it.';
  }

  @override
  String get photoOpenReportedToast =>
      'Thanks. It’s hidden for you while we look.';

  @override
  String get photoOpenReportFailed =>
      'Couldn’t send the report. Check your connection and try again.';

  @override
  String get photoOpenGoneToast => 'That photo was just removed';

  @override
  String get photoOpenLoadFailedTitle => 'Couldn’t load this photo';

  @override
  String get photoOpenLoadFailedMessage =>
      'Check your connection and try again.';

  @override
  String get photosAlbumTitle => 'Album';

  @override
  String photosAlbumSubtitle(String group, String counts) {
    return '$group · $counts';
  }

  @override
  String photosAlbumCounts(int photos, int events) {
    String _temp0 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '$photos photos',
      one: '1 photo',
    );
    String _temp1 = intl.Intl.pluralLogic(
      events,
      locale: localeName,
      other: '$events events',
      one: '1 event',
    );
    return '$_temp0 from $_temp1';
  }

  @override
  String get photosAlbumNone => 'No photos yet';

  @override
  String get photosAlbumYearsLabel => 'Jump to a year';

  @override
  String photosAlbumEventLine(DateTime day, int count) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dayString = dayDateFormat.format(day);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$dayString · $_temp0';
  }

  @override
  String photosAlbumPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0';
  }

  @override
  String photosAlbumPhoto(String event) {
    return 'Photo from $event';
  }

  @override
  String photosAlbumMore(int count, String event) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more photos',
      one: '1 more photo',
    );
    return '$_temp0 from $event';
  }

  @override
  String photosAlbumCardLine(int count, String event) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0 · newest from $event';
  }

  @override
  String photosAlbumCardLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return 'Album, $_temp0';
  }

  @override
  String get photosAlbumEmptyTitle => 'Every event, in one place';

  @override
  String get photosAlbumEmptyMessage =>
      'Photos you all add to events land here. Past events count too, so start with one you remember.';

  @override
  String get photosAlbumEmptyAction => 'Pick a past event';

  @override
  String get photosAlbumLoadFailedTitle => 'Couldn’t load the album';

  @override
  String get photosAlbumLoadFailedMessage =>
      'Check your connection and try again. Nothing has been lost.';

  @override
  String photosLockedEndedOn(String date) {
    return 'Rounds+ ended on $date';
  }

  @override
  String get photosLockedEnded => 'Rounds+ ended';

  @override
  String get photosLockedEndedKept => 'You can still see and save every photo.';

  @override
  String get chatReactMoreLabel => 'React with another emoji';

  @override
  String get chatEmojiPickLabel => 'Pick an emoji';

  @override
  String get chatEmojiLetterHint =>
      'That’s a letter. Tap ☺ on your keyboard for emoji.';

  @override
  String pushChatReactionEmojiTitle(String title) {
    return '$title';
  }

  @override
  String pushChatReactionEmojiBody(String name, String emoji, String message) {
    return '$name reacted $emoji: $message';
  }

  @override
  String limitsPollMoreChoices(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'and $count more choices',
      one: 'and 1 more choice',
    );
    return '$_temp0';
  }

  @override
  String get limitsShowFewer => 'Show fewer';

  @override
  String limitsWishShowAll(int count) {
    return 'Show all $count links';
  }

  @override
  String get limitsChatKept => 'Messages are kept';

  @override
  String get limitsChatKeptEmpty =>
      'Everyone in the group can read this chat. Messages are kept.';

  @override
  String limitsChatLocked(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return 'Older messages are locked until Rounds+ is renewed. They’re deleted on $dayString.';
  }

  @override
  String limitsChatClearing(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return 'Without Rounds+, messages over a year old are deleted on $dayString.';
  }

  @override
  String pushRsvpNudgeBodyPlayful(String name, String when) {
    return '$name is looking at your empty chair. $when.';
  }

  @override
  String pushRsvpNudgeBodyDry(String name, String when) {
    return '$name is still waiting on your answer. $when.';
  }

  @override
  String pushPollNudgeBodyPlayful(String name) {
    return '$name can’t pick a day without you. Which ones work?';
  }

  @override
  String pushPollNudgeBodyDry(String name) {
    return '$name has a poll. You have a calendar.';
  }

  @override
  String pushSantaNudgeBodyPlayful(String name) {
    return '$name is passing the Secret Santa hat. Are you in?';
  }

  @override
  String pushSantaNudgeBodyDry(String name) {
    return 'Secret Santa needs a yes or a no. $name would take either.';
  }

  @override
  String pushBalanceNudgeBodyPlayful(String name, String amount) {
    return 'You owe $name $amount. Make their day?';
  }

  @override
  String pushBalanceNudgeBodyDry(String name, String amount) {
    return 'You owe $name $amount. $name remembers.';
  }

  @override
  String pushNudgeAnswerBodyPlayful(String name) {
    return '$name is saving you a spot. Are you in?';
  }

  @override
  String pushNudgeAnswerBodyDry(String name) {
    return '$name needs a number. Are you one of them?';
  }

  @override
  String pushNudgePayNoteBodyPlayful(String name, String note) {
    return '$name’s wallet says hi, about $note. Your share is in Rounds.';
  }

  @override
  String pushNudgePayNoteBodyDry(String note) {
    return 'There’s still the matter of $note. Your share is in Rounds.';
  }

  @override
  String pushNudgePayBodyPlayful(String name) {
    return '$name’s wallet says hi. Your share is in Rounds.';
  }

  @override
  String get pushNudgePayBodyDry =>
      'Your share hasn’t paid itself. It’s in Rounds.';

  @override
  String pushNudgeAnswerAndPayBodyPlayful(String name) {
    return '$name has two questions: are you in, and is your share?';
  }

  @override
  String pushNudgeAnswerAndPayBodyDry(String name) {
    return '$name needs an answer and your share. In that order.';
  }

  @override
  String pushNudgePayAndBringBodyPlayful(String name) {
    return '$name is rounding up shares and the bring list. Take a look?';
  }

  @override
  String get pushNudgePayAndBringBodyDry =>
      'Your share and the bring list both remember you.';

  @override
  String pushNudgeBringOneBodyPlayful(String label) {
    return '$label is looking for a ride. Can you bring it?';
  }

  @override
  String pushNudgeBringOneBodyDry(String label) {
    return '$label: still nobody. Can you bring it?';
  }

  @override
  String pushNudgeBringTwoBodyPlayful(String label, String label2) {
    return '$label and $label2 are looking for a ride. Can you bring one?';
  }

  @override
  String pushNudgeBringTwoBodyDry(String label, String label2) {
    return '$label and $label2: still nobody. Can you bring one?';
  }

  @override
  String pushNudgeBringMoreBodyPlayful(String label, String label2) {
    return '$label, $label2 and more are looking for a ride. Can you bring one?';
  }

  @override
  String pushNudgeBringMoreBodyDry(String label, String label2) {
    return '$label, $label2 and more: still nobody. Can you bring one?';
  }

  @override
  String get pushNudgeAutoAnswerBodyPlayful =>
      'There’s a you-shaped gap on the list. Are you going?';

  @override
  String get pushNudgeAutoAnswerBodyDry =>
      'Yes or no. Both are answers. Are you going?';

  @override
  String get pushNudgeAutoPayBodyPlayful =>
      'Your share is feeling left out. It’s in Rounds.';

  @override
  String get pushNudgeAutoPayBodyDry =>
      'Your share is still open. So is Rounds.';

  @override
  String get pushNudgeAutoAnswerAndPayBodyPlayful =>
      'Two little things: are you going, and your share is still open.';

  @override
  String get pushNudgeAutoAnswerAndPayBodyDry =>
      'No answer, open share. Are you going?';

  @override
  String get pushNudgeAutoPayAndBringBodyPlayful =>
      'Your share and the bring list are asking about you. Go say hi.';

  @override
  String get pushNudgeAutoPayAndBringBodyDry =>
      'Your share and the bring list are waiting. Quietly.';

  @override
  String get nudgeVoiceTitle => 'Nudge voice';

  @override
  String get nudgeVoiceDetail => 'How nudges sound.';

  @override
  String nudgeVoiceIntro(String app, String group) {
    return 'How $app words its nudges in $group.';
  }

  @override
  String get nudgeVoiceSamplesLabel => 'How nudges sound';

  @override
  String get nudgeVoiceSampleEvent => 'Game night';

  @override
  String get nudgeVoiceSampleItem => 'Ice';

  @override
  String get nudgeVoiceStandard => 'Standard';

  @override
  String get nudgeVoiceStandardDetail => 'The words you know';

  @override
  String get nudgeVoicePlayful => 'Playful';

  @override
  String get nudgeVoicePlayfulDetail => 'A little silly';

  @override
  String get nudgeVoiceDry => 'Dry';

  @override
  String get nudgeVoiceDryDetail => 'Straight to the point';

  @override
  String nudgeVoiceSpoken(String name, String detail) {
    return '$name. $detail';
  }

  @override
  String nudgeVoiceSpokenOn(String name, String detail) {
    return '$name, on now. $detail';
  }

  @override
  String nudgeVoiceFoot(String group) {
    return 'Everyone in $group gets nudges this way. Only the owner can change it.';
  }

  @override
  String get nudgeVoiceFailed => 'Couldn’t change the voice. Try again.';

  @override
  String get nudgeVoiceLoadFailedTitle => 'Couldn’t load the voice';

  @override
  String get nudgeVoiceLoadFailedMessage =>
      'Check your connection and try again.';

  @override
  String nudgeVoiceBell(String title, String sentence) {
    return '$title · $sentence';
  }

  @override
  String pushPassSplitTitle(String title) {
    return '$title';
  }

  @override
  String pushPassSplitBody(String name, String count, String share) {
    return '$name split Rounds+ among $count of you. Your share is $share.';
  }

  @override
  String get searchGlass => 'Search';

  @override
  String get searchBack => 'Search';

  @override
  String searchFieldHint(String group) {
    return 'Search $group';
  }

  @override
  String get searchCancel => 'Cancel';

  @override
  String get searchClear => 'Clear';

  @override
  String get searchKindEvents => 'Events';

  @override
  String get searchKindMessages => 'Messages';

  @override
  String get searchKindPlaces => 'Places';

  @override
  String get searchIntroEvents => 'By name or place, past ones too';

  @override
  String get searchIntroMessages => 'In the crew chat and event chats';

  @override
  String get searchIntroPlaces => 'Anywhere the group has been';

  @override
  String searchShowAll(int count) {
    return 'Show all $count';
  }

  @override
  String get searchShowFewer => 'Show fewer';

  @override
  String searchNewestOnly(int count) {
    return 'Showing the newest $count. Add another word to find older ones.';
  }

  @override
  String searchNothingTitle(String query) {
    return 'Nothing for “$query”';
  }

  @override
  String get searchNothingBody =>
      'Try fewer letters or another word. Messages that have cleared can’t be found.';

  @override
  String get searchOfflineTitle => 'Search needs a connection';

  @override
  String get searchOfflineBody =>
      'Your words stay here. It searches when you’re back.';

  @override
  String get searchFailedTitle => 'That search didn’t load';

  @override
  String get searchFailedBody => 'Your words are still here.';

  @override
  String get searchFailedRetry => 'Try again';

  @override
  String searchEventDay(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String searchEventDayOfYear(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String get searchMessageYou => 'You';

  @override
  String get searchMessageSomeone => 'Someone';

  @override
  String get searchMessageCrewChat => 'Crew chat';

  @override
  String searchMessageWeekday(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String searchMessageDay(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String searchMessageDayOfYear(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String searchMessageSpoken(
    String name,
    String when,
    String words,
    String where,
  ) {
    return '$name, $when. $words $where';
  }

  @override
  String searchPlaceEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events',
      one: '1 event',
    );
    return '$_temp0';
  }

  @override
  String get searchPlaceDirections => 'Directions';

  @override
  String get searchPlaceLatest => 'Latest here';

  @override
  String searchPlaceMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more events here',
      one: '1 more event here',
    );
    return '$_temp0';
  }

  @override
  String get searchMessageGone => 'That message isn’t there anymore';

  @override
  String get searchToNewest => 'Go to the newest messages';

  @override
  String get groupThemeTitle => 'Theme';

  @override
  String get groupThemeOriginal => 'Original';

  @override
  String get groupThemeOcean => 'Ocean';

  @override
  String get groupThemeForest => 'Forest';

  @override
  String get groupThemeSunset => 'Sunset';

  @override
  String get groupThemeMono => 'Mono';

  @override
  String groupThemeIntro(String group) {
    return 'How Rounds looks for everyone in $group.';
  }

  @override
  String get groupThemeOriginalDetail => 'The look everyone has';

  @override
  String get groupThemeOceanDetail => 'Deep blue with a sandy accent';

  @override
  String get groupThemeForestDetail => 'Dark green with a clay accent';

  @override
  String get groupThemeSunsetDetail => 'Burnt orange with soft pink';

  @override
  String get groupThemeMonoDetail => 'Black, white and gray';

  @override
  String groupThemeOnNow(String theme) {
    return '$theme, on now';
  }

  @override
  String get groupThemeFoot =>
      'Themes come with Rounds+. If it ends, the group goes back to Original.';

  @override
  String get groupThemeFailed => 'Couldn’t change the theme. Try again.';

  @override
  String get groupThemeOnlyOwner =>
      'Only the owner can rename the group, change its photo or theme, or remove members.';

  @override
  String get plusLeavingTitle => 'Apple keeps charging you';

  @override
  String plusLeavingDetail(String appName) {
    return '$appName can’t stop it. Turn off renewal first.';
  }

  @override
  String plusLeavingDetailKeeps(String appName, String groupName, String date) {
    return '$appName can’t stop it. Turn off renewal first. $groupName keeps Rounds+ until $date.';
  }

  @override
  String plusLeavingAccountDetail(int more, String groupName, String appName) {
    String _temp0 = intl.Intl.pluralLogic(
      more,
      locale: localeName,
      other: 'You pay for $groupName and $more more.',
      zero: 'You pay for $groupName.',
    );
    return '$_temp0 $appName can’t stop it, so turn off renewal first.';
  }

  @override
  String get plusLeavingOpen => 'Open Apple';

  @override
  String get plusBuyTitle => 'Rounds+';

  @override
  String get plusBuyRestore => 'Restore';

  @override
  String plusBuyWho(int count, String group) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'One of you pays, all $count of $group get it.',
      two: 'One of you pays, both of $group get it.',
      one: 'You pay, everyone who joins $group gets it.',
    );
    return '$_temp0';
  }

  @override
  String plusBuyWhoTaken(int count, String group) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'It’s on for all $count of $group.',
      two: 'It’s on for both of $group.',
      one: 'It’s on for $group.',
    );
    return '$_temp0';
  }

  @override
  String plusBuyWhoEnded(String day) {
    return 'It ended on $day. Everything’s still here.';
  }

  @override
  String plusBuyWhoOnlyIphone(int count, String group) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'One of you gets it, all $count of $group have it.',
      two: 'One of you gets it, both of $group have it.',
      one: 'You get it, everyone who joins $group has it.',
    );
    return '$_temp0';
  }

  @override
  String get plusBuyGets => 'What you get';

  @override
  String get plusBuyGetsPhotos => 'Photos on every event';

  @override
  String get plusBuyGetsPhotosDetail => 'Past ones too, all kept in one album.';

  @override
  String get plusBuyGetsTheme => 'A theme for the group';

  @override
  String get plusBuyGetsThemeDetail => 'Ocean, Forest, Sunset or Mono.';

  @override
  String get plusBuyGetsChats => 'Chats that stay longer';

  @override
  String get plusBuyGetsChatsDetail =>
      'A month for events. The crew chat is kept.';

  @override
  String get plusBuyGetsSearch => 'Search';

  @override
  String get plusBuyGetsSearchDetail =>
      'Find an address, an old plan or a message.';

  @override
  String get plusBuyGetsRoom => 'Room for more';

  @override
  String get plusBuyGetsRoomDetail =>
      'Any emoji, longer wishlists, bigger polls.';

  @override
  String get plusBuyGetsExtras => 'App icons and nudge voices';

  @override
  String get plusBuyGetsExtrasDetail => 'Small extras for all of you.';

  @override
  String get plusBuyPlans => 'How to pay';

  @override
  String get plusBuyYearly => 'Yearly';

  @override
  String get plusBuyMonthly => 'Monthly';

  @override
  String get plusBuyAYear => 'a year';

  @override
  String get plusBuyAMonth => 'a month';

  @override
  String plusBuySave(int percent) {
    return 'Save $percent%';
  }

  @override
  String plusBuyGetYearly(String price) {
    return 'Get Rounds+ for $price a year';
  }

  @override
  String plusBuyGetMonthly(String price) {
    return 'Get Rounds+ for $price a month';
  }

  @override
  String get plusBuyAsking => 'Getting the prices';

  @override
  String get plusBuyTurningOn => 'Turning on Rounds+';

  @override
  String get plusBuyRenewsYearly =>
      'Renews every year until you turn it off, in your Apple account. Apple takes the payment.';

  @override
  String get plusBuyRenewsMonthly =>
      'Renews every month until you turn it off, in your Apple account. Apple takes the payment.';

  @override
  String plusBuyPages(String terms, String privacy) {
    return '$terms and $privacy.';
  }

  @override
  String get plusBuyTerms => 'Terms';

  @override
  String get plusBuyPrivacy => 'Privacy';

  @override
  String get plusBuyFailed => 'That didn’t go through. You weren’t charged.';

  @override
  String get plusBuyNoStore => 'Couldn’t reach the App Store.';

  @override
  String get plusBuyNoneFound => 'No Rounds+ found on this Apple account.';

  @override
  String get plusBuyTryAgain => 'Try again';

  @override
  String get plusBuySlowTitle => 'You’ve paid, and it’s on its way';

  @override
  String get plusBuySlowDetail =>
      'Rounds+ turns on by itself. You can close this.';

  @override
  String plusBuySlowHelp(String email) {
    return 'Still not on in an hour? Tap Restore, or email $email.';
  }

  @override
  String get plusBuyPendingTitle => 'Waiting for a yes';

  @override
  String get plusBuyPendingDetail =>
      'Apple asked your parent or guardian. Rounds+ turns on once they approve it.';

  @override
  String plusBuyTaken(String name) {
    return 'Rounds+ is on $name';
  }

  @override
  String get plusBuyTakenYou => 'Rounds+ is on you';

  @override
  String get plusBuyTakenAlready => 'Rounds+ is already on';

  @override
  String get plusBuyTakenNow =>
      'They got it a minute ago, so there’s nothing to pay.';

  @override
  String get plusBuyTakenToday =>
      'They got it today, so there’s nothing to pay.';

  @override
  String plusBuyTakenOn(String day) {
    return 'They got it on $day, so there’s nothing to pay.';
  }

  @override
  String get plusBuyTakenPaid => 'It’s paid for, so there’s nothing to pay.';

  @override
  String get plusBuyOnlyIphoneTitle => 'Buy on an iPhone for now';

  @override
  String plusBuyOnlyIphoneDetail(String group) {
    return 'Once anyone in $group gets it there, it’s on for everyone here too.';
  }

  @override
  String get plusBuyThanksTitle => 'This round’s';

  @override
  String get plusBuyThanksTitleEnd => 'on you';

  @override
  String plusBuyThanksWho(int count, String group) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rounds+ is on for all $count of $group.',
      two: 'Rounds+ is on for both of $group.',
      one: 'Rounds+ is on for $group.',
    );
    return '$_temp0';
  }

  @override
  String plusBuyThanksFaces(String group) {
    return 'Everyone in $group';
  }

  @override
  String get plusBuyFirst => 'Good first things';

  @override
  String get plusBuyFirstPhotos => 'Add photos to a past event';

  @override
  String plusBuyFirstPhotosDetail(String event) {
    return '$event was your last one.';
  }

  @override
  String get plusBuyFirstTheme => 'Pick a theme';

  @override
  String get plusBuyFirstThemeDetail => 'Everyone in the group sees it.';

  @override
  String get plusBuyFirstIcon => 'Pick your app icon';

  @override
  String get plusBuyFirstIconDetail => 'Five new ones, just for your phone.';

  @override
  String plusBuyThanksFoot(String name) {
    return 'In Group settings, everyone sees “Rounds+ is on $name”.';
  }

  @override
  String get plusBuyDone => 'Done';

  @override
  String plusBuyRestored(String group) {
    return 'Rounds+ is back on for $group.';
  }

  @override
  String get plusPassRow => 'Rounds+';

  @override
  String get plusPassOn => 'On';

  @override
  String get plusPassRowYou => 'On you';

  @override
  String plusPassRowYouRenews(String date) {
    return 'On you · renews $date';
  }

  @override
  String plusPassRowYouEnds(String date) {
    return 'On you · ends $date';
  }

  @override
  String plusPassRowYouStays(String date) {
    return 'On you · stays on until $date';
  }

  @override
  String plusPassRowOther(String name) {
    return 'On $name';
  }

  @override
  String plusPassRowOtherRenews(String name, String date) {
    return 'On $name · renews $date';
  }

  @override
  String plusPassRowOtherEnds(String name, String date) {
    return 'On $name · ends $date';
  }

  @override
  String plusPassRowEnds(String date) {
    return 'Ends $date';
  }

  @override
  String plusPassEndedOn(String date) {
    return 'Rounds+ ended on $date';
  }

  @override
  String get plusPassEnded => 'Rounds+ ended';

  @override
  String get plusPassEndedKept => 'Nothing was deleted.';

  @override
  String get plusPassRenew => 'Renew';

  @override
  String get plusPassTitle => 'Rounds+';

  @override
  String get plusPassLoadFailedTitle => 'Couldn’t load this page';

  @override
  String get plusPassLoadFailedMessage =>
      'Check your connection and try again.';

  @override
  String plusPassEndsChip(String date) {
    return 'Ends $date';
  }

  @override
  String get plusPassIsOnYou => 'Rounds+ is on you';

  @override
  String plusPassIsOnName(String name) {
    return 'Rounds+ is on $name';
  }

  @override
  String get plusPassIsOnNobody => 'Rounds+ is on';

  @override
  String plusPassSince(String date) {
    return 'Since $date.';
  }

  @override
  String plusPassSinceThanks(String date) {
    return 'Since $date. Thanks for this one.';
  }

  @override
  String plusPassLeft(String name, String date) {
    return '$name left the group. It’s paid until $date.';
  }

  @override
  String plusPassPaidUntil(String date) {
    return 'It’s paid until $date.';
  }

  @override
  String get plusPassPlan => 'Plan';

  @override
  String get plusPassYearly => 'Yearly';

  @override
  String get plusPassMonthly => 'Monthly';

  @override
  String get plusPassRenews => 'Renews';

  @override
  String get plusPassEnds => 'Ends';

  @override
  String get plusPassStays => 'Stays on until';

  @override
  String get plusPassManage => 'Manage with Apple';

  @override
  String get plusPassManageDetail => 'Change the plan or turn off renewal.';

  @override
  String get plusPassKeep => 'Keep Rounds+';

  @override
  String get plusPassKeepDetail => 'Turn renewal back on with Apple.';

  @override
  String get plusPassGrace => 'Apple couldn’t take the payment';

  @override
  String plusPassGraceDetail(String date) {
    return 'Rounds+ stays on until $date. Only you see this.';
  }

  @override
  String get plusPassFix => 'Fix it';

  @override
  String plusPassHas(String group) {
    return 'What $group has';
  }

  @override
  String get plusPassChats => 'Chats';

  @override
  String get plusPassChatsDetail =>
      'Event chats stay a month. The crew chat is kept.';

  @override
  String get plusPassSearch => 'Search';

  @override
  String get plusPassSearchDetail => 'Events, the crew chat, and any address.';

  @override
  String get plusPassRoom => 'More room';

  @override
  String plusPassRoomDetail(int links, int choices, int days) {
    return 'Any emoji, $links wishlist links, $choices poll choices, $days days to find a date.';
  }

  @override
  String plusPassIconYours(String icon) {
    return 'Yours is $icon';
  }

  @override
  String plusPassOnlyBuyer(String name) {
    return '$name pays Apple. Only $name can change it.';
  }

  @override
  String get plusPassAfter =>
      'After that, anyone here can get it again. Nothing is deleted.';

  @override
  String get plusPassTest => 'Test pass';

  @override
  String get plusPassTestOff => 'Off';

  @override
  String get plusPassTestActive => 'Active';

  @override
  String get plusPassTestGrace => 'Grace';

  @override
  String get plusPassTestLapsed => 'Lapsed';

  @override
  String get plusPassTestFailed =>
      'Couldn’t change the test pass. Its switch may be off on this server.';

  @override
  String get photosAskTitle => 'Got photos from last night?';

  @override
  String get collageTitle => 'Collage';

  @override
  String get eventCoverTitle => 'Event cover';

  @override
  String get photosAskTitleDay => 'Got photos from yesterday?';

  @override
  String get photosAskBody =>
      'They go on the event, not in the chat, and they stay after the chat clears.';

  @override
  String get photosAskCountTitle => 'Photos from last night';

  @override
  String get photosAskCountTitleDay => 'Photos from yesterday';

  @override
  String get photosAskSeeAll => 'See all';

  @override
  String photosAskClearsTitle(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMd(localeName);
    final String dayString = dayDateFormat.format(day);

    return 'This chat clears on $dayString';
  }

  @override
  String photosAskClearsStay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Your $count photos stay on the event.',
      one: 'Your 1 photo stays on the event.',
    );
    return '$_temp0';
  }

  @override
  String photosAskClearsStayAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Your $count photos stay',
      one: 'Your 1 photo stays',
    );
    return '$_temp0 on the event. Still have some on your phone? Add them now.';
  }

  @override
  String get photosAskClearsAdd =>
      'Still have photos on your phone? Add them to the event now, and they stay.';

  @override
  String photosAskCardLine(String app) {
    return '$app asked for photos';
  }

  @override
  String get photosAskCardLineClears => 'This chat clears soon';

  @override
  String inboxPhotoAsk(String title) {
    return 'Got photos from $title last night? Add them for everyone.';
  }

  @override
  String inboxPhotoAskDay(String title) {
    return 'Got photos from $title yesterday? Add them for everyone.';
  }

  @override
  String pushPhotoAskTitle(String title) {
    return '$title';
  }

  @override
  String get pushPhotoAskBody =>
      'Got photos from last night? Add them for everyone.';

  @override
  String pushPhotoAskDayTitle(String title) {
    return '$title';
  }

  @override
  String get pushPhotoAskDayBody =>
      'Got photos from yesterday? Add them for everyone.';

  @override
  String get collageNext => 'Next';

  @override
  String collagePicked(int count, int limit) {
    return '$count of $limit picked';
  }

  @override
  String collagePickedAll(int count, int limit) {
    return '$count of $limit picked. Tap one to swap it out.';
  }

  @override
  String collagePhotoPicked(String photo, int number) {
    return '$photo, number $number';
  }

  @override
  String get collageBack => 'Photos';

  @override
  String get collageLayouts => 'Layout';

  @override
  String get collageLayoutGrid => 'Grid';

  @override
  String get collageLayoutBig => 'Big one';

  @override
  String get collageLayoutPrints => 'Prints';

  @override
  String collageDay(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.yMMMMd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String collageLabel(int count, String event) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Collage of $count photos from $event',
      one: 'Collage of 1 photo from $event',
    );
    return '$_temp0';
  }

  @override
  String get collageShare => 'Share';

  @override
  String get collageMaking => 'Making it…';

  @override
  String collageFileName(String event) {
    return '$event collage';
  }

  @override
  String get collageFailed =>
      'Couldn’t make the collage. Check your connection and try again.';

  @override
  String get eventCoverRowNote => 'On Home and the event.';

  @override
  String get eventCoverAdd => 'Add';

  @override
  String get eventCoverChange => 'Change';

  @override
  String get eventCoverMenuNote => 'A picture for Home and the event';

  @override
  String eventCoverPastMenuLine(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString · You hosted';
  }

  @override
  String get eventCoverPastMenuNote => 'Pick the photo on top';

  @override
  String get eventCoverMakeCollage => 'Make a collage';

  @override
  String get eventCoverChoosePhone => 'Choose from your phone';

  @override
  String get eventCoverChooseEvent => 'Use a photo from this event';

  @override
  String get eventCoverRemove => 'Remove cover';

  @override
  String get eventCoverRemoveNote => 'The photo stays in Photos';

  @override
  String get eventCoverRemoved => 'Cover removed.';

  @override
  String get eventCoverRemovedStays =>
      'Cover removed. The photo stays in Photos.';

  @override
  String get eventCoverChangeFailed =>
      'The cover didn’t change. Check your connection and try again.';

  @override
  String get eventCoverDone => 'Done';

  @override
  String get eventCoverPickNote => 'Everyone in the event sees it.';

  @override
  String get eventCoverNone => 'No cover';

  @override
  String get eventCoverPickToday => 'Today';

  @override
  String eventCoverPhotoLabel(int position, int count) {
    return 'Photo $position of $count';
  }

  @override
  String get eventCoverUploading => 'The cover is uploading';

  @override
  String get eventCoverUploadFailed => 'The cover didn’t upload';

  @override
  String get eventCoverUploadFailedNote => 'Only you see this.';

  @override
  String get eventCoverTryAgain => 'Try again';

  @override
  String get eventCoverMake => 'Make it the event cover';

  @override
  String get eventCoverStop => 'Stop using as cover';

  @override
  String get eventCoverIs => 'The event cover';

  @override
  String get eventCoverGoesToo => 'The event loses its cover too';

  @override
  String get eventCoverMade => 'It’s the event cover now.';

  @override
  String get eventCoverLastWeekend => 'Last weekend';

  @override
  String get eventCoverThisWeekend => 'This weekend';

  @override
  String get eventCoverPastWeek => 'This past week';

  @override
  String get eventCoverSeePhotos => 'See photos';

  @override
  String eventCoverPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0';
  }

  @override
  String get eventCoverMark => 'Cover';

  @override
  String get eventCoverOnNow => 'On now';
}
