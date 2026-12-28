import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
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

  /// The fourth tab's label (MvpMoney's tab bar; Sprint 10).
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get tabMoney;

  /// An amount of whole dollars, with no cents: "$18" (MvpMoney's rows and totals). Read through MoneyWords.amount, never on its own.
  ///
  /// In en, this message translates to:
  /// **'{amount}'**
  String moneyAmountWhole(double amount);

  /// An amount with its cents: "$96.00", "$12.50" (MvpExpense's total and each share, Add expense's amount, and any amount with cents). Read through MoneyWords.
  ///
  /// In en, this message translates to:
  /// **'{amount}'**
  String moneyAmountCents(double amount);

  /// Home: the heading over what you owe and are owed, under Coming up (MvpHome). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Balances'**
  String get homeBalancesHeading;

  /// Home: Balances' link to the Money tab, at the end of its heading (MvpHome). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Settle up'**
  String get homeBalancesSettleUp;

  /// Home's Balances and a member's Between you two: the title of a row of someone you owe (MvpHome, MvpMember: “You owe Jordan”). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'You owe {name}'**
  String homeBalancesRowYouOwe(String name);

  /// Home's Balances and a member's Between you two: the title of a row of someone who owes you (MvpHome: “Sam owes you”). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{name} owes you'**
  String homeBalancesRowOwesYou(String name);

  /// A member's profile: the overline over their pay links (MvpMember: “Pay Jordan”; MvpMemberNoPay). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Pay {name}'**
  String memberMoneyPayHeading(String name);

  /// A member's profile: the overline over what you owe each other (MvpMember, MvpMemberNoPay). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Between you two'**
  String get memberMoneyBetweenHeading;

  /// A member's profile: Between you two's one row when nothing is owed either way (MvpMemberNoPay). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'All square'**
  String get memberMoneySquareTitle;

  /// A member's profile: the line under “All square” (MvpMemberNoPay). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Nothing owed either way.'**
  String get memberMoneySquareMessage;

  /// Money tab: what a screen reader hears for the “+” in the top bar (MvpMoney, aria-label). Opens Add expense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get moneyTabAddExpense;

  /// Money tab: the words under the left total, everything you owe (MvpMoney).
  ///
  /// In en, this message translates to:
  /// **'You owe'**
  String get moneyTabYouOweTotal;

  /// Money tab: the words under the right total, everything owed to you (MvpMoney).
  ///
  /// In en, this message translates to:
  /// **'You’re owed'**
  String get moneyTabOwedTotal;

  /// Money tab: the label over the rows of people you owe (MvpMoney). Shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'You owe'**
  String get moneyTabYouOweHeading;

  /// Money tab: the label over the rows of people who owe you (MvpMoney). Shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Owed to you'**
  String get moneyTabOwedHeading;

  /// Money tab: the heading over every cost you're in, newest first (MvpMoney).
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get moneyTabActivityHeading;

  /// Money tab: a balance row's second line when its costs are on more than one event, joining one more title on (Motion 16: “Pizza night, Friendsgiving”).
  ///
  /// In en, this message translates to:
  /// **'{before}, {next}'**
  String moneyTabEventsJoin(String before, String next);

  /// Money tab and Home's Balances: the coral button on a row of someone you owe (MvpMoney). Opens Settle up. Off while offline.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get moneyTabPay;

  /// What a screen reader hears for a row of someone you owe (MvpMoney): the row opens Settle up.
  ///
  /// In en, this message translates to:
  /// **'You owe {name} {amount}'**
  String moneyTabRowYouOwe(String name, String amount);

  /// What a screen reader hears for a row of someone who owes you (MvpMoney): the row opens Owed to you.
  ///
  /// In en, this message translates to:
  /// **'{name} owes you {amount}'**
  String moneyTabRowOwesYou(String name, String amount);

  /// Money tab: an Activity row's second line, the cost's event and its whole amount (MvpMoney: “Friendsgiving · $96”).
  ///
  /// In en, this message translates to:
  /// **'{event} · {amount}'**
  String moneyTabActivityDetail(String event, String amount);

  /// Money tab: the chip on a cost with nothing left owed between you and it (MvpMoney).
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get moneyTabActivityPaid;

  /// Money tab: the chip on a cost you paid that one person still owes you on (MvpMoney: “Sam owes $12”).
  ///
  /// In en, this message translates to:
  /// **'{name} owes {amount}'**
  String moneyTabActivityOwes(String name, String amount);

  /// Money tab: the chip on a cost you paid that several people still owe you on, with what they owe together (Motion 16: “4 owe $64”).
  ///
  /// In en, this message translates to:
  /// **'{count} owe {amount}'**
  String moneyTabActivityOweCount(int count, String amount);

  /// Money tab: the chip on a cost someone else paid that you still owe your share of (MvpMoney: “You owe $18”).
  ///
  /// In en, this message translates to:
  /// **'You owe {amount}'**
  String moneyTabActivityYouOwe(String amount);

  /// Money tab, all square: the card's heading when there are costs but nobody owes anybody (MvpMoneySquare, Motion 6).
  ///
  /// In en, this message translates to:
  /// **'All square'**
  String get moneyTabSquareTitle;

  /// Money tab, all square: the card's line (MvpMoneySquare).
  ///
  /// In en, this message translates to:
  /// **'Nobody owes anybody.'**
  String get moneyTabSquareMessage;

  /// Money tab, no costs yet: the empty state's heading (MvpMoneyEmpty).
  ///
  /// In en, this message translates to:
  /// **'No costs yet'**
  String get moneyTabEmptyTitle;

  /// Money tab, no costs yet: the empty state's line (MvpMoneyEmpty).
  ///
  /// In en, this message translates to:
  /// **'Paid for something at an event? Add it and {appName} splits it evenly between everyone going.'**
  String moneyTabEmptyMessage(String appName);

  /// Money tab, no costs yet: the empty state's button (MvpMoneyEmpty). Opens Add expense.
  ///
  /// In en, this message translates to:
  /// **'Add an expense'**
  String get moneyTabEmptyAction;

  /// Money tab: the error state when the first load fails. No board draws it; worded as Crew's.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your money'**
  String get moneyTabLoadFailedTitle;

  /// Money tab: the error state's line, as Crew's.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again. Nothing has been lost.'**
  String get moneyTabLoadFailedMessage;

  /// Expense screen: the line under the cost's name, its event and who paid (MvpExpense: “Friendsgiving · Jordan paid”).
  ///
  /// In en, this message translates to:
  /// **'{event} · {name} paid'**
  String expenseScreenDetail(String event, String name);

  /// Expense screen, when you paid: the line under the cost's name (MvpExpenseMine: “Pizza night · You paid”).
  ///
  /// In en, this message translates to:
  /// **'{event} · You paid'**
  String expenseScreenDetailYou(String event);

  /// Expense screen: the line under the amount (MvpExpense: “Split evenly between 6 · $16.00 each”).
  ///
  /// In en, this message translates to:
  /// **'Split evenly between {count} · {each} each'**
  String expenseScreenSplit(int count, String each);

  /// Expense screen: the label over everyone in the cost (MvpExpense). Shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Who’s in'**
  String get expenseScreenWhosIn;

  /// Expense screen: your own row's name (MvpExpense).
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get expenseScreenYou;

  /// Expense screen: the chip on the payer's row (MvpExpense).
  ///
  /// In en, this message translates to:
  /// **'Paid for it'**
  String get expenseScreenPaidForIt;

  /// Expense screen: the chip on the row of someone who has paid their share (MvpExpense).
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get expenseScreenPaid;

  /// Expense screen: what someone still owes on this cost (MvpExpense: “Owes $16”).
  ///
  /// In en, this message translates to:
  /// **'Owes {amount}'**
  String expenseScreenOwes(String amount);

  /// Expense screen, someone else paid: the line under the list (MvpExpense).
  ///
  /// In en, this message translates to:
  /// **'Only {name} can change this expense, and only until someone pays their share.'**
  String expenseScreenOnlyPayer(String name);

  /// Expense screen, you paid and nobody has paid you yet: the line under the list. No board draws it; worded as MvpExpense's (Sprint 10 decision).
  ///
  /// In en, this message translates to:
  /// **'Only you can change this expense, and only until someone pays their share.'**
  String get expenseScreenOnlyYou;

  /// Expense screen, you paid and someone has paid you: the line under the list (MvpExpenseMine: “Two friends have paid, …”).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One friend has paid, so this expense can’t be changed or deleted any more.} =2{Two friends have paid, so this expense can’t be changed or deleted any more.} other{{count} friends have paid, so this expense can’t be changed or deleted any more.}}'**
  String expenseScreenLocked(int count);

  /// Expense screen, you paid and nobody has paid you yet: what a screen reader hears for the pencil in the top bar, which opens the form to change or delete it. No board draws it (Sprint 10 decision).
  ///
  /// In en, this message translates to:
  /// **'Edit expense'**
  String get expenseScreenEdit;

  /// Expense screen: the error state when the first load fails. No board draws it; worded as the event page's.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this expense'**
  String get expenseScreenLoadFailedTitle;

  /// Expense screen: the error state's line, as the event page's.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again. Nothing has been lost.'**
  String get expenseScreenLoadFailedMessage;

  /// Expense screen: the state for a cost that was deleted or that you can't see any more. Trying again can't help, so it offers the way back (ErrorState README). No board draws it.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t find this expense'**
  String get expenseScreenNotFoundTitle;

  /// Expense screen: the not found state's line.
  ///
  /// In en, this message translates to:
  /// **'It may have been deleted, or be for a group you’re not in any more.'**
  String get expenseScreenNotFoundMessage;

  /// Expense screen: its back button, opened from Owed to you's list of what someone owes you.
  ///
  /// In en, this message translates to:
  /// **'Owed to you'**
  String get expenseScreenBackOwed;

  /// Expense screen: the not found state's button, back to where it was opened from: Money, Home, Owed to you, or the event page.
  ///
  /// In en, this message translates to:
  /// **'Back to {screen}'**
  String expenseScreenNotFoundBack(String screen);

  /// Settle up: the line under the person's circle, over the amount (MvpSettle: “You owe Jordan”). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'You owe {name}'**
  String settleYouOwe(String name);

  /// Settle up and Owed to you: a share's second line, the event, the whole cost and how many it is split between (MvpSettle: “Cabin weekend · $108 split 6 ways”; MvpOwed). {total} is written through MoneyWords. A cost split one way has no “split”. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{event} · {total}} other{{event} · {total} split {count} ways}}'**
  String settleItemLine(int count, String event, String total);

  /// Settle up: the heading over the pay-link rows (MvpSettle: “Pay Jordan with”). Shown uppercase. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Pay {name} with'**
  String settlePayWith(String name);

  /// The pay-link row's name for Venmo (MvpSettle). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Venmo'**
  String get settlePayVenmo;

  /// The pay-link row's name for Cash App (MvpSettle). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Cash App'**
  String get settlePayCashApp;

  /// The pay-link row's name for Zelle (MvpSettle). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Zelle'**
  String get settlePayZelle;

  /// The letter on Venmo's tile, beside its row (MvpSettle). Screen readers skip it. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'V'**
  String get settlePayVenmoMark;

  /// The sign on Cash App's tile, beside its row (MvpSettle). Screen readers skip it. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'\$'**
  String get settlePayCashAppMark;

  /// The letter on Zelle's tile, beside its row (MvpSettle). Screen readers skip it. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Z'**
  String get settlePayZelleMark;

  /// The small button on a Venmo or Cash App row: opens it with the person and amount filled in (MvpSettle). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get settlePayOpen;

  /// The small button on the Zelle row: copies the handle (MvpSettle). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get settlePayCopy;

  /// The problem toast when the phone couldn't open a Venmo or Cash App link; Retry opens it again. No board words it. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open {payApp}. Try again.'**
  String settlePayOpenFailed(String payApp);

  /// The one line in place of the pay-link rows when the person gave none (MvpMemberNoPay). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'No pay links yet'**
  String get settleNoPayLinks;

  /// Under “No pay links yet” (MvpMemberNoPay: “Alex can add them in their profile.”). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{name} can add them in their profile.'**
  String settleNoPayLinksDetail(String name);

  /// The toast once Zelle's handle is copied on Settle up (MvpSettleZelle). {amount} is written through MoneyWords. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Copied. Send {name} {amount} from your bank app.'**
  String settleZelleCopied(String name, String amount);

  /// The toast once Zelle's handle is copied where no amount is owed, as on a member's profile. No board words it. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get settleZelleCopiedPlain;

  /// Settle up's and Owed to you's button that marks every unpaid share on that side paid (MvpSettle, MvpOwed). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Mark as paid'**
  String get settleMarkPaid;

  /// Mark as paid while it works, once it is slow, with the loader (Motion 6 · Mark as paid: “The button takes the loader if it's slow”). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Marking as paid'**
  String get settleMarkingPaid;

  /// Settle up: the line under Mark as paid when the person gave Venmo and Cash App (MvpSettle). {app} is the app's name, from the app config. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Venmo and Cash App open with {amount} filled in. Come back and mark it paid so {name} knows. {app} never touches the money.'**
  String settleCaptionBoth(String amount, String name, String app);

  /// Settle up: the line under Mark as paid when the person gave only one of Venmo and Cash App; MvpSettle words it for both. {app} is the app's name, from the app config. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{payApp} opens with {amount} filled in. Come back and mark it paid so {name} knows. {app} never touches the money.'**
  String settleCaptionOne(
    String payApp,
    String amount,
    String name,
    String app,
  );

  /// Settle up: the line under Mark as paid when the person gave only Zelle, which has Copy rather than Open (MvpSettleZelle's "Send Jordan $18 from your bank app"). {app} is the app's name, from the app config. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Copy {name}’s Zelle and send {amount} from your bank app. Come back and mark it paid so {name} knows. {app} never touches the money.'**
  String settleCaptionZelle(String amount, String name, String app);

  /// Settle up: the line under Mark as paid when the person gave no pay links at all; MvpSettle words it for both. {app} is the app's name, from the app config. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Pay {name} your own way, then mark it paid so they know. {app} never touches the money.'**
  String settleCaptionNone(String name, String app);

  /// The Paid state's heading once nothing is owed either way (MvpSettlePaid), from Settle up or Owed to you. Also when nothing was left to mark. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'You and {name} are all square'**
  String settlePaidTitle(String name);

  /// The Paid state's heading from Settle up when they still owe you on another cost, so the two aren't all square. No board words it. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'You don’t owe {name} anything now'**
  String settlePaidStillOwedTitle(String name);

  /// Settle up's Paid state, under the heading (MvpSettlePaid: “$18 for Cabin weekend, marked paid just now. Jordan has been told.”). {events} is one event, two (settlePaidEventsTwo) or a count (settlePaidEventsMore). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{amount} for {events}, marked paid just now. {name} has been told.'**
  String settlePaidLine(String amount, String events, String name);

  /// Two events in the Paid line: “Cabin weekend and Pizza night”. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}'**
  String settlePaidEventsTwo(String first, String second);

  /// Three events or more in the Paid line: “$40 for 3 events”. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{count} events'**
  String settlePaidEventsMore(int count);

  /// The Paid state's mint tick, as a screen reader hears it (Motion 6 · Settle up, the tick's aria-label). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get settlePaidTickLabel;

  /// The Paid state's main button: back to where Settle up was opened from (MvpSettlePaid). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get settleDone;

  /// The Paid state's second button: puts the shares back as they were (MvpSettlePaid). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get settleUndo;

  /// Undo while it works, once it is slow, with the loader. No board words it. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Undoing'**
  String get settleUndoing;

  /// Settle up when nothing is owed any more, paid on another phone or marked by the other side: the line under the heading. No board words it. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Nothing left to pay {name}. It was marked paid already.'**
  String settleNothingLine(String name);

  /// The problem toast when Mark as paid didn't get through; Retry marks it again. No board words it. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t mark it paid. Check your connection and try again.'**
  String get settleMarkFailed;

  /// The problem toast when Undo didn't get through; Retry undoes it again. No board words it. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t undo. Check your connection and try again.'**
  String get settleUndoFailed;

  /// Settle up's one-line offline banner, at its end: Open, Copy and Mark as paid are off (Caleb, Dec 1). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Pay when you’re back'**
  String get settleOfflineDetail;

  /// Settle up's error state heading when its first load failed. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load what you owe'**
  String get settleLoadFailedTitle;

  /// Settle up's and Owed to you's error state line. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get settleLoadFailedMessage;

  /// The note sent with a Venmo link when it pays several costs at once: each cost's note, in turn (“Cabin + groceries, Pizza”). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{first}, {rest}'**
  String settlePayNoteJoin(String first, String rest);

  /// Owed to you: the line under the person's circle, over the amount (MvpOwed: “Sam owes you”). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{name} owes you'**
  String owedOwesYou(String name);

  /// Owed to you's wide Nudge (MvpOwed: “Nudge Sam”). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Nudge {name}'**
  String owedNudge(String name);

  /// The wide Nudge while it sends, with the loader. No board words it. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Nudging {name}'**
  String owedNudging(String name);

  /// The wide Nudge once sent, quiet and disabled for a day (MvpOwedNudged). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Nudged today'**
  String get owedNudgedToday;

  /// The toast once a nudge landed (MvpOwedNudged: “Nudge sent to Sam”). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Nudge sent to {name}'**
  String owedNudgeSent(String name);

  /// Owed to you: the line under its buttons (MvpOwed, MvpOwedNudged). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'A nudge sends {name} one reminder. You can nudge again tomorrow. Mark it paid if {name} already paid you.'**
  String owedCaption(String name);

  /// The Paid state's heading from Owed to you when you still owe them on another cost, so the two aren't all square. No board words it. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{name} doesn’t owe you anything now'**
  String owedPaidTitleStillOwed(String name);

  /// Owed to you's Paid state, under the heading: MvpSettlePaid's line, worded for what they owed you. {events} is one event, two (settlePaidEventsTwo) or a count (settlePaidEventsMore). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{amount} from {name} for {events}, marked paid just now. {name} has been told.'**
  String owedPaidLine(String amount, String name, String events);

  /// Owed to you when nothing is owed any more, paid on another phone or marked by the other side: the line under the heading. No board words it. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Nothing left for {name} to pay you. It was marked paid already.'**
  String owedNothingLine(String name);

  /// A member's profile: its one-line offline banner, at its end, while Open, Copy, Pay and Nudge are off, as Settle up's says. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Pay when you’re back'**
  String get memberMoneyOfflineDetail;

  /// Owed to you's one-line offline banner, at its end: Nudge and Mark as paid are off (Caleb, Dec 1). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Nudge when you’re back'**
  String get owedOfflineDetail;

  /// Owed to you's error state heading when its first load failed. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load what you’re owed'**
  String get owedLoadFailedTitle;

  /// The event page's Costs card: its heading (MvpEvent, MvpEventCancelled). The card shows only while the event has a cost. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Costs'**
  String get costsCardTitle;

  /// The event page's Costs card: one cost you're in, on one line ending in "…" (MvpEvent: "Groceries $96 · your share $16"). {amount} and {share} are written through MoneyWords.amount. With several costs, one line each, newest first. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{note} {amount} · your share {share}'**
  String costsCardLine(String note, String amount, String share);

  /// The event page's Costs card: one cost you aren't in, so it has no share of yours: what it was for and the whole cost. No board draws it. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{note} {amount}'**
  String costsCardLineNotIn(String note, String amount);

  /// The event's More menu, the host's and a member's: the tile that opens Add expense with the event filled in (build notes, set 7: "Opened from an event, the event is already filled in"). No board draws it there; never on a cancelled event or an open poll. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get costsMenuAddExpense;

  /// A past event's second stat, under the sum of its costs (MvpEventPast: "$64" over "spent"). Shows only when it has a cost. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'spent'**
  String get costsPastSpent;

  /// A past event once every share of its costs is paid: the third stat's figure, and the chip on each settled cost (MvpEventPast). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get costsSettled;

  /// A past event's third stat, under "Settled" (MvpEventPast). Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'all paid back'**
  String get costsPastAllPaidBack;

  /// A past event's third stat while a share is unpaid, under what is still owed on its costs ("$16"). MvpEventPast draws only the settled stat. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'still owed'**
  String get costsPastStillOwed;

  /// A past event's cost, under what it was for (MvpEventPast: "Sam paid $64 · $8 each"). {amount} and {each} are written through MoneyWords.amount; {each} is everyone's share but the payer's. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{name} paid {amount} · {each} each'**
  String costsPastPaidBy(String name, String amount, String each);

  /// A past event's cost while the signed-in person still owes their share, in place of costsPastPaidBy (money-1; Caleb, Dec 14, 2026: "Sam paid $48 · you owe $12"). Tapping the card opens the pay sheet. {amount} and {owe} are written through MoneyWords.amount; {owe} is what they still owe on it.
  ///
  /// In en, this message translates to:
  /// **'{name} paid {amount} · you owe {owe}'**
  String costsPastYouOwe(String name, String amount, String owe);

  /// A past event's cost you paid, under what it was for: as "Sam paid $64 · $8 each" (MvpEventPast), said to you. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'You paid {amount} · {each} each'**
  String costsPastYouPaid(String amount, String each);

  /// A past event's cost whose payer has left the group, so their name can't be read: "Someone paid $64 · $8 each". Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Someone'**
  String get costsSomeone;

  /// Create and Edit event: the optional Cost per person row's label, under Repeats in the same group (V2CostCreate). It opens the Cost per person sheet. money-1.
  ///
  /// In en, this message translates to:
  /// **'Cost per person'**
  String get eventFormCostLabel;

  /// Create and Edit event: the Cost per person row's value once the host set one (V2CostCreate: "About $15"). {amount} is written through MoneyWords.amount. money-1.
  ///
  /// In en, this message translates to:
  /// **'About {amount}'**
  String eventFormCostValue(String amount);

  /// Create and Edit event: the Cost per person row's value while there is none, as Repeats reads "Never". No board draws it. money-1.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get eventFormCostNone;

  /// Cost per person sheet: the line under its title ("Cost per person", eventFormCostLabel). No board draws the sheet: it holds the amount field Add expense uses. money-1.
  ///
  /// In en, this message translates to:
  /// **'About what each person will pay. Everyone sees it before they answer.'**
  String get eventCostSheetNote;

  /// Cost per person sheet: the small heading over the amount, in place of Add expense's "You paid". money-1.
  ///
  /// In en, this message translates to:
  /// **'Each person'**
  String get eventCostSheetAmountLabel;

  /// Cost per person sheet: its main button. It sets the amount typed, or takes the cost away when the amount is $0.00. money-1.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get eventCostSheetDone;

  /// Cost per person sheet: the quiet button under Done once there is a cost per person. It takes it away. money-1.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get eventCostSheetRemove;

  /// Event page: the host line once the host set a cost per person (V2CostEvent: "Hosted by Jordan · about $15 each"). {amount} is written through MoneyWords.amount. money-1.
  ///
  /// In en, this message translates to:
  /// **'{hosting} · about {amount} each'**
  String eventHostLineWithCost(String hosting, String amount);

  /// The event page's Costs card while the event has no cost yet but the host set a cost per person (V2CostEvent). money-1.
  ///
  /// In en, this message translates to:
  /// **'About {amount} each · {name}’s estimate'**
  String costsEstimateLine(String amount, String name);

  /// The event page's Costs card, as the host sees it, while the event has no cost yet but they set a cost per person. No board draws it. money-1.
  ///
  /// In en, this message translates to:
  /// **'About {amount} each · your estimate'**
  String costsEstimateYours(String amount);

  /// The event page's Costs card while the event has no cost but an estimate, and its host has left so their name can't be read. No board draws it. money-1.
  ///
  /// In en, this message translates to:
  /// **'About {amount} each · the host’s estimate'**
  String costsEstimateNoHost(String amount);

  /// The event page's Costs card: a cost you still owe a share of (V2CostPay: "Turkey and groceries $120 · you owe Jordan $15"). Tapping it opens the pay sheet. money-1.
  ///
  /// In en, this message translates to:
  /// **'{note} {amount} · you owe {name} {share}'**
  String costsYouOweLine(String note, String amount, String name, String share);

  /// The event page's Costs card: a cost whose share of yours is marked paid. money-1.
  ///
  /// In en, this message translates to:
  /// **'{note} {amount} · Paid'**
  String costsPaidRow(String note, String amount);

  /// The event page's Costs card as the person who paid the cost sees it: how many shares other than their own are still owed (V2NudgeEvent: "Groceries $96 · 2 haven’t paid"). money-1.
  ///
  /// In en, this message translates to:
  /// **'{note} {amount} · {count, plural, =1{1 hasn’t paid} other{{count} haven’t paid}}'**
  String costsUnpaidLine(String note, String amount, int count);

  /// The event page's Costs card as the person who paid the cost sees it, once every other share is paid. No board draws it. money-1.
  ///
  /// In en, this message translates to:
  /// **'{note} {amount} · everyone’s paid'**
  String costsEveryonePaid(String note, String amount);

  /// The event page's Costs card with several costs you owe shares of: the line over them, the total still owed on the event. Tapping it opens the pay sheet, which lists each. money-1.
  ///
  /// In en, this message translates to:
  /// **'You owe {amount} in all'**
  String costsYouOweTotal(String amount);

  /// Pay sheet: its title when you owe one person on the event (V2CostPay: "You owe Jordan $15.00"). {amount} has its cents. money-1.
  ///
  /// In en, this message translates to:
  /// **'You owe {name} {amount}'**
  String eventPayTitle(String name, String amount);

  /// Pay sheet: its title when you owe more than one person on the event; each has their own part under it. money-1.
  ///
  /// In en, this message translates to:
  /// **'You owe {amount}'**
  String eventPayTitleTotal(String amount);

  /// Pay sheet: the line under its title, the event and what the cost was for (V2CostPay: "Friendsgiving · turkey and groceries"). money-1.
  ///
  /// In en, this message translates to:
  /// **'{event} · {note}'**
  String eventPaySubtitle(String event, String note);

  /// Pay sheet with more than one person to pay: the heading of each one's part. money-1.
  ///
  /// In en, this message translates to:
  /// **'{name} · {amount}'**
  String eventPayPersonHeading(String name, String amount);

  /// Pay sheet: one cost in a part with more than one, what it was for and your share of it. money-1.
  ///
  /// In en, this message translates to:
  /// **'{note} · {share}'**
  String eventPayCostLine(String note, String share);

  /// Pay sheet: what a screen reader calls the pay rows together. money-1.
  ///
  /// In en, this message translates to:
  /// **'Ways to pay'**
  String get eventPayWays;

  /// Pay sheet: the Venmo row (V2CostPay). It opens Venmo with the amount filled in. money-1.
  ///
  /// In en, this message translates to:
  /// **'Pay with Venmo'**
  String get eventPayVenmo;

  /// Pay sheet: the Cash App row (V2CostPay). It opens Cash App with the amount filled in. money-1.
  ///
  /// In en, this message translates to:
  /// **'Pay with Cash App'**
  String get eventPayCashApp;

  /// Pay sheet: the Zelle row (V2CostPay). It copies the handle. money-1.
  ///
  /// In en, this message translates to:
  /// **'Copy {name}’s Zelle'**
  String eventPayZelle(String name);

  /// Pay sheet: the line under Pay with Venmo and Pay with Cash App (V2CostPay). money-1.
  ///
  /// In en, this message translates to:
  /// **'Opens {payApp} with {amount} filled in'**
  String eventPayOpensWith(String payApp, String amount);

  /// Pay sheet: the line under the Zelle row (V2CostPay). money-1.
  ///
  /// In en, this message translates to:
  /// **'Zelle has no pay link, so the handle is copied'**
  String get eventPayZelleNote;

  /// Pay sheet: Venmo's letter on its row's tile (V2CostPay). money-1.
  ///
  /// In en, this message translates to:
  /// **'V'**
  String get eventPayVenmoMark;

  /// Pay sheet: Cash App's letter on its row's tile (V2CostPay). money-1.
  ///
  /// In en, this message translates to:
  /// **'C'**
  String get eventPayCashAppMark;

  /// Pay sheet: Zelle's letter on its row's tile (V2CostPay). money-1.
  ///
  /// In en, this message translates to:
  /// **'Z'**
  String get eventPayZelleMark;

  /// Notifications: the button on a balance nudge's row (MvpInbox: "Jordan nudged you about $18 for Cabin weekend." with Pay), and on a new cost's, while you still owe its payer. It opens Settle up with them, and is off while offline. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get inboxPay;

  /// Add expense: the title in the form top bar (MvpExpenseNew), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get expenseFormNewTitle;

  /// Change an expense, from its payer's Expense screen: the title in the form top bar, Sprint 10. No board draws this mode; it is Add expense's form filled in.
  ///
  /// In en, this message translates to:
  /// **'Change expense'**
  String get expenseFormChangeTitle;

  /// Add expense: the overline over the amount (MvpExpenseNew: YOU PAID). Shown in upper case, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'You paid'**
  String get expenseFormYouPaid;

  /// Add expense: what a screen reader calls the amount, which opens the phone's own number keyboard (Motion 16's aria-label), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Amount you paid'**
  String get expenseFormAmountLabel;

  /// Add expense: the amount while it is typed, as typed, with the dollar sign (Motion 16: $96, $12.5). Once the keyboard goes it reads as an amount with its cents, through MoneyWords, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'\${amount}'**
  String expenseFormAmountTyping(String amount);

  /// Add expense: the label inside the note field (MvpExpenseNew), capped by expense_note_max_length, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'What was it for?'**
  String get expenseFormNoteLabel;

  /// Add expense: the event row's title (MvpExpenseNew). It opens the Which event? sheet, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get expenseFormEventLabel;

  /// Add expense: the event row's value until one is picked (MvpExpenseNewEmpty), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Pick an event'**
  String get expenseFormPickAnEvent;

  /// Add expense: the overline over the people tiles (MvpExpenseNew: SPLIT EVENLY BETWEEN). Shown in upper case, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Split evenly between'**
  String get expenseFormSplitHeading;

  /// Add expense: what a screen reader calls the people tiles together (MvpExpenseNew's aria-label), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Who is in on this cost'**
  String get expenseFormSplitGroupLabel;

  /// Add expense: the line in place of the people tiles until an event is picked (MvpExpenseNewEmpty), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Pick the event first. The cost is split between the members who are going, and you can leave anyone out.'**
  String get expenseFormPickEventFirst;

  /// Add expense: the signed-in person's own tile among the people (MvpExpenseNew: You), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get expenseFormYou;

  /// Add expense: the share each person in owes, in callout-strong (MvpExpenseNew: $16.00 each). The amount comes through MoneyWords, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{amount} each'**
  String expenseFormEach(String amount);

  /// Add expense: after the share, how many it is split between, in text-muted (MvpExpenseNew: · 6 people), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{· 1 person} other{· {count} people}}'**
  String expenseFormPeopleCount(int count);

  /// Add expense: the share line with nobody picked (Motion 16), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one person'**
  String get expenseFormPickSomeone;

  /// Add expense: the share line with people picked and no amount yet (Motion 16), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Add an amount'**
  String get expenseFormAddAnAmount;

  /// Add expense: the main button (MvpExpenseNew), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get expenseFormAdd;

  /// Add expense: the main button while the cost is added, beside the loader (Motion 16), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Adding expense'**
  String get expenseFormAdding;

  /// Add expense: the line under the button while it can't be pressed (MvpExpenseNewEmpty), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Add an amount, what it was for and the event.'**
  String get expenseFormAddHint;

  /// Add expense: the line under the button once it can be pressed (MvpExpenseNew), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Everyone else owes you their share. They’re told right away.'**
  String get expenseFormAddNote;

  /// Add expense: the line under the button when only the payer is in, which the server refuses, Sprint 10. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one friend to split it with.'**
  String get expenseFormSomeoneElseHint;

  /// Change an expense: the main button, Sprint 10. No board draws this mode.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get expenseFormSave;

  /// Change an expense: the main button while it saves, beside the loader, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get expenseFormSaving;

  /// Change an expense: the line under the button once it can be pressed, Sprint 10. No board draws this mode.
  ///
  /// In en, this message translates to:
  /// **'Everyone’s share is worked out again. Nobody is told.'**
  String get expenseFormSaveNote;

  /// Add expense: the problem toast when the cost didn't get through, with Retry, above the button. Everything typed stays, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t add the expense.'**
  String get expenseFormAddFailed;

  /// Change an expense: the problem toast when the change didn't get through, with Retry, above the button, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your changes.'**
  String get expenseFormSaveFailed;

  /// Add expense: the problem toast when the server says the event was cancelled, or is an open poll, since it was picked, Sprint 10. Its Retry sends again.
  ///
  /// In en, this message translates to:
  /// **'This event can’t take costs now. Pick another.'**
  String get expenseFormEventClosed;

  /// Add expense and Change an expense: what a screen reader hears once while the form's skeleton shows, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Loading the form'**
  String get expenseFormLoadingLabel;

  /// Add expense and Change an expense: the error state's title when the group, the event or the cost couldn't be read, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the form'**
  String get expenseFormLoadFailedTitle;

  /// Add expense and Change an expense: the error state's line, above Try again, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get expenseFormLoadFailedMessage;

  /// Change an expense: the problem toast on the screen under the form once it closes because someone paid meanwhile (RD034), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Someone paid their share, so this expense can’t be changed.'**
  String get expenseFormAlreadyPaid;

  /// Change an expense: the problem toast on the screen under the form once it closes because the cost is gone, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'This expense was deleted.'**
  String get expenseFormGone;

  /// Change an expense: the problem toast on the screen under the form once it closes because it isn't the signed-in person's cost, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Only the person who paid can change this expense.'**
  String get expenseFormNotYours;

  /// Change an expense: the danger row at the bottom of the form, as Edit event ends in Cancel event, Sprint 10. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'Delete expense'**
  String get expenseFormDelete;

  /// Change an expense: the title of the sheet Delete expense opens, Sprint 10. No board draws it; it is the house's ask-first sheet.
  ///
  /// In en, this message translates to:
  /// **'Delete this expense?'**
  String get expenseFormDeleteTitle;

  /// Change an expense: the delete sheet's line, above its buttons, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Everyone’s share goes with it. This can’t be undone.'**
  String get expenseFormDeleteNote;

  /// Change an expense: the delete sheet's danger button, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get expenseFormDeleteConfirm;

  /// Change an expense: the delete sheet's ghost button, which leaves the cost as it is, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get expenseFormDeleteKeep;

  /// Change an expense: the main button's place while the cost is deleted, beside the loader, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Deleting'**
  String get expenseFormDeleting;

  /// Change an expense: the problem toast when the delete didn't get through, with Retry, above the button, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t delete the expense.'**
  String get expenseFormDeleteFailed;

  /// Change an expense: the confirm toast on the screen the form goes back to after a delete, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Expense deleted'**
  String get expenseFormDeleted;

  /// Add expense: the event sheet's title (MvpExpenseEvent), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Which event?'**
  String get expenseFormEventSheetTitle;

  /// Add expense: the event sheet's line under its title (MvpExpenseEvent), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'The cost is split between the members who are going.'**
  String get expenseFormEventSheetNote;

  /// Add expense: the event sheet when the group has no event a cost can go on, Sprint 10. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'No events with a day yet. A cost goes on an event.'**
  String get expenseFormEventSheetEmpty;

  /// Add expense: the event sheet when the events couldn't be read, above Try again, Sprint 10. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your events.'**
  String get expenseFormEventSheetFailed;

  /// Add expense: the event sheet's button that reads the events again, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get expenseFormEventSheetRetry;

  /// Add expense: what a screen reader calls the tick on the picked event (MvpExpenseEvent's aria-label), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Picked'**
  String get expenseFormEventPicked;

  /// Add expense: an event's line in the event sheet (MvpExpenseEvent: This Saturday · 6 going, 2 weeks ago · 4 went), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{when} · {people}'**
  String expenseFormEventLine(String when, String people);

  /// Add expense: how many members are going, for an event still to come (MvpExpenseEvent: 6 going), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{count} going'**
  String expenseFormGoing(int count);

  /// Add expense: how many members went, for a past event (MvpExpenseEvent: 4 went), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{count} went'**
  String expenseFormWent(int count);

  /// Add expense: an event in the sheet on today's date, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get expenseFormWhenToday;

  /// Add expense: an event in the sheet on tomorrow's date, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get expenseFormWhenTomorrow;

  /// Add expense: a past event in the sheet from yesterday, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get expenseFormWhenYesterday;

  /// Add expense: an event later this week on the phone's calendar, by its weekday (MvpExpenseEvent: This Saturday), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'This {day}'**
  String expenseFormWhenThis(DateTime day);

  /// Add expense: an event next week on the phone's calendar, by its weekday (MvpExpenseEvent: Next Thursday), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Next {day}'**
  String expenseFormWhenNext(DateTime day);

  /// Add expense: an event further off or longer ago this year: the month and day, in the order of the phone's region, Sprint 10. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String expenseFormWhenDate(DateTime day);

  /// Add expense: an event in another year: the month, day and year, in the order of the phone's region, Sprint 10. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String expenseFormWhenDateYear(DateTime day);

  /// Add expense: a past event 2 to 6 days ago, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{days} days ago'**
  String expenseFormWhenDaysAgo(int days);

  /// Add expense: a past event 7 to 13 days ago, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Last week'**
  String get expenseFormWhenLastWeek;

  /// Add expense: a past event 2 to 4 weeks ago (MvpExpenseEvent: 2 weeks ago), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{weeks} weeks ago'**
  String expenseFormWhenWeeksAgo(int weeks);

  /// Add expense: a past event in last month on the phone's calendar, over 4 weeks ago (MvpExpenseEvent: Last month), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get expenseFormWhenLastMonth;

  /// Pay links' name, for the back button on Join or start a group: "Back to Pay links" (MvpPay), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Pay links'**
  String get payLinksName;

  /// Pay links: the title-1 heading (MvpPay), and the pay links sheet's title (MvpExpensePayLinks), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'How do friends pay you back?'**
  String get payLinksTitle;

  /// Pay links: the line under the heading (MvpPay). {appName} is the app config's name, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Add any you use. When you cover the pizza, paying you back is one tap. {appName} never touches the money.'**
  String payLinksNote(String appName);

  /// Pay links: the footnote under the three fields (MvpPay), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Only people in your group can see these. You can change them any time in your profile.'**
  String get payLinksWhoSees;

  /// Pay links: the Venmo field's label (MvpPay, MvpExpensePayLinks). Letters, digits, - and _, with or without a leading @, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Venmo'**
  String get payLinksVenmo;

  /// Pay links: the Cash App field's label (MvpPay, MvpExpensePayLinks). Letters, digits, - and _, with or without a leading $, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Cash App'**
  String get payLinksCashApp;

  /// Pay links: the letter in the Venmo field's tile (MvpPay: V), Sprint 10. Screen readers skip it.
  ///
  /// In en, this message translates to:
  /// **'V'**
  String get payLinksVenmoMark;

  /// Pay links: the sign in the Cash App field's tile (MvpPay: $), Sprint 10. Screen readers skip it.
  ///
  /// In en, this message translates to:
  /// **'\$'**
  String get payLinksCashAppMark;

  /// Pay links: the letter in the Zelle field's tile (MvpPay: Z), Sprint 10. Screen readers skip it.
  ///
  /// In en, this message translates to:
  /// **'Z'**
  String get payLinksZelleMark;

  /// Pay links: the Zelle field's label (MvpPay, MvpExpensePayLinks), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Zelle phone or email'**
  String get payLinksZelle;

  /// Pay links: the top bar's Skip (MvpPay). Goes on to Join or start a group without saving, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get payLinksSkip;

  /// Pay links: the main button (MvpPay). Saves what is filled in and opens Join or start a group, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get payLinksContinue;

  /// Pay links: the main button while the links save, beside the loader, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get payLinksSaving;

  /// Pay links, and Add expense after the pay links sheet: the problem toast when the links didn't save, with Retry. Everything typed stays, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your pay links.'**
  String get payLinksSaveFailed;

  /// Add expense's pay links sheet: the line under its title (MvpExpensePayLinks), Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Add at least one so paying you is one tap. You can skip this.'**
  String get payLinksSheetNote;

  /// Add expense's pay links sheet: the main button (MvpExpensePayLinks). Saves the links, then adds the cost, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Save and add expense'**
  String get payLinksSheetSave;

  /// Add expense's pay links sheet: the ghost button (MvpExpensePayLinks). Adds the cost without saving links; the sheet isn't shown again on this phone, Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get payLinksSheetNotNow;

  /// The Events tab with no upcoming event: the empty state's heading (MvpEventsEmpty). Home shows the same once every event is over (Sprint 2, decision 9).
  ///
  /// In en, this message translates to:
  /// **'No plans yet'**
  String get eventsEmptyTitle;

  /// The Events tab with no upcoming event: the empty state's line, with the group's name (MvpEventsEmpty). Also on Home once every event is over.
  ///
  /// In en, this message translates to:
  /// **'Start something and everyone in {groupName} gets the invite.'**
  String eventsEmptyMessage(String groupName);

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

  /// What tapping your avatar in a tab's top bar does, for screen readers (Sprint 11: opens Your profile).
  ///
  /// In en, this message translates to:
  /// **'Opens your profile'**
  String get accountButtonHint;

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

  /// iPhone only: the button that closes a wheel, the month wheel and, from Sprint 2, the date and time wheels (Sprint 1, decision 31). It keeps what the wheel shows.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get monthPickerDone;

  /// iPhone only: what a screen reader says for the ‹ in the bar above the date and time wheels. It closes the wheel and goes to the form's field before this one (Sprint 1, decision 31).
  ///
  /// In en, this message translates to:
  /// **'Previous field'**
  String get wheelPreviousField;

  /// iPhone only: what a screen reader says for the › in the bar above the date and time wheels. It closes the wheel and goes to the form's next field (Sprint 1, decision 31).
  ///
  /// In en, this message translates to:
  /// **'Next field'**
  String get wheelNextField;

  /// iPhone only: what a screen reader calls the date wheel's month column, before the month it shows.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get wheelMonthLabel;

  /// iPhone only: what a screen reader calls the date wheel's day column, before the day it shows.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get wheelDayLabel;

  /// iPhone only: what a screen reader calls the date wheel's year column, before the year it shows.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get wheelYearLabel;

  /// iPhone only: what a screen reader says for the blank first row of a birthday's year column, which leaves the year off, as iPhone's Contacts does (Sprint 1, decision 31). The row itself shows nothing.
  ///
  /// In en, this message translates to:
  /// **'No year'**
  String get wheelNoYear;

  /// iPhone only: what a screen reader calls the time wheel's hour column, before the hour it shows.
  ///
  /// In en, this message translates to:
  /// **'Hour'**
  String get wheelHourLabel;

  /// iPhone only: what a screen reader calls the time wheel's minute column, before the minute it shows.
  ///
  /// In en, this message translates to:
  /// **'Minute'**
  String get wheelMinuteLabel;

  /// iPhone only: what a screen reader calls the time wheel's AM and PM column, on a phone set to 12-hour time.
  ///
  /// In en, this message translates to:
  /// **'AM or PM'**
  String get wheelPeriodLabel;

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

  /// Your profile: the month field's label. On Android it opens a list of the twelve months; on iPhone, the date wheel at its month column (Sprint 1, decision 31).
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get profileMonthLabel;

  /// Your profile: the day field's label. Typed on the number pad on Android; on iPhone it opens the date wheel at its day column (Sprint 1, decision 31).
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get profileDayLabel;

  /// Your profile: the optional year field's label. Typed on the number pad on Android; on iPhone it opens the date wheel at its year column (Sprint 1, decision 31).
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

  /// Your profile: the error under a day that can never be right: 0 or 00, or more than 31. days is the picked month's last day (29 for February), or 31 before a month is picked. A day past a picked month's end uses profileDayNotInMonth. Approved wording (Sprint 1, decision 15).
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

  /// Join or start a group: the error under the code after 10 wrong codes in an hour (RD014, Sprint 4 decision 5). No board draws it; said as the other code errors are. Wording not yet approved.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong codes. Try again in an hour.'**
  String get joinCodeTooManyTries;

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

  /// Join or start a group: the problem toast when joining fails for any reason the screen can't name (CrewProblem.unreachable), no connection included. The person is not in the group. Approved wording (Sprint 1, decision 15).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t join the group. Check your connection and try again.'**
  String get joinJoinFailed;

  /// Join or start a group: the problem toast when starting a group fails for any reason the screen can't name (CrewProblem.unreachable), no connection included. No group was made. Approved wording (Sprint 1, decision 15).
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
  /// **'Anyone with the QR, the code or the link joins {groupName}.'**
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

  /// Invite to group: the message the share sheet opens with, the link and the code (Sprint 13, decision 12). The app name comes from the app config.
  ///
  /// In en, this message translates to:
  /// **'Join {groupName} on {appName}: {link} or type the code {code}.'**
  String inviteShareMessage(
    String groupName,
    String appName,
    String link,
    String code,
  );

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

  /// Invite to group: what a screen reader hears for the QR (MvpCrewInvite's aria-label).
  ///
  /// In en, this message translates to:
  /// **'QR code to join {groupName}'**
  String crewInviteLinkQrLabel(String groupName);

  /// Invite to group: the line under the QR (MvpCrewInvite).
  ///
  /// In en, this message translates to:
  /// **'Scan with a phone camera'**
  String get crewInviteLinkQrHint;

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

  /// Home, new group: step 2's button. Opens Create event (Sprint 2; until then it was disabled, Sprint 1 decision 8).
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

  /// Home: the error state when the first load of the group or its events fails (MvpHomeError's heading).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your plans'**
  String get homeLoadFailedTitle;

  /// Home: the error state's line (MvpHomeError's line).
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again. Nothing has been lost.'**
  String get homeLoadFailedMessage;

  /// Notifications: the title under the top bar (MvpInbox, MvpInboxEmpty), Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get inboxTitle;

  /// Home: what a screen reader says for the bell in the top bar while nothing is new (Motion 9's aria-label "Notifications"), Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get inboxBell;

  /// Home: what a screen reader says for the bell while it carries the coral dot, with how many rows are new (MvpHome's aria-label "Notifications, 3 new"; TopBar README), Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Notifications, 1 new} other{Notifications, {count} new}}'**
  String inboxBellNew(int count);

  /// Notifications: the heading over the rows that came since the list was last opened, shown in capitals (MvpInbox: New), Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get inboxSectionNew;

  /// Notifications: the heading over the rows seen before (MvpInbox: Earlier), Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get inboxSectionEarlier;

  /// Notifications: what a screen reader says for the coral dot on a new row's picture (MvpInbox's aria-label "New"), Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get inboxNewDot;

  /// Notifications: the button on a row that still waits on your RSVP or Secret Santa answer; it opens the event or its Secret Santa (MvpInbox: Reply; build notes, set 8), Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get inboxReply;

  /// Notifications: what a screen reader says once while the skeleton shows, Sprint 6. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'Loading notifications'**
  String get inboxLoadingLabel;

  /// Notifications: the error state when the first load fails, as Home's and the Events tab's, Sprint 6. No board draws it. Not "notifications", a word too wide for the error state's heading at the largest text.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load what’s new'**
  String get inboxLoadFailedTitle;

  /// Notifications: the error state's line, as Home's and the Events tab's, Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again. Nothing has been lost.'**
  String get inboxLoadFailedMessage;

  /// Notifications with nothing in it: the heading (MvpInboxEmpty), Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'Nothing new'**
  String get inboxEmptyTitle;

  /// Notifications with nothing in it: the line under the heading (MvpInboxEmpty). Sprint 6 said "reminders" until Money's pushes came; the board's "paybacks" since Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Invites, plan changes and paybacks show up here, even if you turn pushes off.'**
  String get inboxEmptyMessage;

  /// Notifications: the name in a row whose person's name wasn't kept, Sprint 6. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'Someone'**
  String get inboxSomeone;

  /// Notifications: a new event in your group (event_new): the host's first name, in bold, the event's title and its day on this phone (MvpInbox: Marcus invited you to Holiday party, Sat, Dec 12.), Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'{name} invited you to {title}, {when}.'**
  String inboxEventNew(String name, String title, String when);

  /// Notifications: an event you replied to moved (event_changed, time): its new day and time on this phone, or its day alone for a day with no time (MvpInbox: Jordan moved Friendsgiving to 5 PM.). The day is written too, since the row can't tell whether it changed, Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'{name} moved {title} to {when}.'**
  String inboxEventMoved(String name, String title, String when);

  /// Notifications: an event you replied to changed its place (event_changed, place), Sprint 6. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'{name} changed the place for {title}.'**
  String inboxEventNewPlace(String name, String title);

  /// Notifications: an event you replied to moved and changed its place (event_changed, time and place), Sprint 6. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'{name} moved {title} to {when}, at a new place.'**
  String inboxEventMovedAndNewPlace(String name, String title, String when);

  /// Notifications: an event you replied to changed, for a row that doesn't say what (event_changed with no parts), Sprint 6. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'{name} changed {title}.'**
  String inboxEventChanged(String name, String title);

  /// Notifications: an event you replied to was cancelled (event_cancelled), with its day on this phone, Sprint 6. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'{name} cancelled {title}, {when}.'**
  String inboxEventCancelled(String name, String title, String when);

  /// Notifications: the host nudged you to RSVP (rsvp_nudge), with the event's day on this phone, worded as MvpInbox's nudge row ("Jordan nudged you about…"), Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'{name} nudged you to reply to {title}, {when}.'**
  String inboxRsvpNudge(String name, String title, String when);

  /// Notifications: the host nudged you to say whether you're in their Secret Santa (santa_nudge), Sprint 6. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'{name} nudged you to answer the Secret Santa for {title}.'**
  String inboxSantaNudge(String name, String title);

  /// Notifications: names are drawn for a Secret Santa you're in (santa_drawn), never who drew whom, Sprint 6. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'{name} drew names for the Secret Santa at {title}.'**
  String inboxSantaDrawn(String name, String title);

  /// Notifications: the host took the thing you'd claimed off an event's bring list (slot_removed), with the thing as it was written and the event's title, Sprint 12. It only tells. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'{name} took {label} off the bring list for {title}.'**
  String inboxSlotRemoved(String name, String label, String title);

  /// Notifications: the reminder a week ahead (reminder, week), with the event's day and time on this phone, or its day alone, Sprint 6. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'{title} is a week away, {when}.'**
  String inboxReminderWeek(String title, String when);

  /// Notifications: the reminder a day ahead (reminder, day), with the event's day and time on this phone, or its day alone, Sprint 6. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'{title} is a day away, {when}.'**
  String inboxReminderDay(String title, String when);

  /// Notifications: the reminder 2 hours ahead (reminder, hours), with the event's time on this phone, so an 8 PM Central event reads 9 PM in Eastern, Sprint 6. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'{title} starts in 2 hours, at {when}.'**
  String inboxReminderHours(String title, String when);

  /// Notifications: an event's day and time inside a row's sentence, both on this phone's clock. The time is eventTimeOnTheHour, eventTimeWithMinutes or eventTime24Hour, Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'{day} at {time}'**
  String inboxDayAt(DateTime day, String time);

  /// Notifications: when a row came, under a minute ago, Sprint 6. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get inboxJustNow;

  /// Notifications: when a row came, under an hour ago, Sprint 6. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{1 minute ago} other{{minutes} minutes ago}}'**
  String inboxMinutesAgo(int minutes);

  /// Notifications: when a row came, under 4 hours ago (MvpInbox: 2 hours ago), Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{1 hour ago} other{{hours} hours ago}}'**
  String inboxHoursAgo(int hours);

  /// Notifications: when a row came, yesterday on this phone's calendar (MvpInbox), Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get inboxYesterday;

  /// Notifications: when a row came, 2 to 6 days ago on this phone's calendar: the weekday (MvpInbox: Monday), Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String inboxWeekday(DateTime day);

  /// Notifications: when a row came, 7 to 13 days ago on this phone's calendar (MvpInbox), Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'Last week'**
  String get inboxLastWeek;

  /// Notifications: when a row came, 2 weeks ago or more, this year: the month and day, in the order of the phone's region, Sprint 6. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String inboxDate(DateTime day);

  /// Notifications: when a row came, in an earlier year: the month, day and year, in the order of the phone's region, Sprint 6. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String inboxDateWithYear(DateTime day);

  /// Home: what a screen reader says once while the skeleton shows (MvpHomeLoading's aria-label).
  ///
  /// In en, this message translates to:
  /// **'Loading your plans'**
  String get homeLoadingLabel;

  /// Home: the overline on the soonest event's card (MvpHome). Shown in upper case.
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get homeUpNext;

  /// What a screen reader says for the + in the top bar of Home and the Events tab, which opens Create event (MvpEvents' and MvpHome's aria-label).
  ///
  /// In en, this message translates to:
  /// **'New event'**
  String get eventsNewEvent;

  /// The button of the No plans yet empty state, on the Events tab and on Home. Opens Create event (MvpEventsEmpty).
  ///
  /// In en, this message translates to:
  /// **'Start an event'**
  String get eventsStartEvent;

  /// Events tab: the heading over the events from today to the end of this calendar week, which starts on the day the phone's region starts it (MvpEvents). Shown in upper case.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get eventsThisWeek;

  /// Events tab: the heading over a month's events this year, after This week (MvpEvents: December). Shown in upper case.
  ///
  /// In en, this message translates to:
  /// **'{month}'**
  String eventsMonth(DateTime month);

  /// Events tab: the heading over a month's events in a later year, with the year, so it can't be taken for this year's month. Shown in upper case. Approved wording (Sprint 2, decision 28).
  ///
  /// In en, this message translates to:
  /// **'{month}'**
  String eventsMonthOfYear(DateTime month);

  /// Events tab: the error state when the first load fails (the ErrorState README's own example). Approved wording (Sprint 2, decision 28).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your events'**
  String get eventsLoadFailedTitle;

  /// Events tab: the error state's line, as Home's and Crew's.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again. Nothing has been lost.'**
  String get eventsLoadFailedMessage;

  /// Events tab: what a screen reader says once while the skeleton shows, as Home's says Loading your plans. Approved wording (Sprint 2, decision 28).
  ///
  /// In en, this message translates to:
  /// **'Loading your events'**
  String get eventsLoadingLabel;

  /// An event card's headcount, on the Events tab after the time and place (MvpEvents) and beside the faces on Home's Up next (MvpHome). Left out while nobody is going.
  ///
  /// In en, this message translates to:
  /// **'{count} going'**
  String eventGoingCount(int count);

  /// An event card's details line with two of its parts: the time, the place and the headcount, in that order, each left out when empty (MvpEvents, MvpHome).
  ///
  /// In en, this message translates to:
  /// **'{first} · {second}'**
  String eventDetailsTwo(String first, String second);

  /// An event card's details line with all three parts: the time, the place and the headcount (MvpEvents).
  ///
  /// In en, this message translates to:
  /// **'{first} · {second} · {third}'**
  String eventDetailsThree(String first, String second, String third);

  /// What a screen reader hears for an event card's date tile, which shows only THU 3: the whole day on the phone's own calendar, in the order of the phone's region (DateTile README, the full date is read from the card). Approved wording (Sprint 2, decision 28).
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String eventCardDay(DateTime day);

  /// The chip on an event card that you've said Going to (MvpEvents, MvpHome).
  ///
  /// In en, this message translates to:
  /// **'Going'**
  String get eventChipGoing;

  /// The chip on an event card that you've said Maybe to (MvpEvents).
  ///
  /// In en, this message translates to:
  /// **'Maybe'**
  String get eventChipMaybe;

  /// The chip on an event card that you've said you can't go to (MvpHome's Can't go).
  ///
  /// In en, this message translates to:
  /// **'Can’t go'**
  String get eventChipCantGo;

  /// The chip on an event card waiting on your answer. The card opens the event, where you answer (MvpEvents; Sprint 2, decision 7).
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get eventChipReply;

  /// Event page: what a screen reader says for the host's More button in the top bar (MvpEvent's aria-label). Only the host sees it (Sprint 2, decision 11).
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get eventMoreOptions;

  /// Event page: the day line of an event with a day and no time, the same date for everyone. The weekday, month and day in English, in the order of the phone's region (Sprint 1, decision 22): Sat, Nov 28 in the US, Sat 28 Nov in the UK.
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String eventDay(DateTime day);

  /// Event page: the day and time line, the start only (Sprint 2, decision 1), both on the phone's own clock (MvpEvent). The time is eventTimeOnTheHour, eventTimeWithMinutes or eventTime24Hour.
  ///
  /// In en, this message translates to:
  /// **'{day} · {time}'**
  String eventDayAndTime(DateTime day, String time);

  /// An event's start time on the hour, on a phone set to 12-hour time, as the boards write it: 5 PM. The AM and PM words follow the phone's region.
  ///
  /// In en, this message translates to:
  /// **'{time}'**
  String eventTimeOnTheHour(DateTime time);

  /// An event's start time past the hour, on a phone set to 12-hour time: 5:30 PM. The AM and PM words follow the phone's region.
  ///
  /// In en, this message translates to:
  /// **'{time}'**
  String eventTimeWithMinutes(DateTime time);

  /// An event's start time on a phone set to 24-hour time: 17:00.
  ///
  /// In en, this message translates to:
  /// **'{time}'**
  String eventTime24Hour(DateTime time);

  /// Event page: who made the event, by their first name (MvpEvent). Left out once the host has left the group.
  ///
  /// In en, this message translates to:
  /// **'Hosted by {name}'**
  String eventHostedBy(String name);

  /// Event page: the host line when you made the event, in place of Hosted by (the words of MvpEventMenu's sheet header). Approved wording (Sprint 2, decision 28).
  ///
  /// In en, this message translates to:
  /// **'You’re hosting'**
  String get eventYoureHosting;

  /// Event page: the host's note to guests, in quotes, as MvpEvent draws it.
  ///
  /// In en, this message translates to:
  /// **'“{note}”'**
  String eventNote(String note);

  /// Event page: the heading of the card with the faces of those going and the counts (MvpEvent).
  ///
  /// In en, this message translates to:
  /// **'Who’s coming'**
  String get eventWhosComing;

  /// Event page: the counts under Who's coming (MvpEvent). No reply is the group's members who haven't answered yet.
  ///
  /// In en, this message translates to:
  /// **'{going} going · {maybe} maybe · {noReply} no reply'**
  String eventCounts(int going, int maybe, int noReply);

  /// Event page: what a screen reader calls the three answers, as a group (MvpEvent's aria-label).
  ///
  /// In en, this message translates to:
  /// **'Your RSVP'**
  String get eventRsvpLabel;

  /// Event page: the RSVP answer (MvpEvent).
  ///
  /// In en, this message translates to:
  /// **'Going'**
  String get eventRsvpGoing;

  /// Event page: the RSVP answer (MvpEvent).
  ///
  /// In en, this message translates to:
  /// **'Maybe'**
  String get eventRsvpMaybe;

  /// Event page: the RSVP answer (MvpEvent).
  ///
  /// In en, this message translates to:
  /// **'Can’t go'**
  String get eventRsvpCantGo;

  /// Event page: the problem toast when an answer doesn't save. The answer has gone back to what it was (Sprint 2, decision 4); Retry sends the same answer again. Approved wording (Sprint 2, decision 28).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your RSVP. Check your connection and try again.'**
  String get eventRsvpFailed;

  /// The host's More menu: the line under the event's title in the sheet's header (MvpEventMenu). The day on the phone's own calendar, in the order of the phone's region.
  ///
  /// In en, this message translates to:
  /// **'{day} · You’re hosting'**
  String eventMenuSubtitle(DateTime day);

  /// The host's More menu: the one action in Sprint 2, which opens the create form filled in (MvpEventMenu).
  ///
  /// In en, this message translates to:
  /// **'Edit event'**
  String get eventMenuEdit;

  /// Event page: the error state when the first load fails. Approved wording (Sprint 2, decision 28).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this event'**
  String get eventLoadFailedTitle;

  /// Event page: the error state's line, as Home's and Crew's.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again. Nothing has been lost.'**
  String get eventLoadFailedMessage;

  /// Event page: the state for an event that isn't there or that you can't see, such as one in a group you've left. Trying again can't help, so it offers the way back instead (ErrorState README). Approved wording (Sprint 2, decision 28).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t find this event'**
  String get eventNotFoundTitle;

  /// Event page: the not found state's line. Approved wording (Sprint 2, decision 28).
  ///
  /// In en, this message translates to:
  /// **'It may be for a group you’re not in any more.'**
  String get eventNotFoundMessage;

  /// Event page: the not found state's button, back to the tab the page was opened from: Home or Events. Approved wording (Sprint 2, decision 28).
  ///
  /// In en, this message translates to:
  /// **'Back to {screen}'**
  String eventNotFoundBack(String screen);

  /// Create event: the title in the top bar, between Cancel and nothing (MvpCreate).
  ///
  /// In en, this message translates to:
  /// **'New event'**
  String get eventFormNewTitle;

  /// Edit event: the title in the top bar (MvpEdit).
  ///
  /// In en, this message translates to:
  /// **'Edit event'**
  String get eventFormEditTitle;

  /// Create and Edit event: the name field's label (MvpCreate). Needed to send.
  ///
  /// In en, this message translates to:
  /// **'Event name'**
  String get eventFormNameLabel;

  /// Create and Edit event: the day row's title (MvpCreate). It opens the phone's own date picker. Needed to send.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get eventFormDateLabel;

  /// Create event: the day row's value until a day is picked (MvpCreateEmpty).
  ///
  /// In en, this message translates to:
  /// **'Pick a day'**
  String get eventFormPickADay;

  /// Create and Edit event: the day row's value, a day this year, in English in the order of the phone's region (Sprint 1, decision 22): Sat, Nov 28 in the US, Sat 28 Nov in the UK (MvpCreate).
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String eventFormDay(DateTime day);

  /// Create and Edit event: the day row's value for a day in another year, with the year, so Nov 28 next year doesn't read as this year's: Sun, Nov 28, 2027. Not on a board: approved by Caleb (decision 28).
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String eventFormDayOtherYear(DateTime day);

  /// Create and Edit event: the time row's title (MvpCreate). It opens the phone's own time picker. Optional.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get eventFormTimeLabel;

  /// Create and Edit event: the time row's value with no time, a day-only event (MvpCreateEmpty).
  ///
  /// In en, this message translates to:
  /// **'Add a time'**
  String get eventFormAddATime;

  /// Create and Edit event: the time row's value, the start only (Sprint 2, decision 1), on a phone set to 12-hour time: 5:00 PM. The AM and PM words follow the phone's region.
  ///
  /// In en, this message translates to:
  /// **'{time}'**
  String eventFormTime(DateTime time);

  /// Create and Edit event: the time row's value on a phone set to 24-hour time: 17:00.
  ///
  /// In en, this message translates to:
  /// **'{time}'**
  String eventFormTime24Hour(DateTime time);

  /// Create and Edit event: what a screen reader says for the × at the end of the time row once a time is set. It takes the time away, so the event is a day only (Sprint 2, decision 10). Not on a board: approved by Caleb (decision 28).
  ///
  /// In en, this message translates to:
  /// **'Clear the time'**
  String get eventFormClearTime;

  /// Create and Edit event: the Where field's label (MvpCreate). It shows the place's name over the address and opens the Where sheet.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get eventFormWhereLabel;

  /// Create and Edit event: the Where sheet's title (MvpCreateWhere).
  ///
  /// In en, this message translates to:
  /// **'Where is it?'**
  String get eventFormWhereTitle;

  /// The Where sheet: the place name field's label (MvpCreateWhere). Optional.
  ///
  /// In en, this message translates to:
  /// **'Place name'**
  String get eventFormPlaceNameLabel;

  /// The Where sheet: the address field's label (MvpCreateWhere). Optional. The keyboard offers saved addresses.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get eventFormAddressLabel;

  /// The Where sheet: the button that closes it, keeping what was typed (MvpCreateWhere).
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get eventFormWhereDone;

  /// The Where sheet: the heading over the places the group has used before (V2Where). Places piece 1, Part A: its words go under this one, all starting places.
  ///
  /// In en, this message translates to:
  /// **'Recent places'**
  String get placesRecentHeading;

  /// The Where sheet: beside the Recent places heading for five seconds after a place is removed; it puts the place back (V2WhereRemoved).
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get placesUndo;

  /// The Where sheet: what a screen reader says for the × at the end of a recent place (V2Where).
  ///
  /// In en, this message translates to:
  /// **'Remove {place} from recent places'**
  String placesRemove(String place);

  /// The Where sheet: the first row under the place name while it is typed. It keeps the words typed as the place's name and goes on to the address (V2WhereMatch).
  ///
  /// In en, this message translates to:
  /// **'Use “{words}”'**
  String placesUseOwn(String words);

  /// Create and Edit event: the note field's label (MvpCreate). Optional, several lines.
  ///
  /// In en, this message translates to:
  /// **'Note to guests'**
  String get eventFormNoteLabel;

  /// Create and Edit event: the heading over the Secret Santa switch, shown in capitals (MvpCreate).
  ///
  /// In en, this message translates to:
  /// **'Add to this event'**
  String get eventFormAddHeading;

  /// Create and Edit event: the Bring list switch's row title, above Secret Santa (MvpCreate, MvpEdit), Sprint 12.
  ///
  /// In en, this message translates to:
  /// **'Bring list'**
  String get eventFormBringList;

  /// Create and Edit event: the line under the Bring list switch's title (MvpCreate, MvpEdit), Sprint 12. Switching it off on Edit hides the list; the server keeps its things.
  ///
  /// In en, this message translates to:
  /// **'Friends claim what they\'re bringing.'**
  String get eventFormBringListNote;

  /// Create and Edit event: the Secret Santa switch's row title (MvpCreate).
  ///
  /// In en, this message translates to:
  /// **'Secret Santa'**
  String get eventFormSecretSanta;

  /// Create and Edit event: the line under the Secret Santa switch's title (MvpCreate).
  ///
  /// In en, this message translates to:
  /// **'Draw names and set a budget.'**
  String get eventFormSecretSantaNote;

  /// Create event: the main button, pinned at the bottom (MvpCreate). It sends the event to everyone in the group.
  ///
  /// In en, this message translates to:
  /// **'Send to {groupName}'**
  String eventFormSendTo(String groupName);

  /// New event: the label of the first field, and the title of the sheet it opens, where the group or one of your circles in it is picked (V2CircleCreate, V2CircleWho).
  ///
  /// In en, this message translates to:
  /// **'Who’s it for'**
  String get whosItForLabel;

  /// Who's it for sheet: the line under the group's name (V2CircleWho).
  ///
  /// In en, this message translates to:
  /// **'Everyone in the group is invited.'**
  String get whosItForGroupLine;

  /// Who's it for sheet: the line under a circle's name, with the group it's in and how many people are in it (V2CircleWho).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{A circle in {groupName}. Just its 1 person is invited.} other{A circle in {groupName}. Just its {count} people are invited.}}'**
  String whosItForCircleLine(String groupName, int count);

  /// Who's it for sheet: what a screen reader hears on the row picked now (V2CircleWho).
  ///
  /// In en, this message translates to:
  /// **'Picked'**
  String get whosItForPicked;

  /// New event with a circle picked: the main button, pinned at the bottom. It sends the event to just that circle's people (V2CircleCreate).
  ///
  /// In en, this message translates to:
  /// **'Send to {circleName}'**
  String whosItForSendTo(String circleName);

  /// New event: the problem toast when the circle picked was deleted, or you were taken out of it, before the event was sent. Who's it for is back on the group.
  ///
  /// In en, this message translates to:
  /// **'That circle isn’t there any more, so this is back to the whole group. Check who it’s for, then send.'**
  String get whosItForCircleGone;

  /// Create event: the main button while the group's name hasn't loaded, or couldn't be. Not on a board: approved by Caleb (decision 28).
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get eventFormSend;

  /// Create event: the main button's working label while the event is sent. Not on a board: approved by Caleb (decision 28).
  ///
  /// In en, this message translates to:
  /// **'Sending'**
  String get eventFormSending;

  /// Create event: the line under the main button while it can't be pressed yet (MvpCreateEmpty).
  ///
  /// In en, this message translates to:
  /// **'Add a name and a day to send it.'**
  String get eventFormSendHint;

  /// Create event: the problem toast when the event didn't send. Everything typed stays. Not on a board: approved by Caleb (decision 28).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send the event. Check your connection and try again.'**
  String get eventFormSendFailed;

  /// Edit event: the main button, pinned at the bottom (MvpEdit). It can be pressed once something has changed.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get eventFormSave;

  /// Edit event: the main button's working label while the changes save. Not on a board: approved by Caleb (decision 28).
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get eventFormSaving;

  /// Edit event: the line under Save changes while the name is empty, so it can't be pressed. Not on a board: approved by Caleb (decision 28).
  ///
  /// In en, this message translates to:
  /// **'Add a name to save it.'**
  String get eventFormSaveHint;

  /// Edit event: the problem toast when the changes didn't save. Everything typed stays. Not on a board: approved by Caleb (decision 28).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your changes. Check your connection and try again.'**
  String get eventFormSaveFailed;

  /// Create and Edit event: the problem toast when the server refused the text, such as a control character pasted into a name. Everything typed stays. Not on a board: approved by Caleb (decision 28).
  ///
  /// In en, this message translates to:
  /// **'Some of the text has characters that can’t be shown. Take them out and try again.'**
  String get eventFormTextRefused;

  /// Edit event: the problem toast on the event page when the server says this person can't change the event, as the form closes. Its Retry loads the event again. Not on a board: approved by Caleb (decision 28).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your changes. Only the person who made this event can edit it.'**
  String get eventFormNotYours;

  /// Edit event: the error state's heading when the event couldn't be read to fill the form. Not on a board: approved by Caleb (decision 28).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this event'**
  String get eventFormLoadFailedTitle;

  /// Edit event: the error state's line, as Home's (MvpHomeError).
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again. Nothing has been lost.'**
  String get eventFormLoadFailedMessage;

  /// Edit event: what a screen reader hears while the form's skeleton shows. Not on a board: approved by Caleb (decision 28).
  ///
  /// In en, this message translates to:
  /// **'Loading the event'**
  String get eventFormLoadingLabel;

  /// Create event: the title of the sheet Cancel and Android's back open once something is typed or picked (Sprint 2, decision 22).
  ///
  /// In en, this message translates to:
  /// **'Discard this event?'**
  String get eventFormDiscardTitle;

  /// Create event: the discard sheet's line, above its buttons, saying no one has it yet. Approved by Caleb (decision 27).
  ///
  /// In en, this message translates to:
  /// **'Nothing has been sent yet.'**
  String get eventFormDiscardNote;

  /// Edit event: the title of the sheet Cancel and Android's back open once something has changed (Sprint 2, decision 22). Approved by Caleb (decision 27).
  ///
  /// In en, this message translates to:
  /// **'Discard your changes?'**
  String get eventFormDiscardChangesTitle;

  /// Edit event: the discard sheet's line, above its buttons, saying what happens to other people (Sheet README). Approved by Caleb (decision 27).
  ///
  /// In en, this message translates to:
  /// **'Friends still see the event as it was.'**
  String get eventFormDiscardChangesNote;

  /// Create and Edit event: the discard sheet's danger button. It closes the form, keeping nothing (Sprint 2, decision 22).
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get eventFormDiscard;

  /// Create and Edit event: the discard sheet's ghost button, under Discard. It closes the sheet and leaves the form as it was (Sprint 2, decision 22).
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get eventFormKeepEditing;

  /// Edit event: the problem toast on the event page when someone who isn't the host opens Edit, as it closes; nothing was saved. Its Retry loads the event again. Not on a board: approved wording (Sprint 2, decision 31).
  ///
  /// In en, this message translates to:
  /// **'Only the person who made this event can edit it.'**
  String get eventFormOnlyHost;

  /// A link tile on your wish list: what a screen reader hears for its remove badge, the cross in its corner (MvpSantaIn, `aria-label`).
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String tileRemoveLink(String name);

  /// Secret Santa: the eyebrow on your hidden match card, shown in capitals (MvpSantaMatch).
  ///
  /// In en, this message translates to:
  /// **'Your match'**
  String get santaMatchEyebrow;

  /// Secret Santa: one of the four dots standing in for your match's name on the hidden card (MvpSantaMatch). Not read aloud.
  ///
  /// In en, this message translates to:
  /// **'•'**
  String get santaMatchDot;

  /// Secret Santa: the hidden match card's line; tapping the card shows your match (MvpSantaMatch).
  ///
  /// In en, this message translates to:
  /// **'Tap to reveal'**
  String get santaMatchTapToReveal;

  /// Secret Santa: the hidden match card's last line (MvpSantaMatch).
  ///
  /// In en, this message translates to:
  /// **'Only you can see this.'**
  String get santaMatchOnlyYou;

  /// Secret Santa: the eyebrow on your revealed match, shown in capitals (MvpSantaRevealed).
  ///
  /// In en, this message translates to:
  /// **'You got'**
  String get santaMatchYouGot;

  /// Secret Santa: the line under your match's name once revealed (MvpSantaRevealed).
  ///
  /// In en, this message translates to:
  /// **'Shh. Keep it secret.'**
  String get santaMatchKeepSecret;

  /// Secret Santa: the button on your revealed match that hides it again (MvpSantaRevealed).
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get santaMatchHide;

  /// Secret Santa: the line under the ring of faces while the server draws names (Motion 24 · Drawing names).
  ///
  /// In en, this message translates to:
  /// **'Drawing names'**
  String get santaDrawingNames;

  /// Event page: the Secret Santa card's heading, which opens the Secret Santa screen (MvpSantaEvent).
  ///
  /// In en, this message translates to:
  /// **'Secret Santa'**
  String get eventSantaTitle;

  /// Sprint 12. Event page: the Bring list card's heading, which opens the Bring list screen (MvpEvent).
  ///
  /// In en, this message translates to:
  /// **'Bring list'**
  String get eventBringTitle;

  /// Sprint 12. Event page: the Bring list card's line on the right of its heading while nothing is on the list.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet'**
  String get eventBringNothingYet;

  /// Under the Bring list card's first rows on the event page, when the list has more things than the card shows: how many more there are. The whole card opens the list.
  ///
  /// In en, this message translates to:
  /// **'{count} more'**
  String eventBringMore(int count);

  /// Sprint 12. A bring list tile: the small button that claims an open thing for you (MvpBring, MvpEvent).
  ///
  /// In en, this message translates to:
  /// **'Claim'**
  String get bringClaim;

  /// Sprint 12. A bring list tile you claimed: the small button that gives it back (MvpBringMine).
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get bringUndo;

  /// Sprint 12. A bring list tile that's open while you already claim another thing (MvpBringMine).
  ///
  /// In en, this message translates to:
  /// **'Still open'**
  String get bringStillOpen;

  /// Sprint 12. A bring list tile you claimed: the word beside your face (MvpBringMine).
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get bringYou;

  /// Sprint 12. A bring list tile's cross in its corner: what a screen reader hears (MvpBringHost, `aria-label`).
  ///
  /// In en, this message translates to:
  /// **'Remove {label}'**
  String bringRemove(String label);

  /// Sprint 12. How much of the bring list is claimed: on the event page's card beside its heading (MvpEvent).
  ///
  /// In en, this message translates to:
  /// **'{claimed} of {total} claimed'**
  String bringClaimedCount(int claimed, int total);

  /// Sprint 12. The problem toast when a claim, an Undo or a removal on the bring list doesn't save; it has Retry.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save. Check your connection and try again.'**
  String get bringCouldntSave;

  /// Sprint 12. The toast when a friend claimed the thing you tapped Claim on just before you (Motion 20).
  ///
  /// In en, this message translates to:
  /// **'{name} claimed it first.'**
  String bringTakenBy(String name);

  /// Sprint 12. The toast when a friend claimed the thing you tapped Claim on just before you, and their name isn't known (Motion 20).
  ///
  /// In en, this message translates to:
  /// **'A friend claimed it first.'**
  String get bringTakenBySomeone;

  /// Event page: the coral chip beside the Secret Santa card's heading before you answer (MvpSantaEvent).
  ///
  /// In en, this message translates to:
  /// **'Are you in?'**
  String get eventSantaAsk;

  /// Event page: the chip beside the Secret Santa card's heading once you said I'm in, before names are drawn.
  ///
  /// In en, this message translates to:
  /// **'You’re in'**
  String get eventSantaYoureIn;

  /// Event page: the chip beside the Secret Santa card's heading once you said Not this year.
  ///
  /// In en, this message translates to:
  /// **'Not this year'**
  String get eventSantaNotThisYear;

  /// Event page: the chip beside the Secret Santa card's heading once the host has drawn names.
  ///
  /// In en, this message translates to:
  /// **'Names are drawn'**
  String get eventSantaDrawn;

  /// Event page: the Secret Santa card's line before the draw, with no gift limit set (MvpSantaEvent). Count is everyone who said I'm in.
  ///
  /// In en, this message translates to:
  /// **'{count} in · names not drawn yet'**
  String eventSantaSummaryOpen(int count);

  /// Event page: the Secret Santa card's line before the draw, with the gift limit in whole dollars (MvpSantaEvent). Always US dollars, whatever the phone's region (Sprint 3 note, decision 2).
  ///
  /// In en, this message translates to:
  /// **'\${limit} limit · {count} in · names not drawn yet'**
  String eventSantaSummaryOpenWithLimit(int limit, int count);

  /// Event page: the Secret Santa card's line after the draw, with no gift limit set.
  ///
  /// In en, this message translates to:
  /// **'{count} in · names are drawn'**
  String eventSantaSummaryDrawn(int count);

  /// Event page: the Secret Santa card's line after the draw, with the gift limit in whole dollars. Always US dollars, whatever the phone's region (Sprint 3 note, decision 2).
  ///
  /// In en, this message translates to:
  /// **'\${limit} limit · {count} in · names are drawn'**
  String eventSantaSummaryDrawnWithLimit(int limit, int count);

  /// Event page: the Secret Santa choice that shows inside the RSVP card, under Going, Maybe and Can't go, once you've answered the RSVP, until names are drawn (Sprint 16.6, decision 8).
  ///
  /// In en, this message translates to:
  /// **'Join Secret Santa?'**
  String get eventSantaQuestionTitle;

  /// Event page: the line under the Secret Santa choice, with the gift limit in whole dollars: you can join whether or not you're coming. Always US dollars, whatever the phone's region. Count is everyone who said I'm in.
  ///
  /// In en, this message translates to:
  /// **'Open to everyone, coming or not. \${limit} limit · {count} in'**
  String eventSantaQuestionLine(int limit, int count);

  /// Event page: the line under the Secret Santa choice, with no gift limit set. Count is everyone who said I'm in.
  ///
  /// In en, this message translates to:
  /// **'Open to everyone, coming or not. {count} in'**
  String eventSantaQuestionLineNoLimit(int count);

  /// Event page: the Secret Santa choice's option that joins you, ticked once picked.
  ///
  /// In en, this message translates to:
  /// **'I’m in'**
  String get eventSantaQuestionIn;

  /// Event page: the Secret Santa choice's option that says you're sitting this one out, ticked once picked.
  ///
  /// In en, this message translates to:
  /// **'Not this year'**
  String get eventSantaQuestionOut;

  /// Secret Santa screen: its large title (MvpSanta).
  ///
  /// In en, this message translates to:
  /// **'Secret Santa'**
  String get santaTitle;

  /// Secret Santa screen: the line under the title before the draw, with no gift limit set. The event's day on the phone's own calendar.
  ///
  /// In en, this message translates to:
  /// **'Swap on {day}'**
  String santaLineOpen(DateTime day);

  /// Secret Santa screen: the line under the title before the draw (MvpSanta): the gift limit in whole dollars and the event's day on the phone's own calendar. Always US dollars, whatever the phone's region (Sprint 3 note, decision 2).
  ///
  /// In en, this message translates to:
  /// **'\${limit} limit · swap on {day}'**
  String santaLineOpenWithLimit(int limit, DateTime day);

  /// Secret Santa screen: the line under the title after the draw, with no gift limit set.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Names are drawn · 1 is in} other{Names are drawn · {count} are in}}'**
  String santaLineDrawn(int count);

  /// Secret Santa screen: the line under the title after the draw (MvpSantaMatch), with the gift limit in whole dollars. Always US dollars, whatever the phone's region (Sprint 3 note, decision 2).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{\${limit} limit · names are drawn · 1 is in} other{\${limit} limit · names are drawn · {count} are in}}'**
  String santaLineDrawnWithLimit(int count, int limit);

  /// Secret Santa screen: the problem toast when an answer to Are you in? didn't save; the choice has gone back to what it was.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your answer. Check your connection and try again.'**
  String get santaAnswerFailed;

  /// Secret Santa screen: the toast when an answer to Are you in? arrived after the host drew names; the screen moves on to the drawn state, with no Retry.
  ///
  /// In en, this message translates to:
  /// **'Names were just drawn'**
  String get santaAnswerJustDrawn;

  /// Secret Santa screen: who's in so far, beside their faces (MvpSanta).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nobody’s in yet} other{{count} in so far}}'**
  String santaInSoFar(int count);

  /// Secret Santa screen: the line under who's in so far once every member has answered.
  ///
  /// In en, this message translates to:
  /// **'Everyone has answered.'**
  String get santaWaitingNobody;

  /// Secret Santa screen: the line under who's in so far when only you haven't answered.
  ///
  /// In en, this message translates to:
  /// **'You haven’t answered.'**
  String get santaWaitingYou;

  /// Secret Santa screen: the line under who's in so far when one friend hasn't answered (MvpSantaIn).
  ///
  /// In en, this message translates to:
  /// **'{name} hasn’t answered.'**
  String santaWaitingOne(String name);

  /// Secret Santa screen: the line under who's in so far when you and one friend haven't answered (MvpSanta).
  ///
  /// In en, this message translates to:
  /// **'You and {name} haven’t answered.'**
  String santaWaitingYouAndOne(String name);

  /// Secret Santa screen: the line under who's in so far when two friends haven't answered.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second} haven’t answered.'**
  String santaWaitingTwo(String first, String second);

  /// Secret Santa screen: the line under who's in so far when you and two or more friends haven't answered. Count is the friends, always 2 or more.
  ///
  /// In en, this message translates to:
  /// **'You and {count} others haven’t answered.'**
  String santaWaitingYouAndMore(int count);

  /// Secret Santa screen: the line under who's in so far when three or more friends haven't answered: the first one named, then how many more, always 2 or more.
  ///
  /// In en, this message translates to:
  /// **'{name} and {count} others haven’t answered.'**
  String santaWaitingMore(String name, int count);

  /// Secret Santa screen: the heading over your wish list, shown in capitals (MvpSantaIn), and the row and screen title for it after the draw (MvpSantaMatch).
  ///
  /// In en, this message translates to:
  /// **'Your wish list'**
  String get santaYourWishList;

  /// Secret Santa screen: the label of your wish list's note (MvpSantaIn).
  ///
  /// In en, this message translates to:
  /// **'Things you’d like'**
  String get santaWishNoteLabel;

  /// Secret Santa screen: the line under your wish list's tiles (MvpSantaIn).
  ///
  /// In en, this message translates to:
  /// **'Optional. Only the friend who draws your name sees it. Paste a link into the note and it moves down here as a tile.'**
  String get santaWishFootnote;

  /// Secret Santa screen: what a screen reader calls the tiles of your wish list's links.
  ///
  /// In en, this message translates to:
  /// **'Your links'**
  String get santaWishLinks;

  /// Secret Santa screen: the problem toast when your wish list didn't save. Retry sends it again.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your wish list. Check your connection and try again.'**
  String get santaWishSaveFailed;

  /// Secret Santa screen after the draw: the line under the Your wish list row (MvpSantaMatch).
  ///
  /// In en, this message translates to:
  /// **'Your Santa can see it.'**
  String get santaWishRowNote;

  /// Secret Santa screen: the tile at the end of your wish list's links that opens the Add a link sheet (MvpSantaIn).
  ///
  /// In en, this message translates to:
  /// **'Add a link'**
  String get santaAddLinkTile;

  /// The Add a link sheet: its title (MvpSantaInEdit).
  ///
  /// In en, this message translates to:
  /// **'Add a link'**
  String get santaAddLinkTitle;

  /// The Add a link sheet: the line under its title (MvpSantaInEdit).
  ///
  /// In en, this message translates to:
  /// **'Copy it from the store’s page. Your Santa taps the tile to open it.'**
  String get santaAddLinkSubtitle;

  /// The Add a link sheet: the link field's label (MvpSantaInEdit).
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get santaLinkLabel;

  /// The Add a link sheet: the label of the link's optional name (MvpSantaInEdit).
  ///
  /// In en, this message translates to:
  /// **'What is it?'**
  String get santaLinkNameLabel;

  /// The Add a link sheet: the line under the link's name (MvpSantaInEdit).
  ///
  /// In en, this message translates to:
  /// **'Optional. Left empty, the tile shows the site’s name.'**
  String get santaLinkNameHelper;

  /// The Add a link sheet: its button, which adds the tile and closes the sheet (MvpSantaInEdit).
  ///
  /// In en, this message translates to:
  /// **'Add link'**
  String get santaAddLinkButton;

  /// The Add a link sheet: the link field's error when Add link is tapped with nothing in it.
  ///
  /// In en, this message translates to:
  /// **'Paste the link from the store’s page.'**
  String get santaLinkEmpty;

  /// The Add a link sheet: the link field's error when what was typed isn't an http or https link.
  ///
  /// In en, this message translates to:
  /// **'That isn’t a web link. Copy it from the store’s page.'**
  String get santaLinkNotALink;

  /// The Add a link sheet: the link field's error when the link is longer than the server takes.
  ///
  /// In en, this message translates to:
  /// **'That link is too long. Copy a shorter one from the store’s page.'**
  String get santaLinkTooLong;

  /// The Add a link sheet: the link field's error when the same link is already a tile.
  ///
  /// In en, this message translates to:
  /// **'That link is already on your list.'**
  String get santaLinkAlready;

  /// Secret Santa screen: the toast when tapping a link tile couldn't open the phone's browser.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the link.'**
  String get santaLinkOpenFailed;

  /// Your profile: the heading over your wishlist, shown in capitals (V2BdayWishMine, V2BdayYouCards). Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Your wishlist'**
  String get wishlistYoursHeading;

  /// Your profile: the line under your wishlist (V2BdayWishMine). Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Friends can claim one before your birthday. You never see who claimed what.'**
  String get wishlistYoursFootnote;

  /// Your profile: the tile at the end of your wishlist that adds a link (V2BdayWishMine). Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Add a link'**
  String get wishlistAddTile;

  /// The sheet that adds a link to your wishlist: its title. Not drawn on a board; as Secret Santa's Add a link (MvpSantaInEdit). Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Add a link'**
  String get wishlistAddTitle;

  /// The sheet that adds a link to your wishlist: the line under its title. Not drawn on a board. Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Copy it from the store’s page. Friends tap the tile to open it.'**
  String get wishlistAddSubtitle;

  /// The sheet that adds a link to your wishlist: its button. Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Add link'**
  String get wishlistAddButton;

  /// The sheet a tap on one of your wishlist's tiles opens, to change its link or name. Not drawn on a board. Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Change this link'**
  String get wishlistChangeTitle;

  /// The sheet that changes a link on your wishlist: its button. Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get wishlistChangeButton;

  /// Your profile: the toast, with Retry, when adding, changing or removing a wishlist link didn't reach the server. Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your wishlist.'**
  String get wishlistSaveFailed;

  /// Your profile: the toast when the server turned a link away (too long, not a web link, or the list already full). Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'That link can’t go on your wishlist.'**
  String get wishlistRefused;

  /// Your profile: what shows under Your wishlist, with Try again, when the list couldn't be read. Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your wishlist.'**
  String get wishlistLoadFailedLine;

  /// A friend's wishlist, from their birthday plan: its title (V2BdayWish). Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'{name}’s wishlist'**
  String wishlistFriendTitle(String name);

  /// A friend's wishlist: the line under its title (V2BdayWish). Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Claim one so nobody doubles up. {name} never sees who claimed what.'**
  String wishlistFriendNote(String name);

  /// A friend's wishlist: the button on a wish nobody has claimed (V2BdayWish). Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Claim'**
  String get wishlistClaim;

  /// A friend's wishlist: a wish someone else claimed, with no name on it (V2BdayWish). Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Taken'**
  String get wishlistTaken;

  /// A friend's wishlist: a wish you claimed, beside Undo (V2BdayWish). Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'You’re getting this'**
  String get wishlistYours;

  /// A friend's wishlist: gives back your claim on a wish (V2BdayWish). Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get wishlistUndo;

  /// A friend's wishlist: what a screen reader hears for Undo. Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Undo your claim on {wish}'**
  String wishlistUndoLabel(String wish);

  /// A friend's birthday plan: the Wishlist row's line, and their wishlist's page, when they have no wishes (Builds 6). Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'{name} hasn’t added any yet.'**
  String wishlistNoneYet(String name);

  /// A friend's wishlist: the toast when a friend's claim got there first; the wish now reads Taken (Motion 20). Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Someone else claimed that one first.'**
  String get wishlistTakenFirst;

  /// A friend's wishlist: the toast when the wish was removed before your claim or Undo reached the server. Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'That one isn’t on the list any more.'**
  String get wishlistWishGone;

  /// A friend's wishlist: the toast, with Retry, when a claim or an Undo didn't reach the server. Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your claim.'**
  String get wishlistClaimFailed;

  /// A friend's wishlist: what a screen reader hears while it loads. Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Loading the wishlist'**
  String get wishlistLoadingLabel;

  /// A friend's wishlist when its first read fails. Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the wishlist'**
  String get wishlistLoadFailedTitle;

  /// Under wishlistLoadFailedTitle. Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get wishlistLoadFailedMessage;

  /// A friend's wishlist when its birthday plan can't be read any more: closed, or the person left. Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'This plan has closed'**
  String get wishlistGoneTitle;

  /// Under wishlistGoneTitle. Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'A birthday plan’s wishlist stays open for a week after the day.'**
  String get wishlistGoneMessage;

  /// The way back from a closed plan's wishlist. {place} is the birthday plan's title. Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Back to {place}'**
  String wishlistGoneBack(String place);

  /// A friend's birthday plan: the Wishlist row's title (V2BdayPlan, V2BdayPlanAfter). Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Wishlist'**
  String get wishlistRowTitle;

  /// A friend's birthday plan: the Wishlist row's line, how many wishes and how many are claimed, yours among them (V2BdayPlan: 5 things · 2 taken). Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 thing} other{{count} things}} · {taken} taken'**
  String wishlistRowLine(int count, int taken);

  /// A friend's birthday plan: the Wishlist row's line when the wishlist couldn't be read. Birthday piece 2 (bday-2), Part B.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load it. Open it to try again.'**
  String get wishlistRowFailed;

  /// Secret Santa screen after the draw: the heading over your match's wish list while the match is hidden, shown in capitals (MvpSantaMatch).
  ///
  /// In en, this message translates to:
  /// **'Their wish list'**
  String get santaTheirWishList;

  /// Secret Santa screen after the draw: what shows in place of your match's wish list while the match is hidden (MvpSantaMatch).
  ///
  /// In en, this message translates to:
  /// **'Reveal your match to see what they’re hoping for.'**
  String get santaRevealToSee;

  /// Secret Santa screen after the draw: the heading over your match's wish list once revealed, shown in capitals (MvpSantaRevealed).
  ///
  /// In en, this message translates to:
  /// **'{name}’s wish list'**
  String santaNamedWishList(String name);

  /// Secret Santa screen after the draw: what shows under your revealed match's wish list heading when they haven't written one.
  ///
  /// In en, this message translates to:
  /// **'Nothing on their list yet. Check back closer to the swap.'**
  String get santaNoWishYet;

  /// Secret Santa screen after the draw: your match's name when they have left the group and their name can't be read (Sprint 3 note, decision 5). Also event chat's name for a message's sender who has left the group, over the message and on the Chat card (Sprint 9). No board draws it in chat.
  ///
  /// In en, this message translates to:
  /// **'Someone who left'**
  String get santaSomeoneWhoLeft;

  /// Secret Santa screen after the draw, for someone who wasn't in it: the heading of the card that says so.
  ///
  /// In en, this message translates to:
  /// **'Names are drawn'**
  String get santaNotInDrawTitle;

  /// Secret Santa screen after the draw, for someone who didn't answer or said Not this year.
  ///
  /// In en, this message translates to:
  /// **'You weren’t in this year’s draw, so there’s no match for you.'**
  String get santaNotInDrawMessage;

  /// Secret Santa screen: the error state's heading when its first load failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load Secret Santa'**
  String get santaLoadFailedTitle;

  /// Secret Santa screen: the error state's line when its first load failed.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again. Nothing has been lost.'**
  String get santaLoadFailedMessage;

  /// Secret Santa screen: the heading when the host has switched Secret Santa off for this event.
  ///
  /// In en, this message translates to:
  /// **'Secret Santa is off'**
  String get santaOffTitle;

  /// Secret Santa screen: the line when the host has switched Secret Santa off for this event.
  ///
  /// In en, this message translates to:
  /// **'The host switched it off for this event.'**
  String get santaOffMessage;

  /// Secret Santa screen: the heading when the event isn't there or the signed-in person can't see it.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t find this Secret Santa'**
  String get santaNotFoundTitle;

  /// Secret Santa screen: the line when the event isn't there or the signed-in person can't see it.
  ///
  /// In en, this message translates to:
  /// **'It may be for a group you’re not in any more.'**
  String get santaNotFoundMessage;

  /// Secret Santa screen: the line under the title on the host's phone before the draw (MvpSantaHost). The gift limit has its own row there. The event's day on the phone's own calendar.
  ///
  /// In en, this message translates to:
  /// **'You’re running this one · swap on {day}'**
  String santaLineHost(DateTime day);

  /// Secret Santa host setup: the host, in a pair ("You and Dana"), on their person tile in Add a pair, and anywhere setup names them (MvpSantaPair).
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get santaHostYou;

  /// Secret Santa host setup: the name for someone in a pair or the list who is no longer in the group, or while the group loads.
  ///
  /// In en, this message translates to:
  /// **'Someone'**
  String get santaHostSomeone;

  /// Secret Santa host setup: the gift limit row's title (MvpSantaHost).
  ///
  /// In en, this message translates to:
  /// **'Gift limit'**
  String get santaHostGiftLimit;

  /// Secret Santa host setup: the gift limit row's value when there is no limit; it is typed over (Sprint 3, decision 2).
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get santaHostGiftLimitNone;

  /// Secret Santa host setup: a gift limit in whole dollars, as the field shows it while it is typed ("$30", MvpSantaHost). The amount is digits only, with no grouping.
  ///
  /// In en, this message translates to:
  /// **'\${amount}'**
  String santaHostDollars(String amount);

  /// Secret Santa host setup: the error under the gift limit when it is over the largest limit (`app_config`), or the server refused it (Motion 15 · Field error).
  ///
  /// In en, this message translates to:
  /// **'Make it \${max} or less, in whole dollars.'**
  String santaHostGiftLimitTooHigh(int max);

  /// Secret Santa host setup: the gift limit error while the largest limit couldn't be read.
  ///
  /// In en, this message translates to:
  /// **'That gift limit is too high. Try a smaller one, in whole dollars.'**
  String get santaHostGiftLimitTooHighNoMax;

  /// Secret Santa host setup: the problem toast when the gift limit didn't save; the field shows the saved limit again, and Retry sends the same one.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save the gift limit. Check your connection and try again.'**
  String get santaHostGiftLimitFailed;

  /// Secret Santa host setup: the pairs group's label, shown in capitals (MvpSantaHost).
  ///
  /// In en, this message translates to:
  /// **'Can’t draw each other'**
  String get santaHostCantDraw;

  /// Secret Santa host setup: two people who can't draw each other, in their row and in Add a pair ("Jordan and Dana").
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}'**
  String santaHostPairNames(String first, String second);

  /// Secret Santa host setup: what a screen reader hears for the × on a pair's row (MvpSantaHost, `aria-label`).
  ///
  /// In en, this message translates to:
  /// **'Remove {pair}'**
  String santaHostRemovePair(String pair);

  /// Secret Santa host setup: the row that opens Add a pair (MvpSantaHost).
  ///
  /// In en, this message translates to:
  /// **'Add a pair'**
  String get santaHostAddPair;

  /// Secret Santa host setup: under the pairs when the server says they make a draw impossible (RD011); nothing was drawn. It goes once a pair is removed.
  ///
  /// In en, this message translates to:
  /// **'These pairs leave no way to draw names. Remove one, then draw again.'**
  String get santaHostPairsImpossible;

  /// Secret Santa host setup: the problem toast when a pair didn't save; Retry adds it again.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t add the pair. Check your connection and try again.'**
  String get santaHostAddPairFailed;

  /// Secret Santa host setup: the problem toast when a pair wasn't removed; Retry removes it again.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t remove the pair. Check your connection and try again.'**
  String get santaHostRemovePairFailed;

  /// Secret Santa host setup: the Add a pair sheet's title (MvpSantaPair).
  ///
  /// In en, this message translates to:
  /// **'Who can’t draw each other?'**
  String get santaHostPairTitle;

  /// Secret Santa host setup: the Add a pair sheet's line under its title (MvpSantaPair).
  ///
  /// In en, this message translates to:
  /// **'Tap two people, like a couple.'**
  String get santaHostPairNote;

  /// Secret Santa host setup: what a screen reader hears for the person tiles in Add a pair (MvpSantaPair, `aria-label`).
  ///
  /// In en, this message translates to:
  /// **'People who are in'**
  String get santaHostPairPeople;

  /// Secret Santa host setup: Add a pair's line once two are picked, the names in bold (MvpSantaPair).
  ///
  /// In en, this message translates to:
  /// **'{pair} won’t draw each other.'**
  String santaHostPairWontDraw(String pair);

  /// Secret Santa host setup: Add a pair's line when the two picked are a pair already; Add this pair can't be tapped. Not on a board.
  ///
  /// In en, this message translates to:
  /// **'{pair} already can’t draw each other.'**
  String santaHostPairAlready(String pair);

  /// Secret Santa host setup: Add a pair's button; it waits for two people (MvpSantaPair).
  ///
  /// In en, this message translates to:
  /// **'Add this pair'**
  String get santaHostAddThisPair;

  /// Secret Santa host setup: the label of the group of who's in, shown in capitals (MvpSantaHost).
  ///
  /// In en, this message translates to:
  /// **'Who’s in'**
  String get santaHostWhosIn;

  /// Secret Santa host setup: beside the faces of who's in ("7 are in", MvpSantaHost).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nobody’s in yet} =1{1 is in} other{{count} are in}}'**
  String santaHostInCount(int count);

  /// Secret Santa host setup: a row for a member who hasn't said "I'm in" or "Not this year" (MvpSantaHost), with Nudge at its end from Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'{name} hasn’t answered'**
  String santaHostNotAnswered(String name);

  /// Secret Santa host setup: the host's own row in who's in before they answer below.
  ///
  /// In en, this message translates to:
  /// **'You haven’t answered'**
  String get santaHostYouNotAnswered;

  /// Secret Santa host setup: the main button, and the confirm sheet's (MvpSantaHost, MvpSantaDraw).
  ///
  /// In en, this message translates to:
  /// **'Draw names'**
  String get santaHostDrawNames;

  /// Secret Santa host setup: the line under Draw names, the fewest from `app_config` (MvpSantaHost).
  ///
  /// In en, this message translates to:
  /// **'Needs at least {count} people. Once names are drawn, nothing here can be changed.'**
  String santaHostDrawHint(int count);

  /// Secret Santa host setup: the line under Draw names while the fewest people a draw takes hasn't loaded.
  ///
  /// In en, this message translates to:
  /// **'Once names are drawn, nothing here can be changed.'**
  String get santaHostDrawLocks;

  /// Secret Santa host setup: the confirm sheet's title (MvpSantaDraw).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Draw names for 1 person?} other{Draw names for {count} people?}}'**
  String santaHostDrawTitle(int count);

  /// Secret Santa host setup: the confirm sheet's line (MvpSantaDraw).
  ///
  /// In en, this message translates to:
  /// **'Everyone who’s in gets their match right away. After this nobody can join or drop out, and the pairs can’t be changed.'**
  String get santaHostDrawBody;

  /// Secret Santa host setup: the confirm sheet's ghost button; it closes the sheet (MvpSantaDraw).
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get santaHostDrawNotYet;

  /// Secret Santa host setup: the problem toast when the draw failed and the setup comes back (Motion 24, "a toast says to try again"). Retry draws again.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t draw names. Nothing changed. Check your connection and try again.'**
  String get santaHostDrawFailed;

  /// Secret Santa host setup: the problem toast when the server says too few are in (RD010); Retry reads the Secret Santa again.
  ///
  /// In en, this message translates to:
  /// **'Not enough people are in to draw names yet.'**
  String get santaHostDrawTooFew;

  /// Secret Santa host setup: the problem toast when a change was refused because names are drawn (RD009); the screen moves on to the drawn state.
  ///
  /// In en, this message translates to:
  /// **'Names are already drawn, so setup can’t change.'**
  String get santaHostAlreadyDrawn;

  /// Secret Santa host setup: the problem toast when the server refused a change: switched off, gone, or you aren't its host any more. Retry reads it again.
  ///
  /// In en, this message translates to:
  /// **'This Secret Santa can’t be changed right now.'**
  String get santaHostSetupGone;

  /// Secret Santa host setup: the problem toast when a pair names someone who left (RD013). Retry reads the Secret Santa again.
  ///
  /// In en, this message translates to:
  /// **'One of them isn’t in the group any more.'**
  String get santaHostNotInGroup;

  /// Welcome: the line under the wordmark (MvpWelcome).
  ///
  /// In en, this message translates to:
  /// **'Plans, birthdays and who owes who, for your whole crew in one place.'**
  String get welcomeLine;

  /// Welcome: the main button; it opens Sign in (MvpWelcome).
  ///
  /// In en, this message translates to:
  /// **'Continue with email'**
  String get welcomeContinueWithEmail;

  /// Sign in with Apple's button, on an iPhone only (decision 2): Welcome, Log in and the invite link's Make your account sheet (MvpWelcome, MvpLogin). The words are the boards'; the build uses Apple's own button.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get welcomeContinueWithApple;

  /// Log in: the word on the rule between Send link and Continue with Apple (MvpLogin).
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get appleSignInOr;

  /// Sign in with Apple: the problem toast when it didn't work, no connection included (Foundations states). Retry opens Apple's sheet again. No board draws it. Wording not yet approved.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t sign in with Apple. Check your connection and try again.'**
  String get appleSignInFailed;

  /// Welcome: Google sign-in's button, shown only once the app config switches Google on (Sprint 4, decision 2). No board draws it. Wording not yet approved.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get welcomeContinueWithGoogle;

  /// Welcome: the quiet button under the others; it opens Log in (MvpWelcome).
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get welcomeLogIn;

  /// Welcome: the line under Log in, shown only once the app has a terms page; {terms} is the link (MvpWelcome). Sprint 15.
  ///
  /// In en, this message translates to:
  /// **'By continuing you agree to the {terms}.'**
  String welcomeTerms(String terms);

  /// Welcome: the link in the line under Log in, which opens the terms page, the terms and privacy together (MvpWelcome). Sprint 15.
  ///
  /// In en, this message translates to:
  /// **'Terms and Privacy Policy'**
  String get welcomeTermsLink;

  /// Development and profile builds only: the quiet link under Welcome's buttons that opens the Sign in as list (Sprint 4, decision 11). Friends never see it. No board draws it. Wording not yet approved.
  ///
  /// In en, this message translates to:
  /// **'Sign in as a test person'**
  String get welcomeSignInAsTestPerson;

  /// Sign in: the heading (MvpEmail).
  ///
  /// In en, this message translates to:
  /// **'What’s your email?'**
  String get signInTitle;

  /// Sign in: the line under the heading (MvpEmail, MvpInviteEmail). One email carries a link and a code (decision 1).
  ///
  /// In en, this message translates to:
  /// **'We’ll send a link and a 6-digit code to sign you in. No password to remember.'**
  String get signInNote;

  /// Log in: the heading (MvpLogin).
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get logInTitle;

  /// Log in: the line under the heading (MvpLogin).
  ///
  /// In en, this message translates to:
  /// **'Enter the email you signed up with and we’ll send a link and a code.'**
  String get logInNote;

  /// Sign in and Log in: the email field's label (MvpEmail).
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get signInEmailLabel;

  /// Sign in and Log in: the main button (MvpEmail, MvpLogin). The email carries the link and the code.
  ///
  /// In en, this message translates to:
  /// **'Send link'**
  String get signInSendCode;

  /// Sign in and Log in: the main button while the email is being sent. No board draws it. Wording not yet approved.
  ///
  /// In en, this message translates to:
  /// **'Sending link'**
  String get signInSendingCode;

  /// Sign in and Log in: the error under an address that can't be one (MvpEmailError).
  ///
  /// In en, this message translates to:
  /// **'That email is missing its ending, like .com.'**
  String get signInInvalidEmail;

  /// Sign in, Log in and Check your email: the line when Supabase is limiting sign-in (MvpEmailLimit).
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait a couple of minutes, then ask for a new link.'**
  String get signInTooManyTries;

  /// Sign in, Log in and Check your email: the main button while too many tries waits, counting down in minutes and seconds (MvpEmailLimit, “Try again in 1:54”).
  ///
  /// In en, this message translates to:
  /// **'Try again in {time}'**
  String signInTryAgainIn(String time);

  /// Sign in, Log in and Check your email: the problem toast when the email couldn't be sent, no connection included (Foundations states). Retry sends it again. No board draws it. Wording not yet approved.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send the link. Check your connection and try again.'**
  String get signInSendFailed;

  /// Sign in and Log in: the password field, for Apple's reviewer's address only (Sprint 4, decision 10). No board draws it. Wording not yet approved.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get signInPasswordLabel;

  /// Sign in and Log in: the main button once the password field shows, for Apple's reviewer only (decision 10). No board draws it. Wording not yet approved.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInWithPassword;

  /// Sign in and Log in: the password step's main button while it signs in (decision 10). No board draws it. Wording not yet approved.
  ///
  /// In en, this message translates to:
  /// **'Signing in'**
  String get signInSigningIn;

  /// Sign in and Log in: the error under a wrong password, for Apple's reviewer only (decision 10). No board draws it. Wording not yet approved.
  ///
  /// In en, this message translates to:
  /// **'That password isn’t right. Check it and try again.'**
  String get signInWrongPassword;

  /// Sign in and Log in: the problem toast when the reviewer's password sign-in couldn't reach the server (decision 10). Retry signs in again. No board draws it. Wording not yet approved.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t sign in. Check your connection and try again.'**
  String get signInPasswordFailed;

  /// Check your email: the heading (MvpCode).
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get codeTitle;

  /// Check your email: the line under the heading, the address in body-strong (MvpCode, MvpInviteCode).
  ///
  /// In en, this message translates to:
  /// **'We sent a link and a 6-digit code to {email}. Tap the link on this phone, or type the code.'**
  String codeNote(String email);

  /// Check your email: what a screen reader calls the code field (MvpCode's aria-label).
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get codeLabel;

  /// Check your email: the line under the code boxes (MvpCode).
  ///
  /// In en, this message translates to:
  /// **'Nothing yet? Check your spam folder.'**
  String get codeHelp;

  /// Check your email: after codeHelp on the same line while a new code can't be sent yet, counting down in minutes and seconds (MvpCode, “0:24”).
  ///
  /// In en, this message translates to:
  /// **'You can ask for a new one in {time}.'**
  String codeResendIn(String time);

  /// Check your email: the line beside the loader while a code takes a moment to check (Motion 4).
  ///
  /// In en, this message translates to:
  /// **'Checking the code'**
  String get codeChecking;

  /// Check your email: the line beside the tick once the code matches (Motion 4).
  ///
  /// In en, this message translates to:
  /// **'That’s the one. Signing you in.'**
  String get codeAccepted;

  /// Check your email: the error under a code that didn't match (MvpCodeWrong).
  ///
  /// In en, this message translates to:
  /// **'That code didn’t match. Check the email and try again.'**
  String get codeWrong;

  /// Check your email: the quiet button that goes back to the email (MvpCode).
  ///
  /// In en, this message translates to:
  /// **'Use a different email'**
  String get codeUseDifferentEmail;

  /// Check your email: the button that sends a fresh code (MvpCodeWrong, MvpCodeExpired), and on MvpCode once the countdown has run out.
  ///
  /// In en, this message translates to:
  /// **'Send a new code'**
  String get codeSendNew;

  /// Check your email: Send a new code while it sends. No board draws it. Wording not yet approved.
  ///
  /// In en, this message translates to:
  /// **'Sending a new code'**
  String get codeSendingNew;

  /// Check your email: the problem toast when the code couldn't be checked, no connection included (Foundations states). Retry checks the same code again. No board draws it. Wording not yet approved.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t check the code. Check your connection and try again.'**
  String get codeCheckFailed;

  /// Welcome: the problem toast when the sign-in email's link opens the app but has run out or was already used (decision 28). Retry opens Log in. No board draws it. Wording not yet approved.
  ///
  /// In en, this message translates to:
  /// **'That sign-in link has expired or was used. Retry to get a new one.'**
  String get signInLinkExpired;

  /// Welcome and Check your email: the problem toast when the sign-in email's link couldn't be checked, no connection included (decision 28). Retry tries the same link again. No board draws it. Wording not yet approved.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t sign in with the link. Check your connection and try again.'**
  String get signInLinkFailed;

  /// Check your email: the heading once the code has run out (MvpCodeExpired).
  ///
  /// In en, this message translates to:
  /// **'That code has expired'**
  String get codeExpiredTitle;

  /// Check your email: the line under the expired heading, the address in body-strong (MvpCodeExpired).
  ///
  /// In en, this message translates to:
  /// **'Links and codes only last a short while. We can send a fresh one to {email}.'**
  String codeExpiredNote(String email);

  /// Signed out unexpectedly: the heading, shown when a session lapsed (MvpSysSignedOut; Sprint 4, decision 6).
  ///
  /// In en, this message translates to:
  /// **'You’ve been signed out'**
  String get signedOutTitle;

  /// Signed out unexpectedly: the line under the heading (MvpSysSignedOut).
  ///
  /// In en, this message translates to:
  /// **'{appName} couldn’t keep you signed in on this phone. Your plans and balances are safe.'**
  String signedOutMessage(String appName);

  /// Signed out unexpectedly: the button; it goes to Welcome (MvpSysSignedOut; Sprint 4, decision 6).
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get signedOutSignInAgain;

  /// No connection: the heading, when the app starts offline with no plans saved on the phone (MvpSysOffline; Sprint 15).
  ///
  /// In en, this message translates to:
  /// **'No connection'**
  String get noConnectionTitle;

  /// No connection: the line under the heading; Try again is under it (MvpSysOffline).
  ///
  /// In en, this message translates to:
  /// **'{appName} can’t load your plans without the internet. Check your Wi-Fi or mobile data, then try again.'**
  String noConnectionMessage(String appName);

  /// Update required: the heading, when this version is older than the minimum the server asks for (MvpSysUpdate; Sprint 15).
  ///
  /// In en, this message translates to:
  /// **'{appName} needs an update'**
  String updateRequiredTitle(String appName);

  /// Update required: the line under the heading (MvpSysUpdate).
  ///
  /// In en, this message translates to:
  /// **'This version is too old to work with your group’s plans. Update to keep going. Nothing was lost.'**
  String get updateRequiredMessage;

  /// Update required: the button; it opens the app's page in the App Store or Google Play (MvpSysUpdate).
  ///
  /// In en, this message translates to:
  /// **'Update {appName}'**
  String updateRequiredButton(String appName);

  /// Update required: the problem toast when the phone couldn't open the app's store page (Sprint 15). The board has no toast; it is the button's failure state.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the store. Try again.'**
  String get updateRequiredOpenFailed;

  /// Create and Edit event: the Repeats row's label, under Time (MvpCreateRepeats). It opens the Repeats sheet.
  ///
  /// In en, this message translates to:
  /// **'Repeats'**
  String get eventFormRepeatsLabel;

  /// Repeats: the first tile's title, and the Repeats row's value for an event that doesn't repeat (MvpCreateRepeats, MvpEditCancel).
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get eventRepeatNever;

  /// Repeats: a tile's title, and the Repeats row's value (MvpCreateRepeats).
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get eventRepeatWeekly;

  /// Repeats: a tile's title, and the Repeats row's value (MvpCreateRepeats).
  ///
  /// In en, this message translates to:
  /// **'Every 2 weeks'**
  String get eventRepeatFortnightly;

  /// Repeats: a tile's title, and the Repeats row's value (MvpCreateRepeats).
  ///
  /// In en, this message translates to:
  /// **'Every month'**
  String get eventRepeatMonthly;

  /// Repeats: a tile's title, and the Repeats row's value (MvpCreateRepeats).
  ///
  /// In en, this message translates to:
  /// **'Every year'**
  String get eventRepeatYearly;

  /// Repeats: the last tile's title, which opens the Days, Weeks, Months switch and the Every stepper under the grid (MvpCreateRepeatsCustom).
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get eventRepeatCustom;

  /// Repeats: the Never tile's second line (MvpCreateRepeats).
  ///
  /// In en, this message translates to:
  /// **'Just this once'**
  String get eventRepeatNeverNote;

  /// Repeats: the Custom tile's second line until it is picked (MvpCreateRepeats).
  ///
  /// In en, this message translates to:
  /// **'Set your own'**
  String get eventRepeatCustomNote;

  /// Repeats: the Every week tile's second line, from the event's weekday, 1 Monday to 7 Sunday (MvpCreateRepeats: On Thursdays).
  ///
  /// In en, this message translates to:
  /// **'{weekday, select, 1{On Mondays} 2{On Tuesdays} 3{On Wednesdays} 4{On Thursdays} 5{On Fridays} 6{On Saturdays} other{On Sundays}}'**
  String eventRepeatWeeklyNote(String weekday);

  /// Repeats: the Every 2 weeks tile's second line, the event's weekday (MvpCreateRepeats: Every other Thursday).
  ///
  /// In en, this message translates to:
  /// **'Every other {day}'**
  String eventRepeatFortnightlyNote(DateTime day);

  /// Repeats: the Every month tile's second line, the event's weekday and which of the month's it is; a fifth one is the last, as the server repeats it (MvpCreateRepeats: First Thursday).
  ///
  /// In en, this message translates to:
  /// **'{nth, select, first{First {day}} second{Second {day}} third{Third {day}} fourth{Fourth {day}} other{Last {day}}}'**
  String eventRepeatMonthlyNote(String nth, DateTime day);

  /// Repeats: the Every year tile's second line, the event's date in the order of the phone's region (MvpCreateRepeats: On Dec 3).
  ///
  /// In en, this message translates to:
  /// **'On {day}'**
  String eventRepeatYearlyNote(DateTime day);

  /// Repeats: the Every week tile's second line. Shown while the form has no day yet, so the tile can't name one (a choice the boards don't cover).
  ///
  /// In en, this message translates to:
  /// **'Same day each week'**
  String get eventRepeatWeeklyNoDay;

  /// Repeats: the Every 2 weeks tile's second line. Shown while the form has no day yet, so the tile can't name one (a choice the boards don't cover).
  ///
  /// In en, this message translates to:
  /// **'Every other week'**
  String get eventRepeatFortnightlyNoDay;

  /// Repeats: the Every month tile's second line. Shown while the form has no day yet, so the tile can't name one (a choice the boards don't cover).
  ///
  /// In en, this message translates to:
  /// **'Once a month'**
  String get eventRepeatMonthlyNoDay;

  /// Repeats: the Every year tile's second line. Shown while the form has no day yet, so the tile can't name one (a choice the boards don't cover).
  ///
  /// In en, this message translates to:
  /// **'Once a year'**
  String get eventRepeatYearlyNoDay;

  /// Repeats: a Custom repeat in days, as the Custom tile's second line and the Repeats row's value (Motion 19).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Every day} other{Every {count} days}}'**
  String eventRepeatEveryDays(int count);

  /// Repeats: a Custom repeat in weeks, as the Custom tile's second line and the Repeats row's value (MvpCreateRepeatsCustom: Every 3 weeks).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Every week} other{Every {count} weeks}}'**
  String eventRepeatEveryWeeks(int count);

  /// Repeats: a Custom repeat in months, as the Custom tile's second line and the Repeats row's value (Motion 19).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Every month} other{Every {count} months}}'**
  String eventRepeatEveryMonths(int count);

  /// Repeats: the Repeats row's value for a repeat of more than one year, which only the server can make; the tiles offer every year only.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Every year} other{Every {count} years}}'**
  String eventRepeatEveryYears(int count);

  /// Repeats sheet: the title (MvpCreateRepeats).
  ///
  /// In en, this message translates to:
  /// **'Repeats'**
  String get eventRepeatsTitle;

  /// Repeats sheet: the line under the title (MvpCreateRepeats).
  ///
  /// In en, this message translates to:
  /// **'The next one is added after each event.'**
  String get eventRepeatsNote;

  /// Repeats sheet: what a screen reader calls the Days, Weeks, Months switch under Custom. No board words it.
  ///
  /// In en, this message translates to:
  /// **'Repeat in'**
  String get eventRepeatUnitLabel;

  /// Repeats sheet: the switch under Custom (MvpCreateRepeatsCustom).
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get eventRepeatDays;

  /// Repeats sheet: the switch under Custom (MvpCreateRepeatsCustom).
  ///
  /// In en, this message translates to:
  /// **'Weeks'**
  String get eventRepeatWeeks;

  /// Repeats sheet: the switch under Custom (MvpCreateRepeatsCustom).
  ///
  /// In en, this message translates to:
  /// **'Months'**
  String get eventRepeatMonths;

  /// Repeats sheet: the stepper's label under Custom (MvpCreateRepeatsCustom).
  ///
  /// In en, this message translates to:
  /// **'Every'**
  String get eventRepeatEvery;

  /// A stepper's minus button, for a screen reader (MvpCreateRepeatsCustom's aria-label).
  ///
  /// In en, this message translates to:
  /// **'One fewer'**
  String get stepperFewer;

  /// A stepper's plus button, for a screen reader (MvpCreateRepeatsCustom's aria-label).
  ///
  /// In en, this message translates to:
  /// **'One more'**
  String get stepperMore;

  /// The host's More menu, as its last, danger tile (MvpEventMenu), and the danger row at the bottom of Edit event (MvpEditCancel; Sprint 5, decision 9). Both ask first.
  ///
  /// In en, this message translates to:
  /// **'Cancel event'**
  String get eventCancel;

  /// Cancel event's confirmation sheet: the title, naming the event (MvpEditCancel: Cancel Friendsgiving?).
  ///
  /// In en, this message translates to:
  /// **'Cancel {title}?'**
  String eventCancelTitle(String title);

  /// Cancel event's confirmation sheet: the line under the title (MvpEditCancel). Pushes put the first sentence back (Sprint 6), the chat its part of the middle one (Sprint 9: cancelling deletes the messages) and the bring list the rest (Sprint 12: a cancelled event's list is gone).
  ///
  /// In en, this message translates to:
  /// **'Everyone who was invited will be told. The chat and the bring list go with it. This can’t be undone.'**
  String get eventCancelBody;

  /// Cancel event's confirmation sheet: the danger button (MvpEditCancel).
  ///
  /// In en, this message translates to:
  /// **'Cancel event'**
  String get eventCancelConfirm;

  /// Cancel event's confirmation sheet: the ghost button under it, which closes the sheet (MvpEditCancel).
  ///
  /// In en, this message translates to:
  /// **'Keep event'**
  String get eventCancelKeep;

  /// The toast after an event is cancelled, on its page (MvpEventCancelled: Friendsgiving cancelled).
  ///
  /// In en, this message translates to:
  /// **'{title} cancelled'**
  String eventCancelDone(String title);

  /// The problem toast when cancelling didn't get through; Retry sends it again. No board words it.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t cancel this event. Check your connection and try again.'**
  String get eventCancelFailed;

  /// The problem toast when the server refused a cancel because its Secret Santa names are drawn (RD009; Sprint 5, decision 3); Retry reads the event again. No board words it.
  ///
  /// In en, this message translates to:
  /// **'Names are drawn, so this event can’t be cancelled.'**
  String get eventCancelDrawn;

  /// The problem toast when the server refused a cancel from someone who isn't the host; Retry reads the event again. No board words it.
  ///
  /// In en, this message translates to:
  /// **'Only the person who made this event can cancel it.'**
  String get eventCancelOnlyHost;

  /// Edit event: the problem toast when a save was refused because the event was cancelled meanwhile (RD015); Retry reads the event again. No board words it.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your changes. This event was cancelled.'**
  String get eventFormCancelledRefused;

  /// Edit event: the problem toast when a save turning Secret Santa off was refused because names are drawn (RD009). No board words it.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your changes. Names are drawn, so Secret Santa stays on.'**
  String get eventFormDrawnRefused;

  /// The chip on a cancelled event's card, on the Events tab (MvpEvents).
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get eventChipCancelled;

  /// A cancelled event's card: the line under its struck-through title, the host's first name (MvpEvents: Cancelled by Sam).
  ///
  /// In en, this message translates to:
  /// **'Cancelled by {name}'**
  String eventCardCancelledBy(String name);

  /// A cancelled event's card, for its host. MvpEvents draws a friend's (Cancelled by Sam); this follows the event page's You're hosting.
  ///
  /// In en, this message translates to:
  /// **'Cancelled by you'**
  String get eventCardCancelledByYou;

  /// A cancelled event's card once its host has left the group and can't be named.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get eventCardCancelledNoHost;

  /// Event page, cancelled: the banner's line, the host's first name (MvpEventCancelled: Jordan cancelled this event). The line under it is eventCancelledTold.
  ///
  /// In en, this message translates to:
  /// **'{name} cancelled this event'**
  String eventCancelledBanner(String name);

  /// Event page, cancelled: the banner's line for its host. The board draws a friend's.
  ///
  /// In en, this message translates to:
  /// **'You cancelled this event'**
  String get eventCancelledBannerYou;

  /// Event page, cancelled: the banner's line once its host has left the group and can't be named.
  ///
  /// In en, this message translates to:
  /// **'This event was cancelled'**
  String get eventCancelledBannerNoHost;

  /// Event page, cancelled: the banner's second line, under who cancelled it (MvpEventCancelled). Held back until pushes told them (Sprint 5, decision 5); back in Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'Everyone who replied has been told.'**
  String get eventCancelledTold;

  /// Event page, cancelled: Who's coming's title (MvpEventCancelled).
  ///
  /// In en, this message translates to:
  /// **'Who was coming'**
  String get eventWhoWasComing;

  /// Event page: the guests row under your RSVP, shown while you're going (MvpEvent).
  ///
  /// In en, this message translates to:
  /// **'Bringing anyone?'**
  String get eventBringingAnyone;

  /// Event page: the guests row's line with no guests (MvpEvent).
  ///
  /// In en, this message translates to:
  /// **'Just you for now.'**
  String get eventBringingJustYou;

  /// Event page: the guests row's line with guests (MvpEvent).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You and 1 guest.} other{You and {count} guests.}}'**
  String eventBringingGuests(int count);

  /// Event page: the number between the guests row's buttons, "0" or "+2" (MvpEvent).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{0} other{+{count}}}'**
  String eventBringingValue(int count);

  /// Event page: what a screen reader hears as the guests row's value.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No guests} =1{1 guest} other{{count} guests}}'**
  String eventBringingSpoken(int count);

  /// Event page: the guests row's minus button, for a screen reader (MvpEvent).
  ///
  /// In en, this message translates to:
  /// **'One fewer guest'**
  String get eventBringingFewer;

  /// Event page: the guests row's plus button, for a screen reader (MvpEvent).
  ///
  /// In en, this message translates to:
  /// **'One more guest'**
  String get eventBringingMore;

  /// Event page: the problem toast when a change to your guests doesn't save. The number goes back; Retry sends it again. No board words it.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your guests. Check your connection and try again.'**
  String get eventBringingFailed;

  /// Event page: Who's coming's link to the guest list (MvpEvent).
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get eventSeeAll;

  /// Event page: the link at the end of the place line, which opens the maps chooser (MvpEvent).
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get eventDirections;

  /// Event page: what a screen reader hears after the place line and after Directions: tapping either offers the maps apps.
  ///
  /// In en, this message translates to:
  /// **'Opens a maps app'**
  String get eventAddressHint;

  /// Event page: the toast after Copy address, or after a long press on the address.
  ///
  /// In en, this message translates to:
  /// **'Address copied'**
  String get eventAddressCopied;

  /// iPhone's maps chooser: the choice that copies the address (decision 7).
  ///
  /// In en, this message translates to:
  /// **'Copy address'**
  String get eventMapsCopyAddress;

  /// iPhone's maps chooser: the button that closes it.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get eventMapsCancel;

  /// iPhone's maps chooser: Apple's maps app, by its own name.
  ///
  /// In en, this message translates to:
  /// **'Apple Maps'**
  String get eventMapsAppleMaps;

  /// iPhone's maps chooser: Google's maps app, by its own name.
  ///
  /// In en, this message translates to:
  /// **'Google Maps'**
  String get eventMapsGoogleMaps;

  /// iPhone's maps chooser: Waze, by its own name.
  ///
  /// In en, this message translates to:
  /// **'Waze'**
  String get eventMapsWaze;

  /// Event page: the toast when no maps app opened the address, as on an Android phone with none. The address is put on the clipboard instead.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open a maps app, so the address is copied.'**
  String get eventMapsFailed;

  /// The event's More menu: copies the group's invite link, as an event has none of its own (MvpEventMenu; Sprint 13).
  ///
  /// In en, this message translates to:
  /// **'Copy invite link'**
  String get eventMenuCopyInviteLink;

  /// The event's More menu: the toast once Copy invite link has put the group's link on the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Invite link copied'**
  String get eventMenuCopyInviteLinkCopied;

  /// The event's More menu: the problem toast when the group's invite can't be loaded; its Retry tries again.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t get the invite link. Check your connection and try again.'**
  String get eventMenuCopyInviteLinkFailed;

  /// The event's More menu: opens the phone's own add-event screen, filled in (MvpEventMenu; decision 10).
  ///
  /// In en, this message translates to:
  /// **'Add to calendar'**
  String get eventMenuAddToCalendar;

  /// The toast when the phone's add-event screen didn't open, or calendar access is off.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open your calendar.'**
  String get eventCalendarFailed;

  /// The location sent to the phone's calendar: the place's name, then its address.
  ///
  /// In en, this message translates to:
  /// **'{place}, {address}'**
  String eventCalendarPlace(String place, String address);

  /// A member's More menu: the line under the event's title. No board draws a member's menu; it follows MvpEventMenu's.
  ///
  /// In en, this message translates to:
  /// **'{day} · Hosted by {name}'**
  String eventMenuSubtitleHostedBy(DateTime day, String name);

  /// A member's More menu once the host has left the group: the day alone.
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String eventMenuSubtitleDay(DateTime day);

  /// Guest list: the title (MvpGuests).
  ///
  /// In en, this message translates to:
  /// **'Who’s coming'**
  String get guestsTitle;

  /// Guest list: the counts under the title when someone brings guests (MvpGuests). Going counts the guests.
  ///
  /// In en, this message translates to:
  /// **'{going} going, {guests, plural, =1{1 of them a guest} other{{guests} of them guests}} · {maybe} maybe · {noReply} no reply'**
  String guestsCountsWithGuests(int going, int guests, int maybe, int noReply);

  /// Guest list: the first section's heading, shown in capitals (MvpGuests).
  ///
  /// In en, this message translates to:
  /// **'No reply yet · {count}'**
  String guestsNoReplySection(int count);

  /// Guest list: the Going section's heading, shown in capitals. The count includes guests (MvpGuests).
  ///
  /// In en, this message translates to:
  /// **'Going · {count}'**
  String guestsGoingSection(int count);

  /// Guest list: the Maybe section's heading, shown in capitals (MvpGuests).
  ///
  /// In en, this message translates to:
  /// **'Maybe · {count}'**
  String guestsMaybeSection(int count);

  /// Guest list: the Can't go section's heading, shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Can’t go · {count}'**
  String guestsCantGoSection(int count);

  /// Guest list: your own row's name (MvpGuests).
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get guestsYou;

  /// Guest list: the line under the host's name (MvpGuests).
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get guestsHost;

  /// Guest list: the line under someone going with guests (MvpGuests).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{+1 guest} other{+{count} guests}}'**
  String guestsBringing(int count);

  /// Guest list: two parts of a row's line together, such as Host and +1 guest.
  ///
  /// In en, this message translates to:
  /// **'{first} · {second}'**
  String guestsLineTwo(String first, String second);

  /// Guest list: under someone with no reply yet (MvpGuests). Counted in days on this phone's calendar from when the event was made, or from when they joined if that was later.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Invited today} =1{Invited yesterday} other{Invited {days} days ago}}'**
  String guestsInvited(int days);

  /// Guest list: what a screen reader says once while the skeleton shows.
  ///
  /// In en, this message translates to:
  /// **'Loading who’s coming'**
  String get guestsLoadingLabel;

  /// The small Nudge button, the host's, on a row of someone who hasn't answered: the guest list's No reply yet (MvpGuests) and Secret Santa host setup's Who's in (MvpSantaHost). Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'Nudge'**
  String get nudgeButton;

  /// The Nudge button once sent, quiet and disabled for a day (Motion 12 · Nudge: the button settles into “Nudged”). No screen board draws it on a row; MvpOwedNudged draws Money's as “Nudged today”. Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'Nudged'**
  String get nudgeButtonNudged;

  /// What a screen reader hears for the Nudge button on someone's row. Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'Nudge {name}'**
  String nudgeButtonLabel(String name);

  /// What a screen reader hears for the Nudge button once sent. Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'You nudged {name}'**
  String nudgeButtonNudgedLabel(String name);

  /// The problem toast when a nudge didn't get through; Retry sends it again. No board words it. Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t nudge {name}. Check your connection and try again.'**
  String nudgeFailed(String name);

  /// The toast when the server refused a nudge because this person had one about this in the last 24 hours (RD016): the button shows Nudged. No board words it; Motion 12 · Nudge says “You can nudge again tomorrow”. Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'{name} already got a nudge today'**
  String nudgeTooSoon(String name);

  /// The toast when the server refused a nudge because there was nothing to nudge about (RD017): they answered meanwhile. The list is read again. No board words it. Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'{name} just answered, so there’s no need to nudge'**
  String nudgeAnswered(String name);

  /// The problem toast when the server refused a nudge because the event was cancelled meanwhile (RD015); Retry reads it again. No board words it. Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t nudge {name}. This event was cancelled.'**
  String nudgeCancelled(String name);

  /// Secret Santa host setup: the problem toast when the server refused a nudge because names were drawn meanwhile (RD009); Retry reads the Secret Santa again. No board words it. Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t nudge {name}. Names are already drawn.'**
  String nudgeDrawn(String name);

  /// The problem toast when the server refused a nudge for any other reason: the event is gone, you aren't its host or in its group, or Secret Santa was switched off (RD007, RD012, 42501); Retry reads it again. No board words it. Sprint 6.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t nudge {name}. Something changed since this loaded.'**
  String nudgeOutOfDate(String name);

  /// Notifications: the host nudged you about an event with one push covering several things (event_nudge, nudges-1): to answer and pay, to pay, or to bring something. No board draws it; in the voice of inboxRsvpNudge. An answer-only nudge reads inboxRsvpNudge.
  ///
  /// In en, this message translates to:
  /// **'{name} nudged you about {title}, {when}.'**
  String inboxEventNudge(String name, String title, String when);

  /// Notifications: Rounds nudged you by itself, for the host (an automatic event_nudge, nudges-1). It names nobody, as its push does (V2NudgePush). No board draws the row.
  ///
  /// In en, this message translates to:
  /// **'A reminder about {title}, {when}.'**
  String inboxEventNudgeAuto(String title, String when);

  /// Event page, as the host: the button in Who’s coming that opens Who hasn’t (V2NudgeEvent, nudges-1). {count} is how many people the event is waiting on, someone on two lists counted once.
  ///
  /// In en, this message translates to:
  /// **'Waiting on {count}'**
  String waitingButton(int count);

  /// Who hasn’t: the large title (V2NudgeWho, nudges-1).
  ///
  /// In en, this message translates to:
  /// **'Still waiting on'**
  String get waitingTitle;

  /// Who hasn’t: under the title (V2NudgeWho), how many people the lists hold, someone on two counted once.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person. One push each, even for someone on two lists.} other{{count} people. One push each, even for someone on two lists.}}'**
  String waitingCount(int count);

  /// Who hasn’t: under the title when nobody is waiting any more, as after everyone answered while it was open. No board draws it (nudges-1).
  ///
  /// In en, this message translates to:
  /// **'Nobody right now. Everyone has answered, paid and claimed something.'**
  String get waitingNobody;

  /// Who hasn’t: the heading over those who haven’t answered (V2NudgeWho), with how many.
  ///
  /// In en, this message translates to:
  /// **'No answer yet · {count}'**
  String waitingAnswerSection(int count);

  /// Who hasn’t: the heading over those who owe on the event’s costs (V2NudgeWho), with how many.
  ///
  /// In en, this message translates to:
  /// **'Haven’t paid · {count}'**
  String waitingPaySection(int count);

  /// Who hasn’t: the heading over those going who have claimed nothing on the bring list (V2NudgeWho), with how many.
  ///
  /// In en, this message translates to:
  /// **'Bringing nothing yet · {count}'**
  String waitingBringSection(int count);

  /// Who hasn’t: under someone with no answer yet (V2NudgeWho, "Asked 5 days ago"). Counted in days on this phone’s calendar since they were last asked: the event made, them joining, or their last nudge.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Asked today} =1{Asked yesterday} other{Asked {days} days ago}}'**
  String waitingAsked(int days);

  /// Who hasn’t: under someone bringing nothing yet (V2NudgeWho).
  ///
  /// In en, this message translates to:
  /// **'Nothing claimed'**
  String get waitingNothingClaimed;

  /// Who hasn’t: what a screen reader hears for one tile, the name and the line under it.
  ///
  /// In en, this message translates to:
  /// **'{name}, {line}'**
  String waitingTileLabel(String name, String line);

  /// Who hasn’t: what a screen reader says once while the skeleton shows.
  ///
  /// In en, this message translates to:
  /// **'Loading who hasn’t answered'**
  String get waitingLoadingLabel;

  /// Who hasn’t: the button that nudges everyone on the lists, one push each (V2NudgeWho, nudges-1).
  ///
  /// In en, this message translates to:
  /// **'Nudge all {count}'**
  String nudgeAllButton(int count);

  /// Who hasn’t: Nudge all while it sends.
  ///
  /// In en, this message translates to:
  /// **'Nudging everyone'**
  String get nudgeAllSending;

  /// Who hasn’t: Nudge all once pressed, until 24 hours have passed (V2NudgeSent, Motion 32).
  ///
  /// In en, this message translates to:
  /// **'Nudged today'**
  String get nudgeAllDone;

  /// Who hasn’t: under Nudged today (V2NudgeSent: "4 people got one push each. You can nudge again tomorrow."). {count} is how many were nudged; 0 when that can’t be told.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{You can nudge again tomorrow.} =1{1 person got one push. You can nudge again tomorrow.} other{{count} people got one push each. You can nudge again tomorrow.}}'**
  String nudgeAllDoneLine(int count);

  /// Who hasn’t: the toast when Nudge all is refused because the host pressed it in the last 24 hours, as from an event card in the chat (nudges-1, Done when 3).
  ///
  /// In en, this message translates to:
  /// **'You nudged everyone today. You can nudge again tomorrow.'**
  String get nudgeAllTooSoon;

  /// Who hasn’t: the toast when Nudge all finds nobody waiting any more.
  ///
  /// In en, this message translates to:
  /// **'Nobody to nudge now. Everyone’s caught up.'**
  String get nudgeAllNobody;

  /// Who hasn’t: the problem toast when Nudge all didn’t reach the server; its Retry sends it again.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t nudge everyone. Check your connection and try again.'**
  String get nudgeAllFailed;

  /// Who hasn’t: the problem toast when the server refused Nudge all for another reason; its Retry reads the lists again.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t nudge everyone. Something changed since this loaded.'**
  String get nudgeAllOutOfDate;

  /// Events tab: what a screen reader calls the Upcoming | Past switch (MvpEvents' aria-label).
  ///
  /// In en, this message translates to:
  /// **'Which events'**
  String get eventsViewLabel;

  /// Events tab: the switch's option for the events still to come (MvpEvents).
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get eventsViewUpcoming;

  /// Events tab: the switch's option for the events whose day is over (MvpEventsPast).
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get eventsViewPast;

  /// Events tab, Past: a past event's line under its title, everyone who said Going with the guests they brought (MvpEventsPast: 8 went). Left out when nobody went. Also what a screen reader says for Who came's faces.
  ///
  /// In en, this message translates to:
  /// **'{count} went'**
  String eventsPastWent(int count);

  /// Events tab, Past, with no event over yet: the empty state's heading. No board draws it (EmptyState README: a past-events list with no past drops the button and says when something will show up).
  ///
  /// In en, this message translates to:
  /// **'Nothing past yet'**
  String get eventsPastEmptyTitle;

  /// Events tab, Past, with no event over yet: the empty state's line, saying when something will show up.
  ///
  /// In en, this message translates to:
  /// **'Events show up here once their day is over.'**
  String get eventsPastEmptyMessage;

  /// Past event: the chip over the title (MvpEventPast).
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get pastEventChip;

  /// Past event: the line under the title, the event's day on this phone's calendar and its place (MvpEventPast: Sat, Oct 17 · Sam’s backyard), in the phone's region's order.
  ///
  /// In en, this message translates to:
  /// **'{day} · {place}'**
  String pastEventDayAndPlace(DateTime day, String place);

  /// Past event: the same line for an event in an earlier year, with its year, so it can't be taken for this year's.
  ///
  /// In en, this message translates to:
  /// **'{day} · {place}'**
  String pastEventDayAndPlaceOfYear(DateTime day, String place);

  /// Past event: the line under the title for an event in an earlier year with no place.
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String pastEventDayOfYear(DateTime day);

  /// Past event: the number on the went stat (MvpEventPast: 8), everyone who said Going with their guests.
  ///
  /// In en, this message translates to:
  /// **'{count}'**
  String pastEventWentCount(int count);

  /// Past event: the word under the went stat's number (MvpEventPast).
  ///
  /// In en, this message translates to:
  /// **'went'**
  String get pastEventWent;

  /// Past event: the heading of the card with the faces and names of everyone who went (MvpEventPast).
  ///
  /// In en, this message translates to:
  /// **'Who came'**
  String get pastEventWhoCame;

  /// Past event, Who came: one person went.
  ///
  /// In en, this message translates to:
  /// **'{first}'**
  String pastEventCameOne(String first);

  /// Past event, Who came: two people went.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}'**
  String pastEventCameTwo(String first, String second);

  /// Past event, Who came: three people went.
  ///
  /// In en, this message translates to:
  /// **'{first}, {second} and {third}'**
  String pastEventCameThree(String first, String second, String third);

  /// Past event, Who came: four people went.
  ///
  /// In en, this message translates to:
  /// **'{first}, {second}, {third} and {fourth}'**
  String pastEventCameFour(
    String first,
    String second,
    String third,
    String fourth,
  );

  /// Past event, Who came: one person named and the rest counted, guests included.
  ///
  /// In en, this message translates to:
  /// **'{first} and {count} more'**
  String pastEventCameOneMore(String first, int count);

  /// Past event, Who came: two people named and the rest counted, guests included.
  ///
  /// In en, this message translates to:
  /// **'{first}, {second} and {count} more'**
  String pastEventCameTwoMore(String first, String second, int count);

  /// Past event, Who came: three people named and the rest counted, guests included.
  ///
  /// In en, this message translates to:
  /// **'{first}, {second}, {third} and {count} more'**
  String pastEventCameThreeMore(
    String first,
    String second,
    String third,
    int count,
  );

  /// Past event, Who came: four named and the rest counted, guests included (MvpEventPast: You, Sam, Jordan, Priya and 4 more).
  ///
  /// In en, this message translates to:
  /// **'{first}, {second}, {third}, {fourth} and {count} more'**
  String pastEventCameFourMore(
    String first,
    String second,
    String third,
    String fourth,
    int count,
  );

  /// Past event, Who came: 1 named, everyone who went is named, and the rest are guests they brought (Sprint 5, no board).
  ///
  /// In en, this message translates to:
  /// **'{first} and {count, plural, =1{1 guest} other{{count} guests}}'**
  String pastEventCameOneGuests(String first, int count);

  /// Past event, Who came: 2 named, everyone who went is named, and the rest are guests they brought (Sprint 5, no board).
  ///
  /// In en, this message translates to:
  /// **'{first}, {second} and {count, plural, =1{1 guest} other{{count} guests}}'**
  String pastEventCameTwoGuests(String first, String second, int count);

  /// Past event, Who came: 3 named, everyone who went is named, and the rest are guests they brought (Sprint 5, no board).
  ///
  /// In en, this message translates to:
  /// **'{first}, {second}, {third} and {count, plural, =1{1 guest} other{{count} guests}}'**
  String pastEventCameThreeGuests(
    String first,
    String second,
    String third,
    int count,
  );

  /// Past event, Who came: 4 named, everyone who went is named, and the rest are guests they brought (Sprint 5, no board).
  ///
  /// In en, this message translates to:
  /// **'{first}, {second}, {third}, {fourth} and {count, plural, =1{1 guest} other{{count} guests}}'**
  String pastEventCameFourGuests(
    String first,
    String second,
    String third,
    String fourth,
    int count,
  );

  /// Past event, Who came, when nobody had said Going. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'Nobody said they were going.'**
  String get pastEventNobodyCame;

  /// Past event: the button that opens Create event filled in from this one, but for its day and time (MvpEventPast; Sprint 5, decision 11).
  ///
  /// In en, this message translates to:
  /// **'Do it again'**
  String get pastEventDoItAgain;

  /// Past event: the note under the stats once the chat has been cleared (MvpEventPast: The chat was cleared on Oct 24, 7 days after the event. Here’s what’s kept.). day is the event's day on this phone's calendar plus days, as the board counts it; days is app_config's chat_keep_days. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'The chat was cleared on {day}, {days, plural, =1{1 day} other{{days} days}} after the event. Here’s what’s kept.'**
  String pastEventChatCleared(DateTime day, int days);

  /// Past event: the same note for a chat cleared in an earlier year, with its year, as pastEventDayAndPlaceOfYear has it. No board draws it. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'The chat was cleared on {day}, {days, plural, =1{1 day} other{{days} days}} after the event. Here’s what’s kept.'**
  String pastEventChatClearedOfYear(DateTime day, int days);

  /// Home: the heading over the events after Up next (MvpHome).
  ///
  /// In en, this message translates to:
  /// **'Coming up'**
  String get homeComingUp;

  /// Home: Coming up's link to the Events tab (MvpHome).
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get homeSeeAll;

  /// Home: the third RSVP choice inside an event card, shortened to fit the card (MvpHome, Motion 5). Its chip once answered reads Can’t go.
  ///
  /// In en, this message translates to:
  /// **'Can’t'**
  String get homeRsvpCant;

  /// Home: what a screen reader says for your answer's chip on an event card, which opens the three choices again (MvpHome's aria-label).
  ///
  /// In en, this message translates to:
  /// **'Change your RSVP'**
  String get homeChangeRsvp;

  /// Push, a new event in your group. The push's title: the event's title, as the bell's row names it (MvpInbox). Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushEventNewTitle(String title);

  /// Push, a new event in your group: who made it and when it is, like the bell's row (MvpInbox: “Marcus invited you to Holiday party, Sat, Dec 12.”). {when} is the event's start on the phone's own clock, 12-hour (Sat, Dec 12 · 7 PM), or its day alone for an event with no time. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{name} invited you. {when}.'**
  String pushEventNewBody(String name, String when);

  /// Push, an event you replied to moved. The push's title: the event's title, as the bell's row names it (MvpInbox). Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushEventChangedTimeTitle(String title);

  /// Push, an event you replied to moved: who moved it and its new start (MvpInbox: “Jordan moved Friendsgiving to 5 PM.”). {when} is the event's start on the phone's own clock, 12-hour (Sat, Dec 12 · 7 PM), or its day alone for an event with no time. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{name} moved it to {when}.'**
  String pushEventChangedTimeBody(String name, String when);

  /// Push, an event you replied to changed place. The push's title: the event's title, as the bell's row names it (MvpInbox). Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushEventChangedPlaceTitle(String title);

  /// Push, an event you replied to changed place, its time the same: who changed it, and when the event is. No board draws it. {when} is the event's start on the phone's own clock, 12-hour (Sat, Dec 12 · 7 PM), or its day alone for an event with no time. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{name} changed the place. {when}.'**
  String pushEventChangedPlaceBody(String name, String when);

  /// Push, an event you replied to moved and changed place in one edit. The push's title: the event's title, as the bell's row names it (MvpInbox). Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushEventChangedTimeAndPlaceTitle(String title);

  /// Push, an event you replied to moved and changed place in one edit: who did it and its new start. No board draws it. {when} is the event's start on the phone's own clock, 12-hour (Sat, Dec 12 · 7 PM), or its day alone for an event with no time. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{name} moved it to {when} and changed the place.'**
  String pushEventChangedTimeAndPlaceBody(String name, String when);

  /// Push, an event you replied to was cancelled. The push's title: the event's title, as the bell's row names it (MvpInbox). Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushEventCancelledTitle(String title);

  /// Push, an event you replied to was cancelled: who cancelled it. No board draws it. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{name} cancelled it.'**
  String pushEventCancelledBody(String name);

  /// Push, the host nudged you to reply, from the guest list. The push's title: the event's title, as the bell's row names it (MvpInbox). Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushRsvpNudgeTitle(String title);

  /// Push, the host nudged you to reply, from the guest list: who nudged you and when the event is, in the voice of the bell's rows (MvpInbox: “Jordan nudged you about $18 for Cabin weekend.”). {when} is the event's start on the phone's own clock, 12-hour (Sat, Dec 12 · 7 PM), or its day alone for an event with no time. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{name} nudged you to reply. {when}.'**
  String pushRsvpNudgeBody(String name, String when);

  /// Push, the host nudged you to answer their Secret Santa. The push's title: the event's title, as the bell's row names it (MvpInbox). Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushSantaNudgeTitle(String title);

  /// Push, the host nudged you from Secret Santa's host setup to answer I’m in or Not this year. The question is santaAskTitle's. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{name} nudged you about Secret Santa. Are you in?'**
  String pushSantaNudgeBody(String name);

  /// Push, names are drawn for a Secret Santa you’re in. The push's title: the event's title, as the bell's row names it (MvpInbox). Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushSantaDrawnTitle(String title);

  /// Push, names are drawn for a Secret Santa you’re in. Never says who drew whom; tapping it opens the Secret Santa. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'Names are drawn for Secret Santa. See who you got.'**
  String get pushSantaDrawnBody;

  /// Push, the reminder a week before an event. The push's title: the event's title, as the bell's row names it (MvpInbox). Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushReminderWeekTitle(String title);

  /// Push, the reminder a week before an event (MvpNotify: “A week, a day and 2 hours ahead.”). {when} is the event's start on the phone's own clock, 12-hour (Sat, Dec 12 · 7 PM), or its day alone for an event with no time. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'A week to go. {when}.'**
  String pushReminderWeekBody(String when);

  /// Push, the reminder a day before an event. The push's title: the event's title, as the bell's row names it (MvpInbox). Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushReminderDayTitle(String title);

  /// Push, the reminder a day before an event; for a day with no time it comes at 9 AM in the event's zone the day before. {when} is the event's start on the phone's own clock, 12-hour (Sat, Dec 12 · 7 PM), or its day alone for an event with no time. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'It’s tomorrow. {when}.'**
  String pushReminderDayBody(String when);

  /// Push, the reminder 2 hours before an event with a time. The push's title: the event's title, as the bell's row names it (MvpInbox). Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushReminderHoursTitle(String title);

  /// Push, the reminder 2 hours before an event with a time. A day with no time doesn't get it. {when} is the event's start on the phone's own clock, 12-hour (Sat, Dec 12 · 7 PM), or its day alone for an event with no time. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'Starts in 2 hours. {when}.'**
  String pushReminderHoursBody(String when);

  /// Push, a friend sent a date poll to the group (Sprint 7). The push's title: the event's title, as the bell's row names it (MvpInbox). Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushPollNewTitle(String title);

  /// Push, a friend sent a date poll to the group: who sent it, in the bell's words (MvpInbox: “Sam wants to find a date for Game night.”), then the Vote screen's question (MvpPoll). A poll has no day yet, so no {when}. Tapping it opens the event page. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to find a date. Which days work for you?'**
  String pushPollNewBody(String name);

  /// Push, the host nudged you to vote on their date poll (Sprint 7). The push's title: the event's title, as the bell's row names it (MvpInbox). Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushPollNudgeTitle(String title);

  /// Push, the host nudged you from their poll's page to vote, as you haven't answered any day: who nudged you, in the voice of pushRsvpNudgeBody, then the Vote screen's question (MvpPoll). No board draws it. Tapping it opens the event page. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{name} nudged you to vote. Which days work for you?'**
  String pushPollNudgeBody(String name);

  /// Push, the host picked the day for a date poll (Sprint 7). The push's title: the event's title, as the bell's row names it (MvpInbox). Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushPollPickedTitle(String title);

  /// Push, the host picked the day for a date poll, which is now an event: who set it and the day (MvpPollPick: “Set the date”, “Everyone is told the day.”). {when} is the picked start on the phone's own clock, 12-hour (Sat, Dec 5 · 7 PM), or its day alone for a poll with no time. Tapping it opens the event page. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{name} set the date. {when}.'**
  String pushPollPickedBody(String name, String when);

  /// Allow notifications: the title-1 heading (MvpNotify; Sprint 6).
  ///
  /// In en, this message translates to:
  /// **'Stay in the loop'**
  String get notifyTitle;

  /// Allow notifications: the line under the heading (MvpNotify; Sprint 6). Settings' switches come in Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications and {appName} tells you when something needs you. You choose which ones in Settings.'**
  String notifyNote(String appName);

  /// Allow notifications: the first row's title (MvpNotify; Sprint 6).
  ///
  /// In en, this message translates to:
  /// **'Reminders before plans'**
  String get notifyRemindersTitle;

  /// Allow notifications: the line under Reminders before plans (MvpNotify; Sprint 6).
  ///
  /// In en, this message translates to:
  /// **'A week, a day and 2 hours ahead.'**
  String get notifyRemindersNote;

  /// Allow notifications: the second row's title (MvpNotify; Sprint 6).
  ///
  /// In en, this message translates to:
  /// **'Answers and changes'**
  String get notifyAnswersTitle;

  /// Allow notifications: the line under Answers and changes (MvpNotify; Sprint 6).
  ///
  /// In en, this message translates to:
  /// **'When someone RSVPs or a plan moves.'**
  String get notifyAnswersNote;

  /// Allow notifications: the third row's title (MvpNotify; Sprint 6). Birthday pushes come in Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Birthdays'**
  String get notifyBirthdaysTitle;

  /// Allow notifications: the line under Birthdays (MvpNotify; Sprint 6).
  ///
  /// In en, this message translates to:
  /// **'A heads-up before a friend’s big day.'**
  String get notifyBirthdaysNote;

  /// Allow notifications: the fourth row's title (MvpNotify; Sprint 6). Money pushes come in Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'Paybacks'**
  String get notifyPaybacksTitle;

  /// Allow notifications: the line under Paybacks (MvpNotify; Sprint 6).
  ///
  /// In en, this message translates to:
  /// **'A nudge when you owe or get paid.'**
  String get notifyPaybacksNote;

  /// Allow notifications: the main button, which shows the phone's own prompt (MvpNotify; Sprint 6).
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications'**
  String get notifyTurnOn;

  /// Allow notifications: the quiet button under Turn on notifications, which goes to Home without the phone's prompt (MvpNotify; set 1's build notes; Sprint 6).
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notifyNotNow;

  /// The in-app push banner: when the push came, at its end (Motion 9, the banner's "now"; Sprint 6).
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get inAppBannerNow;

  /// The New event sheet, from the + on Home and the Events tab: its title (MvpNew; Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'New event'**
  String get newEventSheetTitle;

  /// The New event sheet: the line under its title (MvpNew; Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'Two ways to get it going.'**
  String get newEventSheetSubtitle;

  /// The New event sheet: the first tile's title, which opens Create event (MvpNew; Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'Set a date'**
  String get newEventSheetSetADate;

  /// The New event sheet: the line under Set a date (MvpNew; Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'You pick the day. Friends say if they can make it.'**
  String get newEventSheetSetADateNote;

  /// The New event sheet: the second tile's title, which opens Start a poll (MvpNew; Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'Poll the group'**
  String get newEventSheetPoll;

  /// The New event sheet: the line under Poll the group (MvpNew; Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'Offer a few days. Friends vote, then you pick.'**
  String get newEventSheetPollNote;

  /// Start a poll: the title in the top bar, beside Cancel (MvpPollNew; Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'Find a date'**
  String get pollFormTitle;

  /// Start a poll: the heading over the strip of days, shown in capitals (MvpPollNew; Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'Days to offer'**
  String get pollFormDaysHeading;

  /// Start a poll: the weekday on an offered day's tile, cut to three letters and shown in capitals: FRI (MvpPollNew; Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String pollFormTileWeekday(DateTime day);

  /// Start a poll: the month under an offered day's tile: Dec (MvpPollNew; Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String pollFormTileMonth(DateTime day);

  /// Start a poll: what a screen reader says for an offered day's tile, in the order of the phone’s region: Friday, December 4 (MvpPollNew's aria-label on its remove badge; Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String pollFormDay(DateTime day);

  /// Start a poll: what a screen reader says for the remove badge on an offered day's tile (MvpPollNew's aria-label; Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'Remove {day}'**
  String pollFormRemoveDay(DateTime day);

  /// Start a poll: what a screen reader says for the Add tile, which opens the phone's own date picker (MvpPollNew's aria-label; Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'Add a day'**
  String get pollFormAddDay;

  /// Start a poll: the word under the Add tile (MvpPollNew; Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get pollFormAdd;

  /// Start a poll: the line under the Time row's title (MvpPollNew; Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'The same for every day.'**
  String get pollFormTimeNote;

  /// Start a poll: the main button, naming the group (MvpPollNew; Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'Send poll to {groupName}'**
  String pollFormSendTo(String groupName);

  /// Start a poll: the main button while the group's name isn't known yet. Not on a board (Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'Send poll'**
  String get pollFormSend;

  /// Start a poll: the line under the main button once it can be pressed (MvpPollNew; Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'Friends vote on the day. You pick when you’re ready.'**
  String get pollFormSentNote;

  /// Start a poll: the line under the main button until it can be pressed, from the shared limits poll_min_days and poll_max_days (MvpPollNewEmpty; Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'Add a name and at least {minDays, plural, =1{1 day} other{{minDays} days}}. You can offer up to {maxDays}.'**
  String pollFormHint(int minDays, int maxDays);

  /// Start a poll: the problem toast when Send poll didn't get through. Everything typed is kept. Not on a board (Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send the poll. Check your connection and try again.'**
  String get pollFormSendFailed;

  /// Start a poll: the problem toast when the server says a day offered is already over (RD020), as when the form was left open past midnight. Not on a board (Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'One of the days is already over. Take it out and try again.'**
  String get pollFormDayPassed;

  /// Start a poll: the error state's title when the poll's limits couldn't be read. Not on a board (Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t start a poll'**
  String get pollFormLoadFailedTitle;

  /// Start a poll: what a screen reader hears once while the form's skeleton shows. Not on a board (Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'Getting the poll ready'**
  String get pollFormLoadingLabel;

  /// Events tab and Home's Coming up: the date tile's day on a date poll that has no day yet (MvpEvents' Game night), under the month of its first day offered (Sprint 7).
  ///
  /// In en, this message translates to:
  /// **'?'**
  String get eventCardPollDay;

  /// Events tab and Home's Coming up: the details line of a date poll's card, with how many days it offers (MvpEvents: Picking a day · 3 to choose from), Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Picking a day · 1 to choose from} other{Picking a day · {count} to choose from}}'**
  String eventCardPollLine(int count);

  /// Events tab and Home's Coming up: the chip on a date poll's card until you have voted on a day (MvpEvents' Game night), Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'Vote'**
  String get eventCardPollVote;

  /// Notifications: a friend sent the group a date poll (poll_new): their first name, in bold, and the poll's title (MvpInbox: Sam wants to find a date for Game night.), Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to find a date for {title}.'**
  String inboxPollNew(String name, String title);

  /// Notifications: the host nudged you to vote on their date poll (poll_nudge): their first name, in bold, and the poll's title. No board draws it; in the voice of inboxRsvpNudge, Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'{name} nudged you to vote on {title}.'**
  String inboxPollNudge(String name, String title);

  /// Notifications: the host picked the day for a date poll (poll_picked): their first name, in bold, the title, and the day and time picked on this phone, or the day alone for a poll with no time (inboxDayAt or eventDay). No board draws it; it follows pushPollPickedBody, Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'{name} set the date for {title}: {when}.'**
  String inboxPollPicked(String name, String title, String when);

  /// Notifications: the button on a date poll's row (poll_new, poll_nudge) while the poll is open and you haven't voted on any day (MvpInbox), Sprint 7. Opens the event page.
  ///
  /// In en, this message translates to:
  /// **'Vote'**
  String get inboxPollVote;

  /// Everyone's answers: the large title (MvpPollGrid), Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'Everyone’s answers'**
  String get pollAnswersTitle;

  /// Everyone's answers: how many of the group's active members have voted on at least one day (MvpPollGrid: 7 of 8 have answered.), Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'{answered, plural, =1{1 of {total} has answered.} other{{answered} of {total} have answered.}}'**
  String pollAnswersAnswered(int answered, int total);

  /// Everyone's answers: the one day most can make (MvpPollGrid: Saturday is ahead.). {day} is pollAnswersWeekday, or pollAnswersDate when two days offered share the weekday, Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'{day} is ahead.'**
  String pollAnswersAhead(String day);

  /// Everyone's answers: two days most can make, as many each, earliest first. No board draws it. Each day as in pollAnswersAhead, Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second} are tied.'**
  String pollAnswersTiedTwo(String first, String second);

  /// Everyone's answers: three or more days most can make, as many each. No board draws it, Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'{count} days are tied.'**
  String pollAnswersTiedMany(int count);

  /// Everyone's answers: no day has anyone who can make it. No board draws it, Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'Nobody can make any day yet.'**
  String get pollAnswersNobodyCan;

  /// Everyone's answers: the line under the title (MvpPollGrid: 7 of 8 have answered. Saturday is ahead.): pollAnswersAnswered, then pollAnswersAhead, pollAnswersTiedTwo, pollAnswersTiedMany or pollAnswersNobodyCan, Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'{answered} {standing}'**
  String pollAnswersLine(String answered, String standing);

  /// Everyone's answers: a day offered, by its weekday on this phone's calendar (MvpPollGrid: Saturday), Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String pollAnswersWeekday(DateTime day);

  /// Everyone's answers: a day offered, when another day offered falls on the same weekday: the weekday, month and day in the order of the phone's region (Sat, Dec 5), Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String pollAnswersDate(DateTime day);

  /// Everyone's answers: above the names, the one time every day offered is at, on this phone's clock (MvpPollGrid: All 7 PM). {time} is eventTimeOnTheHour, eventTimeWithMinutes or eventTime24Hour. Left out for a poll with no time, Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'All {time}'**
  String pollAnswersAllAt(String time);

  /// Everyone's answers: what a screen reader says for a day's date tile at the top of the grid, Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String pollAnswersDaySpoken(DateTime day);

  /// Everyone's answers: what a screen reader says for a tinted day at the top of the grid, the one or more with the most who can, Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'{day}, most can make it'**
  String pollAnswersBestSpoken(String day);

  /// Everyone's answers: your own row's name, first in the grid (MvpPollGrid), Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get pollAnswersYou;

  /// Everyone's answers: what a screen reader says for a mint tick, someone who can make a day (MvpPollGrid's aria-label), Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'Can'**
  String get pollAnswersCan;

  /// Everyone's answers: what a screen reader says for a cross, someone who can't make a day (MvpPollGrid's aria-label), Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'Can’t'**
  String get pollAnswersCant;

  /// Everyone's answers: what a screen reader says for a dash, someone who hasn't answered a day (MvpPollGrid's aria-label), Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'No answer yet'**
  String get pollAnswersNoAnswer;

  /// Everyone's answers: the dash drawn for someone who hasn't answered a day (MvpPollGrid), Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'–'**
  String get pollAnswersNoAnswerMark;

  /// Everyone's answers: the total row's name under the grid (MvpPollGrid), Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'Can make it'**
  String get pollAnswersTotal;

  /// Everyone's answers: what a screen reader says for a day's total under the grid, Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'{count} can make it'**
  String pollAnswersTotalSpoken(int count);

  /// Everyone's answers: what a screen reader says once while the skeleton shows, Sprint 7.
  ///
  /// In en, this message translates to:
  /// **'Loading everyone’s answers'**
  String get pollAnswersLoadingLabel;

  /// Event page of a date poll: the sunny chip above the title until the host picks a day (MvpPoll, MvpPollHost). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'Picking a day'**
  String get pollPickingChip;

  /// Event page of a date poll with no time: the day line, where the date goes (set 4's build notes). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'Day not set yet'**
  String get pollDayNotSet;

  /// Event page of a date poll: the day line with the poll's one time on this phone's clock (MvpPoll: Day not set yet · 7 PM). The time is eventTimeOnTheHour, eventTimeWithMinutes or eventTime24Hour. Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'Day not set yet · {time}'**
  String pollDayNotSetAt(String time);

  /// Event page of a date poll: the heading over the vote rows (MvpPoll). The host's page has it too, over their own votes (Sprint 7, decision 1). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'Which days work for you?'**
  String get pollVoteHeading;

  /// Event page of a date poll: the line under Which days work for you?, the host's first name (MvpPoll). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'{name} picks the day once the votes are in.'**
  String pollVoteHostPicks(String name);

  /// Event page of a date poll: the line under Which days work for you? once the host has left the group. No board words it. Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'The host picks the day once the votes are in.'**
  String get pollVoteHostPicksNoHost;

  /// The host's page of a date poll: the line under Which days work for you?, over the host's own votes, which start as Can (Sprint 7, decision 1). No board words it. Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'Yours count too. Change any until you pick the day.'**
  String get pollVoteYours;

  /// Event page of a date poll: the line under the vote rows before any answer (MvpPoll). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'Answer each day. Your votes save as you tap.'**
  String get pollVoteStart;

  /// Event page of a date poll: the line under the vote rows while some days have no answer (MvpPoll). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 left to answer.} other{{count} left to answer.}}'**
  String pollVoteLeft(int count);

  /// Event page of a date poll: the line under the vote rows once every day has an answer, the host's first name (MvpPoll). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'All answered. {name} picks the day and you’ll get the invite.'**
  String pollVoteAllAnswered(String name);

  /// Event page of a date poll: the line under the vote rows once every day has an answer and the host has left the group. No board words it. Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'All answered. You’ll get the invite once the day is picked.'**
  String get pollVoteAllAnsweredNoHost;

  /// Event page of a date poll: the first answer on a day's row (MvpPoll). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'Can'**
  String get pollCan;

  /// Event page of a date poll: the second answer on a day's row (MvpPoll). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'Can’t'**
  String get pollCant;

  /// Event page of a date poll: a day's row, the weekday in full on this phone's calendar (MvpPoll: Saturday). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String pollWeekday(DateTime day);

  /// Event page of a date poll: what a screen reader hears for a day's Can and Can't, the weekday, month and day on this phone's calendar (MvpPoll's aria-label: Friday, Dec 4). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'{weekday}, {day}'**
  String pollDayLabel(DateTime weekday, DateTime day);

  /// Event page of a date poll: under a day's weekday, how many of the group's active members can make it (MvpPoll, MvpPollHost). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'{can} of {total} can'**
  String pollCanCount(int can, int total);

  /// The host's page of a date poll: under the leading day's weekday, in mint (MvpPollHost). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'{can} of {total} can · most so far'**
  String pollCanCountMost(int can, int total);

  /// Event page of a date poll: the link under the rows to Everyone's answers (MvpPoll, MvpPollHost). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'See everyone’s answers'**
  String get pollAnswersLink;

  /// The host's page of a date poll: the heading over the ranked days (MvpPollHost). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'Pick the day'**
  String get pollPickHeading;

  /// The host's page of a date poll: the line under Pick the day, over the group's active members (MvpPollHost). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'{answered} of {total} have answered. You can pick whenever you’re ready.'**
  String pollPickAnswered(int answered, int total);

  /// The host's page of a date poll: the button on each day still to come (MvpPollHost). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'Pick'**
  String get pollPick;

  /// The host's page of a date poll: what a screen reader hears for a day's Pick. No board words it. Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'Pick {weekday}, {day}'**
  String pollPickLabel(DateTime weekday, DateTime day);

  /// The host's page of a date poll: a row for a member with no vote on any day, their first name (MvpPollHost). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'{name} hasn’t answered'**
  String pollNotAnswered(String name);

  /// The host's page of a date poll: under a member who hasn't answered, counted in days on this phone's calendar from when the poll was sent, or from when they joined if that was later (MvpPollHost; Sprint 7, decision 5). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Asked today} =1{Asked yesterday} other{Asked {days} days ago}}'**
  String pollAsked(int days);

  /// Confirm the day: the sheet's heading, the weekday, month and day on this phone's calendar (MvpPollPick). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'Set it for {weekday}, {day}?'**
  String pollPickTitle(DateTime weekday, DateTime day);

  /// Confirm the day: the first sentence, counting those who said Can on that day and the host (MvpPollPick). With one, only the host is going. Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You’re marked Going.} other{The {count} friends who can make it are marked Going.}}'**
  String pollPickGoing(int count);

  /// Confirm the day: the middle sentence when one member didn't say Can (MvpPollPick's general case). No board words it. Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'{name} is asked to reply.'**
  String pollPickRestOne(String name);

  /// Confirm the day: the middle sentence when two members didn't say Can (MvpPollPick: Dana and Alex are asked to reply.). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second} are asked to reply.'**
  String pollPickRestTwo(String first, String second);

  /// Confirm the day: the middle sentence when three or more members didn't say Can (MotionPoll's sheet). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'The rest are asked to reply.'**
  String get pollPickRestMany;

  /// Confirm the day: the sheet's line, pollPickGoing, then pollPickRest… (MvpPollPick). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'{going} {rest} Everyone is told the day.'**
  String pollPickBody(String going, String rest);

  /// Confirm the day: the sheet's line when everyone said Can. No board words it. Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'{going} Everyone is told the day.'**
  String pollPickBodyAll(String going);

  /// Confirm the day: the main button (MvpPollPick). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'Set the date'**
  String get pollPickConfirm;

  /// Confirm the day: the quiet button, which closes the sheet (MvpPollPick). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get pollPickNotYet;

  /// The toast once the host's pick lands (MvpPollSet, Motion 22). Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Date set. You’re marked Going.} other{Date set. {count} friends are marked Going.}}'**
  String pollPickDone(int count);

  /// The problem toast when the pick doesn't go; Retry sends it again. No board words it. Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t set the date. Check your connection and try again.'**
  String get pollPickFailed;

  /// The problem toast when the server says the day picked is already over (RD020); the page is read again. No board words it. Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'That day is over now. Pick another one.'**
  String get pollPickDayPassed;

  /// The problem toast when a Can or Can't doesn't save; the answer has gone back, and Retry sends it again. No board words it. Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your vote. Check your connection and try again.'**
  String get pollVoteFailed;

  /// The host's More menu on a date poll, which has Cancel only: the line under the title (Sprint 7, decision 3). No board draws it. Sprint 7, Builder B.
  ///
  /// In en, this message translates to:
  /// **'Picking a day · You’re hosting'**
  String get pollMenuSubtitle;

  /// Crew tab: the heading over the next three birthdays (MvpCrew). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Birthdays'**
  String get birthdaysHeading;

  /// Crew tab's Birthdays strip: how long until a member's next birthday, on its own line (MvpCrew: in 19 days). Today and Tomorrow have no board. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Today} =1{Tomorrow} other{in {count} days}}'**
  String birthdayCountdown(int count);

  /// How long until a birthday, after a weekday and a dot (MvpHome: Tuesday · in 19 days; MvpMember: Friday, Jan 22 · in 57 days). Lower case, since it follows the dot. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{today} =1{tomorrow} other{in {count} days}}'**
  String birthdayCountdownAfter(int count);

  /// Crew tab's Birthdays strip: what a screen reader says for one birthday card. {countdown} is birthdayCountdown. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'{name}’s birthday, {date}, {countdown}'**
  String crewBirthdayCountdownLabel(
    String name,
    DateTime date,
    String countdown,
  );

  /// Home's Coming up: the birthday row's title (MvpHome: Priya’s birthday). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'{name}’s birthday'**
  String homeBirthdayTitle(String name);

  /// Home's Coming up: the birthday row's title when the next birthday is your own. No board draws it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Your birthday'**
  String get homeBirthdayYours;

  /// Home's Coming up: the birthday row's second line, the weekday and how long until it (MvpHome: Tuesday · in 19 days). {countdown} is birthdayCountdownAfter. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'{weekday} · {countdown}'**
  String homeBirthdayDetail(DateTime weekday, String countdown);

  /// Member profile: the line under the name of the group's owner (MvpMember). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Owner of {groupName}'**
  String memberOwnerOf(String groupName);

  /// Member profile: the line under the name of anyone else in the group (MvpMemberMenu). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'In {groupName}'**
  String memberIn(String groupName);

  /// Member profile: the birthday card's label (MvpMember). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get memberBirthdayLabel;

  /// Member profile: the birthday card's line, the weekday and day of the next birthday and how long until it (MvpMember: Friday, Jan 22 · in 57 days). Never the year. {countdown} is birthdayCountdownAfter. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'{weekday}, {date} · {countdown}'**
  String memberBirthdayLine(DateTime weekday, DateTime date, String countdown);

  /// Member profile: what a screen reader says for the top bar's More button. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'More for {name}'**
  String memberMoreLabel(String name);

  /// Member profile's More menu: the Block row's title (MvpMemberMenu), and the Block sheet's button (MvpMemberBlock). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Block {name}'**
  String memberBlockAction(String name);

  /// Member profile's More menu: the Block row's second line (MvpMemberMenu). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Hide {name}’s chat messages from you.'**
  String memberBlockActionDetail(String name);

  /// Member profile's More menu: the Report row's title (MvpMemberMenu), and the Report sheet's button. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Report {name}'**
  String memberReportAction(String name);

  /// Member profile's More menu: the Report row's second line (MvpMemberMenu: Tell the Rounds team about a problem.). {appName} is the app config's name. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Tell the {appName} team about a problem.'**
  String memberReportActionDetail(String appName);

  /// Block confirmation: the sheet's title (MvpMemberBlock). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Block {name}?'**
  String memberBlockTitle(String name);

  /// Block confirmation: the sheet's words (MvpMemberBlock). The last sentence points at the Unblock banner on their profile (MvpMemberBlocked), not the menu, which shows only Report while they are blocked (Caleb, Dec 1). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'You won’t see {name}’s chat messages, and {name} isn’t told. You both stay in {groupName} and still see the same events. You can unblock from {name}’s profile any time.'**
  String memberBlockMessage(String name, String groupName);

  /// Member profile, blocked: the banner's title (MvpMemberBlocked). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'You blocked {name}'**
  String memberBlockedTitle(String name);

  /// Member profile, blocked: the banner's line (MvpMemberBlocked). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Their chat messages are hidden for you.'**
  String get memberBlockedMessage;

  /// Member profile, blocked: the banner's button (MvpMemberBlocked). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get memberUnblock;

  /// The problem toast when Block doesn't save; Retry sends it again. No board words it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t block {name}. Check your connection and try again.'**
  String memberBlockFailed(String name);

  /// The problem toast when Unblock doesn't save; Retry sends it again. No board words it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t unblock {name}. Check your connection and try again.'**
  String memberUnblockFailed(String name);

  /// Report confirmation: the sheet's title. No board draws it (Caleb, Dec 2: a sheet in the Block sheet's shape, then a toast). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Report {name}?'**
  String memberReportTitle(String name);

  /// Report confirmation: the sheet's words. No board draws it. {appName} is the app config's name. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'The {appName} team will take a look. {name} isn’t told.'**
  String memberReportMessage(String appName, String name);

  /// The toast once a report is sent. No board draws it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Reported. Thanks for telling us.'**
  String get memberReported;

  /// The problem toast when a report doesn't send; Retry sends it again. No board words it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send the report. Check your connection and try again.'**
  String get memberReportFailed;

  /// Member profile: the title when the person has left or been removed since the list was read. No board words it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Not in your group anymore'**
  String get memberGoneTitle;

  /// Member profile: the line under memberGoneTitle. No board words it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'They can come back with a new invite.'**
  String get memberGoneMessage;

  /// Member profile: the error state's title when the first load fails. No board words it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this profile'**
  String get memberLoadFailedTitle;

  /// Member profile: the error state's line. No board words it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get memberLoadFailedMessage;

  /// Manage group: the top bar's title. The boards draw only the back button (Crew); the build notes call it Group settings. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Group settings'**
  String get manageTitle;

  /// Crew tab: what a screen reader says for the group card, which opens Group settings. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Group settings'**
  String get manageOpenLabel;

  /// Manage group, owner: the line under the group's name (MvpManage: You own this group · 8 members). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'You own this group · {count, plural, =1{1 member} other{{count} members}}'**
  String manageYouOwn(int count);

  /// Manage group, member: the line under the group's name (MvpManageMember: Jordan owns this group · 8 members). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'{name} owns this group · {count, plural, =1{1 member} other{{count} members}}'**
  String manageOwnedBy(String name, int count);

  /// Manage group: the group name row's label (MvpManage), and the rename sheet's field label. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get manageGroupName;

  /// Manage group, owner: the photo row's label (MvpManage). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Group photo'**
  String get manageGroupPhoto;

  /// Manage group, owner: the photo row's button with no photo yet (MvpManage). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get manageAddPhoto;

  /// Manage group, owner: the photo row's button once there is a photo (MvpManagePhoto). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get manageChangePhoto;

  /// Manage group, owner: the transfer row's title (MvpManage), and the Transfer sheet's title (MvpManageTransfer). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Transfer ownership'**
  String get manageTransfer;

  /// Manage group, owner: the transfer row's second line (MvpManage). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Hand the group to another member.'**
  String get manageTransferDetail;

  /// Manage group: the leave row (MvpManage, MvpManageMember), and the Leave sheet's button (MvpManageLeave). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Leave group'**
  String get manageLeave;

  /// Manage group, owner: the leave row's second line, the row turned off (MvpManage). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Transfer ownership first.'**
  String get manageLeaveOwnerDetail;

  /// Manage group, owner: the delete row at the end of the settings, and the Delete sheet's button. No board draws it; it follows Leave group's row and sheet (Caleb, Dec 10).
  ///
  /// In en, this message translates to:
  /// **'Delete group'**
  String get manageDelete;

  /// Manage group, owner: the delete row's second line while a cost in the group is still owed on, the row turned off; also the toast when a delete is refused for it (Caleb, Dec 10).
  ///
  /// In en, this message translates to:
  /// **'Settle up first.'**
  String get manageDeleteOwedDetail;

  /// Manage group, owner: the Delete sheet's title (Caleb, Dec 10).
  ///
  /// In en, this message translates to:
  /// **'Delete {groupName}?'**
  String manageDeleteTitle(String groupName);

  /// Manage group, owner: the Delete sheet's line under its title (Caleb, Dec 10).
  ///
  /// In en, this message translates to:
  /// **'It’s gone for everyone, right away: its events, chats, bring lists and Secret Santa. This can’t be undone.'**
  String get manageDeleteMessage;

  /// Manage group, owner: the toast when a delete didn't get through, with Retry (Caleb, Dec 10).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t delete {groupName}. Check your connection and try again.'**
  String manageDeleteFailed(String groupName);

  /// Manage group, member: the heading over the owner's row (MvpManageMember). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get manageOwnerHeading;

  /// Manage group, member: the note under the owner's row (MvpManageMember). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Only the owner can rename the group, change its photo or remove members.'**
  String get manageOnlyOwner;

  /// Manage group, owner: the small button on each member's row (MvpManage). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get manageRemove;

  /// Manage group, owner: the Remove button's working label while that member's removal is on its way. No board draws it (Caleb, Dec 1: Group settings shows its work). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Removing'**
  String get manageRemoving;

  /// Manage group, owner: what a screen reader says for a member's Remove button, and the Remove sheet's button (MvpManageRemove). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String manageRemoveLabel(String name);

  /// Remove a member: the sheet's title (MvpManageRemove). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String manageRemoveTitle(String name);

  /// Remove a member: the sheet's words (MvpManageRemove). Sprint 8; the chats came back in Sprint 9, and the second sentence, about what is owed, with Money in Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{name} loses {groupName}’s events and chats right away and can only come back with a new invite. Anything {name} owes or is owed stays on the books until it’s settled.'**
  String manageRemoveMessage(String name, String groupName);

  /// The problem toast when Remove doesn't go; Retry sends it again. No board words it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t remove {name}. Check your connection and try again.'**
  String manageRemoveFailed(String name);

  /// Leave confirmation: the sheet's title (MvpManageLeave). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Leave {groupName}?'**
  String manageLeaveTitle(String groupName);

  /// Leave confirmation: the sheet's words (MvpManageLeave). Sprint 8; the chats came back in Sprint 9, and the second sentence, about what is owed, with Money in Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'You lose its events and chats right away and can only come back with a new invite. Anything you owe or are owed stays on the books until it’s settled.'**
  String get manageLeaveMessage;

  /// The problem toast when Leave doesn't go; Retry sends it again. No board words it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t leave {groupName}. Check your connection and try again.'**
  String manageLeaveFailed(String groupName);

  /// Transfer ownership: the sheet's words (MvpManageTransfer). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Pick who runs {groupName} next. You stay in the group as a member.'**
  String manageTransferMessage(String groupName);

  /// Transfer ownership: the sheet's button, naming the person picked (MvpManageTransfer). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Make {name} the owner'**
  String manageTransferTo(String name);

  /// Transfer ownership: the sheet's button, turned off, before anyone is picked. No board draws it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Pick a member'**
  String get manageTransferPickFirst;

  /// The toast once ownership moves. No board draws it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'{name} owns {groupName} now'**
  String manageTransferred(String name, String groupName);

  /// The problem toast when a transfer doesn't go; Retry sends it again. No board words it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t transfer ownership. Check your connection and try again.'**
  String get manageTransferFailed;

  /// The rename sheet's title, from the owner's Group name row. No board draws it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Rename group'**
  String get manageRenameTitle;

  /// The rename sheet's button. No board draws it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get manageRenameSave;

  /// The problem toast when a rename doesn't save; Retry sends it again. No board words it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t rename the group. Check your connection and try again.'**
  String get manageRenameFailed;

  /// The group photo's action sheet: open the camera. No board draws the phone's own sheet. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get managePhotoTake;

  /// The group photo's action sheet: open the photo library. No board draws the phone's own sheet. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Choose photo'**
  String get managePhotoChoose;

  /// The group photo's action sheet, once there is a photo: go back to the letter tile. No board draws the phone's own sheet. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get managePhotoRemove;

  /// The problem toast when a group photo doesn't upload or save; Retry sends it again. No board words it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save the photo. Check your connection and try again.'**
  String get managePhotoFailed;

  /// What a screen reader says for the group photo, everywhere it stands in for the letter tile. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Photo of {groupName}'**
  String managePhotoLabel(String groupName);

  /// The problem toast when the server says the caller isn't the owner any more (ownership moved on another phone); the page is read again. No board words it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Only the owner can do that now.'**
  String get manageNotOwner;

  /// The problem toast when the person picked for Remove or Transfer has already left; the page is read again. No board words it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'{name} isn’t in the group anymore.'**
  String manageMemberGone(String name);

  /// Manage group: the error state's title when the first load fails. No board words it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load group settings'**
  String get manageLoadFailedTitle;

  /// Manage group: the error state's line. No board words it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get manageLoadFailedMessage;

  /// Invite to group: the quiet button under the code (MvpCrewInviteNew: Make a new link). Says code until Sprint 13's link (Sprint 4, decision 1). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Make a new link'**
  String get inviteNewCode;

  /// Make a new code: the sheet's title (MvpCrewInviteNew: Make a new link?). Code until Sprint 13. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Make a new link?'**
  String get inviteNewCodeTitle;

  /// Make a new code: the sheet's words (MvpCrewInviteNew: The old QR, code and link stop working…). Code alone until Sprint 13. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'The old QR, code and link stop working right away. Friends who already joined aren’t affected.'**
  String get inviteNewCodeMessage;

  /// Make a new code: the sheet's button (MvpCrewInviteNew). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Make a new link'**
  String get inviteNewCodeConfirm;

  /// The toast once a new code is made. No board draws it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'New link made. The old one no longer works.'**
  String get inviteNewCodeMade;

  /// The problem toast when a new code isn't made; the old one still works, and Retry asks again. No board words it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t make a new link. Check your connection and try again.'**
  String get inviteNewCodeFailed;

  /// Push, a friend's birthday, at 09:00 seven days before it in your phone's zone, unless they turned Birthday reminders off (Sprint 11, decision 5). The push's title. Never an age or a year. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{name}’s birthday'**
  String pushBirthdayTitle(String name);

  /// Push, a friend's birthday a week away (Sprint 11, decision 5): its words. No board draws it. Never an age or a year. Tapping it opens Crew. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{name}’s birthday is a week from today.'**
  String pushBirthdayBody(String name);

  /// Notifications: a friend's birthday a week away (birthday, Sprint 11, decision 5), their first name in bold. No board draws it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'{name}’s birthday is in a week.'**
  String inboxBirthday(String name);

  /// Member profile's Block and Report confirmations: the ghost button that closes the sheet without blocking or reporting (MvpMemberBlock). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get memberCancel;

  /// The rename sheet's Save button while the new name is on its way. No board draws it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get manageRenameSaving;

  /// Crew tab's Birthdays strip: the date at the top of a birthday tile, beside the face (MvpCrew's compact tiles, Dec 8). The month and day, in the order of the phone's region. Never the year.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String crewBirthdayDate(DateTime date);

  /// Crew tab's Birthdays strip: what a screen reader says for your own birthday card, which shows You. {countdown} is birthdayCountdown. No board draws it. Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Your birthday, {date}, {countdown}'**
  String crewBirthdayYoursLabel(DateTime date, String countdown);

  /// Make a new code: the sheet's quiet button under Make a new code, which keeps the code as it is (MvpCrewInviteNew). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get inviteNewCodeCancel;

  /// Manage group, owner: what a screen reader says for the group mark before there is a photo (MvpManage, aria-label). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Add a group photo'**
  String get manageAddPhotoLabel;

  /// Manage group, owner: what a screen reader says for the group mark once there is a photo (MvpManagePhoto, aria-label). Sprint 8.
  ///
  /// In en, this message translates to:
  /// **'Change the group photo'**
  String get manageChangePhotoLabel;

  /// Push, a new message in an event's chat (chat_message): the push's title, the event's title. One push per message, never to its sender, nor from someone you blocked, nor for a muted chat. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushChatMessageTitle(String title);

  /// Push, a new message in an event's chat: the sender's first name and the message, cut to 200 characters with an ellipsis so the push fits. No board draws it. Tapping it opens the event's chat. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'{name}: {message}'**
  String pushChatMessageBody(String name, String message);

  /// Push, a like reaction to your message in an event's chat (chat_reaction, reaction like): the push's title, the event's title. Only to the message's writer, only for a new reaction, never for a muted chat, nor across a block. No bell row. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. chat-1.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushChatReactionLikeTitle(String title);

  /// Push, a like reaction to your message: the reactor's first name and the start of your message, cut to 200 characters with an ellipsis. No board draws it. Tapping it opens the event's chat. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. chat-1.
  ///
  /// In en, this message translates to:
  /// **'{name} liked: {message}'**
  String pushChatReactionLikeBody(String name, String message);

  /// Push, a love reaction to your message in an event's chat (chat_reaction, reaction love): the push's title, the event's title. Only to the message's writer, only for a new reaction, never for a muted chat, nor across a block. No bell row. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. chat-1.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushChatReactionLoveTitle(String title);

  /// Push, a love reaction to your message: the reactor's first name and the start of your message, cut to 200 characters with an ellipsis. No board draws it. Tapping it opens the event's chat. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. chat-1.
  ///
  /// In en, this message translates to:
  /// **'{name} loved: {message}'**
  String pushChatReactionLoveBody(String name, String message);

  /// Push, a dislike reaction to your message in an event's chat (chat_reaction, reaction dislike): the push's title, the event's title. Only to the message's writer, only for a new reaction, never for a muted chat, nor across a block. No bell row. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. chat-1.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushChatReactionDislikeTitle(String title);

  /// Push, a dislike reaction to your message: the reactor's first name and the start of your message, cut to 200 characters with an ellipsis. No board draws it. Tapping it opens the event's chat. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. chat-1.
  ///
  /// In en, this message translates to:
  /// **'{name} disliked: {message}'**
  String pushChatReactionDislikeBody(String name, String message);

  /// Push, a haha reaction to your message in an event's chat (chat_reaction, reaction haha): the push's title, the event's title. Only to the message's writer, only for a new reaction, never for a muted chat, nor across a block. No bell row. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. chat-1.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushChatReactionHahaTitle(String title);

  /// Push, a haha reaction to your message: the reactor's first name and the start of your message, cut to 200 characters with an ellipsis. No board draws it. Tapping it opens the event's chat. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. chat-1.
  ///
  /// In en, this message translates to:
  /// **'{name} laughed at: {message}'**
  String pushChatReactionHahaBody(String name, String message);

  /// Push, a wow reaction to your message in an event's chat (chat_reaction, reaction wow): the push's title, the event's title. Only to the message's writer, only for a new reaction, never for a muted chat, nor across a block. No bell row. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. chat-1.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushChatReactionWowTitle(String title);

  /// Push, a wow reaction to your message: the reactor's first name and the start of your message, cut to 200 characters with an ellipsis. No board draws it. Tapping it opens the event's chat. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. chat-1.
  ///
  /// In en, this message translates to:
  /// **'{name} was amazed by: {message}'**
  String pushChatReactionWowBody(String name, String message);

  /// Push, a question reaction to your message in an event's chat (chat_reaction, reaction question): the push's title, the event's title. Only to the message's writer, only for a new reaction, never for a muted chat, nor across a block. No bell row. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. chat-1.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushChatReactionQuestionTitle(String title);

  /// Push, a question reaction to your message: the reactor's first name and the start of your message, cut to 200 characters with an ellipsis. No board draws it. Tapping it opens the event's chat. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. chat-1.
  ///
  /// In en, this message translates to:
  /// **'{name} questioned: {message}'**
  String pushChatReactionQuestionBody(String name, String message);

  /// Push, someone mentioned you in an event's chat (chat_mention): the push's title, the event's title. Sent even when you muted the chat, in place of that message's chat_message push; never across a block. No bell row of its own. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. chat-1.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushChatMentionTitle(String title);

  /// Push, someone mentioned you in an event's chat: the sender's first name and the message, cut to 200 characters with an ellipsis. No board draws it. Tapping it opens the event's chat. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. chat-1.
  ///
  /// In en, this message translates to:
  /// **'{name} mentioned you: {message}'**
  String pushChatMentionBody(String name, String message);

  /// Push, a new message in a group's crew chat (crew_message): the push's title, the group's name (data.group_name). One push per message, never to its sender, never across a block, nor for a muted crew chat or a muted group, nor to a phone older than crew_pushes_min_app_version. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. chat-2.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushCrewMessageTitle(String title);

  /// Push, a new message in a group's crew chat: the sender's first name and the message, cut to 200 characters with an ellipsis. No board draws it. Tapping it opens that group's crew chat. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. chat-2.
  ///
  /// In en, this message translates to:
  /// **'{name}: {message}'**
  String pushCrewMessageBody(String name, String message);

  /// Push, someone asked who's free in a group's crew chat (crew_message, card headcount): the push's title, the group's name. Sent as a crew message is. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. chat-2.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushCrewHeadcountTitle(String title);

  /// Push, someone asked who's free in a group's crew chat: the asker's first name and the question, cut to 200 characters. No board draws it. Tapping it opens that group's crew chat. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. chat-2.
  ///
  /// In en, this message translates to:
  /// **'{name} asked who’s free: {message}'**
  String pushCrewHeadcountBody(String name, String message);

  /// Push, someone started a poll in a chat (chat_message or crew_message, card poll): the push's title, the event's title, or for a crew chat the group's name. Sent as a message is, and only to a phone at or above crew_pushes_min_app_version. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. chat-2.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushChatPollTitle(String title);

  /// Push, someone started a poll in a chat: the asker's first name and the question, cut to 200 characters. No board draws it. Tapping it opens that chat. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. chat-2.
  ///
  /// In en, this message translates to:
  /// **'{name} started a poll: {message}'**
  String pushChatPollBody(String name, String message);

  /// Notifications: new messages in an event's chat since you last read it (chat_message), one row per chat (MvpInbox: Priya and 2 others wrote in the Friendsgiving chat.). name is the latest sender's first name, in bold (data.actor_name); others is how many other people wrote in the row (data.sender_ids less one); title is the event's title. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'{others, plural, =0{{name} wrote in the {title} chat.} =1{{name} and 1 other wrote in the {title} chat.} other{{name} and {others} others wrote in the {title} chat.}}'**
  String inboxChatMessage(int others, String name, String title);

  /// Notifications: new messages in a group's crew chat since you last read it (crew_message), one row per crew chat (V2CrewChatBell: Jordan and 2 others wrote in the crew chat.). name is the latest sender's first name, in bold (data.actor_name); others is how many other people wrote in the row (data.sender_ids less one). The group's name starts the meta line under it. Chat piece 2.
  ///
  /// In en, this message translates to:
  /// **'{others, plural, =0{{name} wrote in the crew chat.} =1{{name} and 1 other wrote in the crew chat.} other{{name} and {others} others wrote in the crew chat.}}'**
  String inboxCrewMessage(int others, String name);

  /// Crew chat: the top bar's title, over the group's name (V2CrewChat), and the heading of its card on the Crew tab (V2CrewChatCard). Chat piece 2.
  ///
  /// In en, this message translates to:
  /// **'Crew chat'**
  String get crewChatTitle;

  /// Crew chat: the notice under the top bar, with the clock (V2CrewChat). A crew message is cleared 365 days after it was sent (crew_chat_keep_days). Chat piece 2.
  ///
  /// In en, this message translates to:
  /// **'Messages clear after a year'**
  String get crewChatNotice;

  /// Crew chat with no messages yet: the empty state's heading (V2CrewChatEmpty), and the card's line on the Crew tab (V2CrewChatCard). groupName is the group's name. Chat piece 2.
  ///
  /// In en, this message translates to:
  /// **'Say hi to {groupName}'**
  String crewChatSayHi(String groupName);

  /// Crew chat with no messages yet: the line under the heading, on who can read it (V2CrewChatEmpty). Chat piece 2.
  ///
  /// In en, this message translates to:
  /// **'Everyone in the group can read this chat. Messages clear after a year.'**
  String get crewChatEmptyMessage;

  /// Crew chat with no messages yet: the button under the empty state that opens Ask who's free (V2CrewChatEmpty, With headcount). Shown once the headcount is built (Chat piece 2, Part D).
  ///
  /// In en, this message translates to:
  /// **'Ask who’s free'**
  String get crewChatAskWhosFree;

  /// Crew tab, the crew chat card: who sent the last message, before its words (V2CrewChatCard: Jordan: Saturday works for me.). name is their first name, or You. Chat piece 2.
  ///
  /// In en, this message translates to:
  /// **'{name}:'**
  String crewChatCardSender(String name);

  /// Event chat: the top bar's title, between the back button (the event's title) and the mute bell (MvpChat). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chatTitle;

  /// Event chat: the top bar's bell while pushes are on, what a screen reader hears; tapping it mutes this chat's pushes (MvpChat). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Mute this chat'**
  String get chatMute;

  /// Event chat: the top bar's bell while the chat is muted, what a screen reader hears; tapping it turns this chat's pushes back on (MvpChatMuted). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Unmute this chat'**
  String get chatUnmute;

  /// Event chat: the notice under the top bar until the event is over (MvpChat: Chat clears 7 days after the event). days is app_config's chat_keep_days. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Chat clears 1 day after the event} other{Chat clears {days} days after the event}}'**
  String chatClearsAfter(int days);

  /// Event chat: the notice under the top bar once the event is over, counting the whole days left until the server clears the chat (MvpChatAfter: Chat clears in 5 days). Today and 1 day have no board. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Chat clears today} =1{Chat clears in 1 day} other{Chat clears in {days} days}}'**
  String chatClearsIn(int days);

  /// Event chat: the pill beside the notice while this chat is muted (MvpChatMuted). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Muted'**
  String get chatMuted;

  /// Event chat: the coral line where unread messages start (MvpChat). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get chatNew;

  /// Event chat: what a screen reader hears for the New line (MvpChat's separator). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'New messages'**
  String get chatNewLabel;

  /// Event chat: the day separator over today's messages, on this phone's calendar (MvpChat). Yesterday is inboxYesterday; earlier this week the weekday (inboxWeekday, MvpChatAfter: Saturday); before that inboxDate or inboxDateWithYear. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get chatToday;

  /// Event chat: the line over a friend's message: their first name, in bold, and when it was sent on this phone's clock (MvpChat: Jordan · 6:05 PM). time is eventClockTime. Your own message has the time alone, under it. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'{name} · {time}'**
  String chatFriendLine(String name, String time);

  /// Event chat: the name for yourself, in a grey line about your own change (You moved the time to 5 PM) and on the event page's Chat card for your own last message (You: I can. Pick you up at 4:30.). No board draws it. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get chatYou;

  /// Event chat: under your message typed while offline, until the phone is back online and it goes (MvpChatOffline, Motion 21). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Waiting to send'**
  String get chatWaiting;

  /// Event chat: under your message whose send failed, in red; tapping it sends again (MvpChatFailed, Motion 21). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Not sent. Tap to retry.'**
  String get chatNotSent;

  /// Event chat: in place of a message you reported, for you alone; the sender isn't told (MvpChatReported). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'You reported this message'**
  String get chatReportedMessage;

  /// Event chat: in place of a message of a kind this build can't show, which a newer build sent; also the Chat card's line when it is the last. {appName} is the app config's name. Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Update {appName} to see this'**
  String chatUnknownKind(String appName);

  /// Event chat: the message box's placeholder, and what a screen reader hears for the box (MvpChat, Motion 21). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get chatComposerPlaceholder;

  /// Event chat: the send button beside the message box, what a screen reader hears; off until something is typed (MvpChat, Motion 21). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatSend;

  /// Event chat: the error under the message box once it is longer than the server takes, counted in characters as the server counts them. max is app_config's chat_message_max_length. No board draws it; it follows profileFirstNameTooLong. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Keep it to {max} characters.'**
  String chatMessageTooLong(int max);

  /// Event chat with no messages: the empty state's title (MvpChatEmpty). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get chatEmptyTitle;

  /// Event chat with no messages: the empty state's line, with the group's name (MvpChatEmpty). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Sort out rides, snacks and who’s bringing what. Everyone in {groupName} can see this chat.'**
  String chatEmptyMessage(String groupName);

  /// Event chat offline: the banner's second part, after offlineBannerTitle (MvpChatOffline: You’re offline · Messages send later). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Messages send later'**
  String get chatOfflineDetail;

  /// Event chat: what a screen reader hears for the hold menu's actions under a held message (V2ChatHold, V2ChatHoldOwn). Sprint 9; Rounds' own menu from chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Message actions'**
  String get chatMenuLabel;

  /// Event chat: the menu's first action on any message, copying its text (MvpChatMenu, MvpChatMenuOwn). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get chatCopy;

  /// Event chat: the menu's action on a friend's message, which asks first (MvpChatMenu). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get chatReport;

  /// Event chat: the menu's action on your own message, which asks first (MvpChatMenuOwn). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get chatDelete;

  /// Chat hold menu, plan group: puts what the message names on the event's bring list (V2ChatHoldPlan). Piece 6's chip says the same (V2ChatSuggest). Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'Add to bring list'**
  String get chatPlanBring;

  /// Chat hold menu, plan group, on your own message only: splits the cost the message names (V2ChatHoldPlan). Piece 6's chip says the same (V2ChatSuggest). Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'Split it'**
  String get chatPlanSplit;

  /// Chat hold menu, plan group: makes an event from the message (V2ChatHoldPlan). Chat piece 4, Part B. The crew chat's Add menu says the same (V2ChatAddMenu, Crew chat).
  ///
  /// In en, this message translates to:
  /// **'Make an event'**
  String get chatPlanEvent;

  /// Chat hold menu, plan group: starts a date poll from the message (V2ChatHoldPlan). Piece 6's chip and the crew chat's Add menu (V2ChatAddMenu, Crew chat) say the same. Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'Start a date poll'**
  String get chatPlanPoll;

  /// Add to bring list's sheet from a chat message: its title (V2BringFromChat). Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'Add to the bring list'**
  String get chatBringTitle;

  /// Add to bring list's sheet: the line under its title, quoting your own message (V2BringFromChat: From your message “I’ll bring chips”). Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'From your message “{text}”'**
  String chatBringFromYours(String text);

  /// Add to bring list's sheet: the line under its title, quoting a friend's message (V2BringFromChat: From Priya’s message “Can someone grab ice?”). Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'From {name}’s message “{text}”'**
  String chatBringFromTheirs(String name, String text);

  /// Add to bring list's sheet: the field's label, filled in from the message (V2BringFromChat). Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'What’s needed'**
  String get chatBringNeeded;

  /// Add to bring list's sheet: the switch that claims the thing for you as it goes on the list (V2BringFromChat). Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'I’m bringing it'**
  String get chatBringIt;

  /// Add to bring list's sheet: under I’m bringing it while it is on (V2BringFromChat: You’ll show as bringing chips.). Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'You’ll show as bringing {item}.'**
  String chatBringWillShow(String item);

  /// Add to bring list's sheet: under I’m bringing it while it is on and you were already bringing something, which goes back to open (one each). Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'You’ll bring {item} instead of {mine}.'**
  String chatBringSwapOn(String item, String mine);

  /// Add to bring list's sheet: under I’m bringing it, off, when you already bring something (V2BringFromChat, Already bringing something). Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'You’re bringing {mine}. Turn this on to swap.'**
  String chatBringSwap(String mine);

  /// Add to bring list's sheet: under I’m bringing it after you turned it off. Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'It goes on the list as open.'**
  String get chatBringLeaveOpen;

  /// Add to bring list's sheet from a friend's message: the note in place of the switch (V2BringFromChat, A friend’s message). Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'It goes on the list as open, so anyone can claim it in one tap.'**
  String get chatBringOpenNote;

  /// Add to bring list's sheet: its button, naming the thing (V2BringFromChat: Add chips). Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'Add {item}'**
  String chatBringAdd(String item);

  /// Add to bring list's sheet: its button while the thing is being added. Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'Adding…'**
  String get chatBringAdding;

  /// Add to bring list's sheet: the note under its button (V2BringFromChat). Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'It goes on {event}’s list, and the chat shows a line.'**
  String chatBringFoot(String event);

  /// A plan from a chat message: the message was deleted, or can't be read any more. Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'That message is gone, so nothing was added.'**
  String get chatPlanGone;

  /// Chat's grey line for a bring list item made from the message above it (V2ChatMadeLines: You added chips to the bring list). {item} is underlined and opens the bring list. {name} is You or a first name. Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'{name} added {item} to the bring list'**
  String chatMadeBring(String name, String item);

  /// Chat's grey line for a bring list item made from a message, when the reader can't see the item (it was removed, or the list is off). Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'{name} added something to the bring list'**
  String chatMadeBringNone(String name);

  /// Chat's grey line for a cost split from the message above it (V2ChatMadeLines: Dana split $40 for ice and drinks among 8). {cost} is underlined and opens the cost. Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'{name} split {cost} among {count}'**
  String chatMadeCost(String name, String cost, int count);

  /// Chat's grey line for a cost split: the cost, its amount and what it was for (V2ChatMadeLines: $40 for ice and drinks). Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'{amount} for {note}'**
  String chatMadeCostWhat(String amount, String note);

  /// Chat's grey line for a cost split from a message, when the reader can't see the cost. Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'{name} split a cost'**
  String chatMadeCostNone(String name);

  /// Chat's grey line for an event made from the message above it (V2ChatMadeLines: Sam made Leftovers lunch, Sun at 1 PM). {title} is underlined and opens the event. Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'{name} made {title}, {when}'**
  String chatMadeEvent(String name, String title, String when);

  /// Chat's grey line for an event made from a message, when the event has no day yet. {title} is underlined and opens the event. Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'{name} made {title}'**
  String chatMadeEventNoDay(String name, String title);

  /// Chat's grey line for an event made from a message, when the reader can't see the event (one for a circle they aren't in). Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'{name} made an event'**
  String chatMadeEventNone(String name);

  /// Chat's grey line for an event made from a message: its day this coming week, and its time, on this phone (Sun at 1 PM). Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'{day} at {time}'**
  String chatMadeWhenSoon(DateTime day, String time);

  /// Chat's grey line for an event made from a message: its day this coming week, when it has no time (Sun). Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String chatMadeDaySoon(DateTime day);

  /// Chat's grey line for a date poll started from the message above it (V2ChatMadeLines: Priya started a date poll for Game night). {title} is underlined and opens the event. Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'{name} started a date poll for {title}'**
  String chatMadePoll(String name, String title);

  /// Chat's grey line for a date poll started from a message, when the reader can't see its event. Chat piece 4, Part B.
  ///
  /// In en, this message translates to:
  /// **'{name} started a date poll'**
  String chatMadePollNone(String name);

  /// Chat, the chip under your own message that names one day: makes an event from it (V2ChatSuggest). The hold menu says Make an event. Chat piece 6, Part A.
  ///
  /// In en, this message translates to:
  /// **'Make it an event'**
  String get chatSuggestEvent;

  /// Chat, the × beside the chips under your own message, for screen readers: clears the suggestions (V2ChatSuggest). Chat piece 6, Part A.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get chatSuggestNotNow;

  /// Chat, for screen readers: the group of chips under your own message, which only the sender sees (V2ChatSuggest). Chat piece 6, Part A.
  ///
  /// In en, this message translates to:
  /// **'Suggestions, only you see these'**
  String get chatSuggestOnlyYou;

  /// Event chat: the toast after Copy. No board draws it; it follows eventAddressCopied. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Message copied'**
  String get chatCopied;

  /// Event chat: the hold menu's first action on a message, which starts a reply to it (V2ChatHold, V2ChatHoldOwn). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get chatReply;

  /// Event chat: the reply bar over the message box, naming whose message the reply answers (V2ChatReplying). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Replying to {name}'**
  String chatReplyingTo(String name);

  /// Event chat: the reply bar over the message box when the reply answers your own message (V2ChatReplying draws a friend's). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Replying to yourself'**
  String get chatReplyingToYourself;

  /// Event chat: what a screen reader hears for the reply bar's X, which takes the reply away and keeps what was typed (V2ChatReplying's aria-label). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Stop replying'**
  String get chatStopReplying;

  /// Event chat: what a screen reader hears for a reply's quote, which glides to the original (V2ChatReply's aria-label, Motion 41). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Go to {name}’s message'**
  String chatQuoteGoTo(String name);

  /// Event chat: what a screen reader hears for a reply's quote of your own message, which glides to it (V2ChatReply, Motion 41). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Go to your message'**
  String get chatQuoteGoToYours;

  /// Event chat: a reply's quote when the message it answered was deleted (V2ChatReplyGone). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Message deleted'**
  String get chatQuoteDeleted;

  /// Event chat: a reply's quote when the message it answered is hidden from you: its sender is blocked, or you reported it (V2ChatReplyGone). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Message hidden'**
  String get chatQuoteHidden;

  /// Event chat: what a screen reader hears for the list of people that lifts over the message box when @ is typed (V2ChatMention's aria-label). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'People in this chat'**
  String get chatMentionListLabel;

  /// Event chat: under a name in the @ list, when that person is going (V2ChatMention). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Going'**
  String get chatMentionGoing;

  /// Event chat: under a name in the @ list, when that person answered Maybe (V2ChatMention). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Maybe'**
  String get chatMentionMaybe;

  /// Event chat: under a name in the @ list, when that person can't go (V2ChatMention). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Can’t go'**
  String get chatMentionCantGo;

  /// Event chat: under a name in the @ list, when that person hasn't answered (V2ChatMention). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'No reply yet'**
  String get chatMentionNoReply;

  /// Event chat: the pill above the message box when you're scrolled up and messages land, counting them; tapping it goes down to them (V2ChatNewBelow). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'{count} new'**
  String chatNewBelow(int count);

  /// Event chat: the pill above the message box after a reply's quote glided you to its original; tapping it glides back down (Motion 41). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Back to newest'**
  String get chatBackToNewest;

  /// Event chat: what a screen reader hears for the hold menu's row of six reactions (V2ChatHold). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'React'**
  String get chatReactLabel;

  /// Event chat: the thumbs-up reaction's name, read for its button in the hold menu and its badge (V2ReactionPack). A double tap gives it. Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get chatReactionLike;

  /// Event chat: the heart reaction's name (V2ReactionPack). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Love'**
  String get chatReactionLove;

  /// Event chat: the thumbs-down reaction's name (V2ReactionPack). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Dislike'**
  String get chatReactionDislike;

  /// Event chat: the laughing reaction's name (V2ReactionPack). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Ha ha'**
  String get chatReactionHaha;

  /// Event chat: the amazed reaction's name (V2ReactionPack). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Wow'**
  String get chatReactionWow;

  /// Event chat: the question reaction's name (V2ReactionPack). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get chatReactionQuestion;

  /// Event chat: under the hold menu's dimmed reaction row while offline (V2ChatHold, Offline). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'You’re offline. Reactions come back when you are.'**
  String get chatReactOffline;

  /// Event chat: the problem toast when a reaction, or taking one back, didn't reach the server; the message is back as it was. No board draws it. Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your reaction. Check your connection and try again.'**
  String get chatReactFailed;

  /// Event chat: the count on a reaction's badge, shown from 2 (V2ChatReactions: 2, 3). Past 9 it reads chatReactionCountMore. Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'{count}'**
  String chatReactionCount(int count);

  /// Event chat: a reaction's badge past 9 (chat piece 1's plan, Builds 4: 9+). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'{max}+'**
  String chatReactionCountMore(int max);

  /// Event chat: what a screen reader hears for a reaction's badge under a message, and its filter in Who reacted (V2ChatReactions: Love, 2). reaction is one of chatReactionLike to chatReactionQuestion. Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'{reaction}, {count}'**
  String chatReactionBadgeLabel(String reaction, int count);

  /// Event chat: the same for the badge of the reaction you gave, which is tinted (V2ChatReactions: Like, 3, including you). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'{reaction}, {count}, including you'**
  String chatReactionBadgeLabelYours(String reaction, int count);

  /// Event chat: the title of the Who reacted sheet (V2ChatWhoReacted). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Reactions'**
  String get chatWhoReactedTitle;

  /// Event chat: under Who reacted's title, the friend's message it is about: their first name and the message's first line (V2ChatWhoReacted). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'On {name}’s “{message}”'**
  String chatWhoReactedOn(String name, String message);

  /// Event chat: the same, for your own message. No board draws it. Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'On your “{message}”'**
  String chatWhoReactedOnYours(String message);

  /// Event chat: Who reacted's first filter, everyone who reacted (V2ChatWhoReacted: All 4). Shown when more than one reaction was given. Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'All {count}'**
  String chatWhoReactedAll(int count);

  /// Event chat: what a screen reader hears for that filter (V2ChatWhoReacted). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'All, {count}'**
  String chatWhoReactedAllLabel(int count);

  /// Event chat: under You in Who reacted; tapping the row takes your reaction back (V2ChatWhoReacted). Chat piece 1.
  ///
  /// In en, this message translates to:
  /// **'Tap to take back'**
  String get chatWhoReactedTakeBack;

  /// Event chat: the Delete confirmation sheet's title (MvpChatDelete). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Delete this message?'**
  String get chatDeleteTitle;

  /// Event chat: the Delete confirmation sheet's words (MvpChatDelete). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'It’s removed for everyone in the chat. This can’t be undone.'**
  String get chatDeleteMessage;

  /// Event chat: the Delete confirmation sheet's danger button (MvpChatDelete). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Delete message'**
  String get chatDeleteConfirm;

  /// Event chat: the Delete and Report confirmation sheets' ghost button, which closes the sheet and changes nothing (MvpChatDelete, MvpChatReport). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get chatSheetCancel;

  /// Event chat: the Report confirmation sheet's title (MvpChatReport). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Report this message?'**
  String get chatReportTitle;

  /// Event chat: the Report confirmation sheet's words, naming the sender by first name (MvpChatReport). {appName} is the app config's name. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'It’s hidden for you right away and sent to the {appName} team to review. {name} isn’t told who reported it.'**
  String chatReportMessage(String appName, String name);

  /// Event chat: the Report confirmation sheet's main button, plum as MvpChatReport draws it (Delete's is the danger one). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Report message'**
  String get chatReportConfirm;

  /// Event chat: the grey line when the host moved the event's time (MvpChat: Jordan moved the time to 5 PM). name is the host's first name, or chatYou for your own change. when is the event's new day and time on this phone, as the bell's list writes a moved event (inboxDayAt, or eventDay for a day with no time); the line can't tell whether the day changed, so it says both (inboxEventMoved); the board writes the time alone. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'{name} moved the time to {when}'**
  String chatLineMovedTime(String name, String when);

  /// Event chat: the grey line when the host changed the place: its new name, or its address when it has no name. name is the host's first name, or chatYou. No board draws it; it follows chatLineMovedTime. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'{name} moved it to {place}'**
  String chatLineMovedPlace(String name, String place);

  /// Event chat: the grey line when the host moved the time and changed the place. name is the host's first name, or chatYou; when is the event's new day and time on this phone, as the bell's list writes a moved event (inboxDayAt, or eventDay for a day with no time); the line can't tell whether the day changed, so it says both (inboxEventMoved); place is the new place's name, or its address. No board draws it; it follows inboxEventMovedAndNewPlace. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'{name} moved it to {when}, at {place}'**
  String chatLineMovedTimeAndPlace(String name, String when, String place);

  /// Event chat: the grey line when the host took the place off the event, so there is none to name. name is the host's first name, or chatYou. No board draws it; it follows inboxEventNewPlace. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'{name} changed the place'**
  String chatLineChangedPlace(String name);

  /// Event chat: the grey line when the host moved the time and took the place off the event. name is the host's first name, or chatYou; when is the event's new day and time on this phone, as the bell's list writes a moved event (inboxDayAt, or eventDay for a day with no time); the line can't tell whether the day changed, so it says both (inboxEventMoved). No board draws it. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'{name} moved the time to {when} and changed the place'**
  String chatLineMovedTimeChangedPlace(String name, String when);

  /// Event chat: the grey line when the event was cancelled; the server deletes every other message, so it is all the chat holds. name is the host's first name, or chatYou. No board draws it; it follows inboxEventCancelled. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'{name} cancelled the event'**
  String chatLineCancelled(String name);

  /// Event chat: the grey line when the host picked a date poll's day. name is the host's first name, or chatYou; when is the picked day and time on this phone (inboxDayAt, or eventDay for a day with no time), as inboxPollPicked writes it. No board draws it (Sprint 7's Not yet). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'{name} picked {when}'**
  String chatLinePicked(String name, String when);

  /// Event chat: the error state when the first load fails. No board draws it; it follows eventLoadFailedTitle. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this chat'**
  String get chatLoadFailedTitle;

  /// Event chat: the error state when the event is gone or isn't in your group any more. No board draws it; it follows eventNotFoundTitle. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t find this chat'**
  String get chatNotFoundTitle;

  /// Event chat: the problem toast when a send fails and the message can't wait, where Not sent. Tap to retry. doesn't say enough. No board draws it. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send your message. Check your connection and try again.'**
  String get chatSendFailed;

  /// Event chat: the problem toast when the event was cancelled before the message went (RD015); reading still works. No board draws it; it follows eventFormCancelledRefused. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send your message. This event was cancelled.'**
  String get chatSendCancelled;

  /// Event chat: the problem toast when the server refuses a message's text (23514) that the box let through. No board draws it; it follows eventFormTextRefused. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send your message. Some of its characters can’t be shown.'**
  String get chatSendRefused;

  /// Event chat: the problem toast when Delete fails. No board draws it. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t delete the message. Check your connection and try again.'**
  String get chatDeleteFailed;

  /// Event chat: the problem toast when Report fails. No board draws it; it says what memberReportFailed says. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send the report. Check your connection and try again.'**
  String get chatReportFailed;

  /// Event chat: the problem toast when Delete or Report finds the message gone (RD027). No board draws it. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'That message was already deleted.'**
  String get chatMessageGone;

  /// Event chat: the problem toast when the bell fails to mute. No board draws it. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t mute this chat. Check your connection and try again.'**
  String get chatMuteFailed;

  /// Event chat: the problem toast when the bell fails to unmute. No board draws it. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t unmute this chat. Check your connection and try again.'**
  String get chatUnmuteFailed;

  /// Event page: the Chat card's heading, which opens the chat (MvpEvent). Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chatCardTitle;

  /// Event page: the Chat card's line, the last message with its sender's first name, or chatYou for your own, on one line ending in … (MvpEvent: Priya: anyone doing green beans?). A grey line shows its own words instead. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'{name}: {text}'**
  String chatCardLast(String name, String text);

  /// Event page: the Chat card's line while nobody has written. No board draws it; it says what chatEmptyTitle says. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get chatCardEmpty;

  /// Event page: what a screen reader hears for the Chat card's coral count of unread messages (MvpEvent's aria-label: 3 new). The pill shows the number alone. Sprint 9.
  ///
  /// In en, this message translates to:
  /// **'{count} new'**
  String chatCardNewLabel(int count);

  /// Push, a new cost you're in (expense_new): the push's title, the event's title. Sent to everyone in the cost but the payer, right away (MvpExpenseNew: "They're told right away."). Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushExpenseNewTitle(String title);

  /// Push, a new cost you're in: the payer's first name, the whole cost, what it was for and your share. send-push writes each amount from cents as the money screens do: $96 for whole dollars, $3.33 otherwise. No board draws it. Tapping it opens the expense. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{name} added {amount} for {note}. Your share is {share}.'**
  String pushExpenseNewBody(
    String name,
    String amount,
    String note,
    String share,
  );

  /// Push, marked paid by the person who owed you (balance_paid, side debtor): the push's title. Every unpaid share they had on your costs was marked at once (MvpSettlePaid: "Jordan has been told."). Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{name} paid you back'**
  String pushBalancePaidByDebtorTitle(String name);

  /// Push, marked paid by the person who owed you: their first name and the sum marked. No board draws it. Tapping it opens Money. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{name} marked the {amount} they owed you as paid.'**
  String pushBalancePaidByDebtorBody(String name, String amount);

  /// Push, the person you owed marked it paid (balance_paid, side creditor): the push's title. Every unpaid share you had on their costs was marked at once. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{name} marked it paid'**
  String pushBalancePaidByCreditorTitle(String name);

  /// Push, the person you owed marked it paid: their first name and the sum marked. No board draws it. Tapping it opens Money. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{name} marked the {amount} you owed them as paid.'**
  String pushBalancePaidByCreditorBody(String name, String amount);

  /// Push, a balance nudge from someone you owe (balance_nudge): the push's title. Once a day at most per person (MvpOwed: "A nudge sends Sam one reminder."). Off with Settings' balance reminders switch. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{name} nudged you'**
  String pushBalanceNudgeTitle(String name);

  /// Push, a balance nudge: who nudged and everything you owe them, at the moment of the nudge. No board draws it. Tapping it opens Settle up with them inside Home (the Money tab from a send-push that doesn't name them). Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'You owe {name} {amount}. Pay them back when you can.'**
  String pushBalanceNudgeBody(String name, String amount);

  /// Push, a web guest answered going on the host's event (guest_answered, answer going): the push's title, the event's title. Sent only to the host. No board draws it. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushGuestGoingTitle(String title);

  /// Push, a web guest answered going (guest_answered): the name the guest typed on the web page, as they typed it. A new answer or a change both send it. Sent only to the host. No board draws it. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'{name} is going.'**
  String pushGuestGoingBody(String name);

  /// Push, a web guest answered maybe on the host's event (guest_answered, answer maybe): the push's title, the event's title. Sent only to the host. No board draws it. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushGuestMaybeTitle(String title);

  /// Push, a web guest answered maybe (guest_answered): the name the guest typed on the web page, as they typed it. A new answer or a change both send it. Sent only to the host. No board draws it. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'{name} might come.'**
  String pushGuestMaybeBody(String name);

  /// Push, a web guest answered no on the host's event (guest_answered, answer no): the push's title, the event's title. Sent only to the host. No board draws it. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushGuestCantGoTitle(String title);

  /// Push, a web guest answered no (guest_answered): the name the guest typed on the web page, as they typed it. A new answer or a change both send it. Sent only to the host. No board draws it. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'{name} can\'t make it.'**
  String pushGuestCantGoBody(String name);

  /// Push, the host took a thing you claimed off the bring list (slot_removed): the push's title, the event's title. Sent only to the friend whose claim it was. No board draws it. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Sprint 12.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushSlotRemovedTitle(String title);

  /// Push, the host took a thing you claimed off the bring list: the host's first name and the thing, as it was written on the list. It always goes, as a cancel does: no notification setting gates it. No board draws it. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Sprint 12.
  ///
  /// In en, this message translates to:
  /// **'{name} took {label} off the bring list.'**
  String pushSlotRemovedBody(String name, String label);

  /// Push, a nudge from the host (event_nudge, by hand: Nudge all on Who hasn't): the push's title, the event's title. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Never an amount: it shows on the lock screen. nudges-1, drawn on V2NudgePush.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushNudgeTitle(String title);

  /// Push, an automatic nudge (event_nudge sent by Rounds itself, before the event's day): the push's title, the event's title and the whole days to its day in its zone, 2 or more (V2NudgePush: “Friendsgiving is in 3 days”). Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Never an amount: it shows on the lock screen. nudges-1, drawn on V2NudgePush.
  ///
  /// In en, this message translates to:
  /// **'{title} is in {days} days'**
  String pushNudgeSoonTitle(String title, String days);

  /// Push, an automatic nudge the day before the event: the push's title. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Never an amount: it shows on the lock screen. nudges-1, drawn on V2NudgePush.
  ///
  /// In en, this message translates to:
  /// **'{title} is tomorrow'**
  String pushNudgeTomorrowTitle(String title);

  /// Push, an automatic nudge on the event's day, before it starts: the push's title. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Never an amount: it shows on the lock screen. nudges-1, drawn on V2NudgePush.
  ///
  /// In en, this message translates to:
  /// **'{title} is today'**
  String pushNudgeTodayTitle(String title);

  /// Push, the host's nudge to someone who hasn't answered: the host's first name (V2NudgePush). Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Never an amount: it shows on the lock screen. nudges-1, drawn on V2NudgePush.
  ///
  /// In en, this message translates to:
  /// **'{name} is checking who’s in. Are you going?'**
  String pushNudgeAnswerBody(String name);

  /// Push, the host's nudge to someone with an unpaid share on one of the event's costs: the host's first name and what the cost was for, as written on it (V2NudgePush: “Caleb sent a reminder about the groceries.”). Never the amount. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Never an amount: it shows on the lock screen. nudges-1, drawn on V2NudgePush.
  ///
  /// In en, this message translates to:
  /// **'{name} sent a reminder about {note}. Open Rounds to see your share.'**
  String pushNudgePayNoteBody(String name, String note);

  /// Push, the host's nudge to someone with unpaid shares on several of the event's costs: the host's first name. Never the amount. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Never an amount: it shows on the lock screen. nudges-1, drawn on V2NudgePush.
  ///
  /// In en, this message translates to:
  /// **'{name} sent a reminder about your share. Open Rounds to see it.'**
  String pushNudgePayBody(String name);

  /// Push, the host's one nudge to someone who hasn't answered and has an unpaid share: the host's first name. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Never an amount: it shows on the lock screen. nudges-1, drawn on V2NudgePush.
  ///
  /// In en, this message translates to:
  /// **'{name} is checking who’s in and about your share. Are you going?'**
  String pushNudgeAnswerAndPayBody(String name);

  /// Push, the host's one nudge to someone with an unpaid share who is coming and bringing nothing: the host's first name (V2NudgePush). Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Never an amount: it shows on the lock screen. nudges-1, drawn on V2NudgePush.
  ///
  /// In en, this message translates to:
  /// **'{name} is checking in about your share and the bring list.'**
  String pushNudgePayAndBringBody(String name);

  /// Push, a nudge to someone coming and bringing nothing, when one thing on the bring list is unclaimed: the thing, as written on the list. By hand or automatic: it names no one. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Never an amount: it shows on the lock screen. nudges-1, drawn on V2NudgePush.
  ///
  /// In en, this message translates to:
  /// **'{label} still needs someone. Can you bring it?'**
  String pushNudgeBringOneBody(String label);

  /// Push, the same with two things unclaimed: both, as written on the list (V2NudgePush: “Cranberry sauce and rolls still need someone.”). Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Never an amount: it shows on the lock screen. nudges-1, drawn on V2NudgePush.
  ///
  /// In en, this message translates to:
  /// **'{label} and {label2} still need someone. Can you bring one?'**
  String pushNudgeBringTwoBody(String label, String label2);

  /// Push, the same with three or more things unclaimed: the first two added, as written on the list. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Never an amount: it shows on the lock screen. nudges-1, drawn on V2NudgePush.
  ///
  /// In en, this message translates to:
  /// **'{label}, {label2} and more still need someone. Can you bring one?'**
  String pushNudgeBringMoreBody(String label, String label2);

  /// Push, an automatic nudge to someone who hasn't answered. Rounds sent it, so it names no one (V2NudgePush). Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Never an amount: it shows on the lock screen. nudges-1, drawn on V2NudgePush.
  ///
  /// In en, this message translates to:
  /// **'You haven’t answered yet. Are you going?'**
  String get pushNudgeAutoAnswerBody;

  /// Push, an automatic nudge to someone with an unpaid share on the event's costs. Names no one, and never the amount. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Never an amount: it shows on the lock screen. nudges-1, drawn on V2NudgePush.
  ///
  /// In en, this message translates to:
  /// **'Your share is still open. Open Rounds to see it.'**
  String get pushNudgeAutoPayBody;

  /// Push, an automatic nudge to someone who hasn't answered and has an unpaid share. Names no one. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Never an amount: it shows on the lock screen. nudges-1, drawn on V2NudgePush.
  ///
  /// In en, this message translates to:
  /// **'You haven’t answered yet, and your share is still open. Are you going?'**
  String get pushNudgeAutoAnswerAndPayBody;

  /// Push, an automatic nudge to someone with an unpaid share who is coming and bringing nothing. Names no one. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. Never an amount: it shows on the lock screen. nudges-1, drawn on V2NudgePush.
  ///
  /// In en, this message translates to:
  /// **'Your share and the bring list are waiting on you. Open Rounds to see them.'**
  String get pushNudgeAutoPayAndBringBody;

  /// Notifications: a new cost you're in (expense_new), the payer's first name in bold. {amount} and {share} are written from the row's amount_cents and share_cents as the money screens write amounts. No board draws it. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{name} added {amount} for {note} at {title}. Your share is {share}.'**
  String inboxExpenseNew(
    String name,
    String amount,
    String note,
    String title,
    String share,
  );

  /// Notifications: the person who owed you marked it paid (balance_paid, side debtor), their first name in bold. {amount} is written from amount_cents. No board draws it. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{name} marked the {amount} they owed you as paid.'**
  String inboxBalancePaidByDebtor(String name, String amount);

  /// Notifications: the person you owed marked it paid (balance_paid, side creditor), their first name in bold. {amount} is written from amount_cents. No board draws it. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{name} marked the {amount} you owed them as paid.'**
  String inboxBalancePaidByCreditor(String name, String amount);

  /// Notifications: a balance nudge (balance_nudge), the nudger's first name in bold (MvpInbox: "Jordan nudged you about $18 for Cabin weekend."). {amount} is written from amount_cents, what you owed them when they nudged. The board's "for Cabin weekend" is left out: a nudge spans every event between you, and its row keeps no event. Sprint 10.
  ///
  /// In en, this message translates to:
  /// **'{name} nudged you about {amount}.'**
  String inboxBalanceNudge(String name, String amount);

  /// Calendar feed's back button, to Settings. MvpCalFeed. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get calendarFeedBack;

  /// Calendar feed's title. MvpCalFeed. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Calendar feed'**
  String get calendarFeedTitle;

  /// The line under Calendar feed's title. MvpCalFeed. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Your {appName} plans in the calendar you already use. It keeps itself up to date.'**
  String calendarFeedIntro(String appName);

  /// The link row's title. MvpCalFeed. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Your private link'**
  String get calendarFeedLinkTitle;

  /// What a screen reader hears for the shortened link, without reading its secret. No board draws it. MvpCalFeed. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Your private calendar link'**
  String get calendarFeedLinkLabel;

  /// What a screen reader hears for the link row's Copy. MvpCalFeed. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Copy your private calendar link'**
  String get calendarFeedCopyLabel;

  /// Opens the phone's own subscribe prompt. MvpCalFeed. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Add to Apple Calendar'**
  String get calendarFeedAddApple;

  /// Opens Google Calendar's add-from-link page. MvpCalFeed. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Add to Google Calendar'**
  String get calendarFeedAddGoogle;

  /// The caption under the two Add buttons, from the build notes. No board draws it. MvpCalFeed. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Google Calendar can take up to a day to show changes.'**
  String get calendarFeedGoogleDelay;

  /// The toast when Add to Apple or Google Calendar couldn't open. No board draws it. MvpCalFeed. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the calendar. Copy the link and add it there instead.'**
  String get calendarFeedOpenFailed;

  /// The heading over what the feed holds. MvpCalFeed. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'What’s in it'**
  String get calendarFeedWhatsIn;

  /// The Events row. MvpCalFeed. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get calendarFeedEvents;

  /// The Events row's second line. MvpCalFeed. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Everything you haven’t said no to.'**
  String get calendarFeedEventsDetail;

  /// The chip on the Events row: events are always in the feed. MvpCalFeed. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Always'**
  String get calendarFeedAlways;

  /// The birthdays switch row, and the switch's name for screen readers. MvpCalFeed. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Friends’ birthdays'**
  String get calendarFeedBirthdays;

  /// The birthdays row's second line. MvpCalFeed. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'One all-day entry each.'**
  String get calendarFeedBirthdaysDetail;

  /// The toast when the birthdays switch couldn't be saved and went back. No board draws it. MvpCalFeed. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save that. Check your connection and try again.'**
  String get calendarFeedBirthdaysFailed;

  /// The caption at the foot of Calendar feed. MvpCalFeed. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Anyone with this link can see your plans, so keep it to yourself.'**
  String get calendarFeedPrivate;

  /// The link at the end of the caption, which asks before making a new link. MvpCalFeed. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Make a new link'**
  String get calendarFeedNewLink;

  /// The sheet's title. MvpCalFeedNew. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Make a new link?'**
  String get calendarFeedNewLinkTitle;

  /// The sheet's line. MvpCalFeedNew. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'The old link stops working right away. Any calendar that uses it stops updating until you add the new one.'**
  String get calendarFeedNewLinkMessage;

  /// The sheet's main button. MvpCalFeedNew. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Make a new link'**
  String get calendarFeedNewLinkConfirm;

  /// The sheet's ghost button. MvpCalFeedNew. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get calendarFeedNewLinkCancel;

  /// The sheet's main button while the new link is made, with the loader. No board draws it. MvpCalFeedNew. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Making a new link'**
  String get calendarFeedNewLinkMaking;

  /// The toast once a new link is made. No board draws it. MvpCalFeedNew. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'New link made. The old one no longer works.'**
  String get calendarFeedNewLinkMade;

  /// The toast when a new link couldn't be made; the old one still works. No board draws it. MvpCalFeedNew. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t make a new link. Check your connection and try again.'**
  String get calendarFeedNewLinkFailed;

  /// Calendar feed's error state title. No board draws it. MvpCalFeed. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your calendar feed'**
  String get calendarFeedLoadFailedTitle;

  /// Calendar feed's error state message. No board draws it. MvpCalFeed. Sprint 11.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get calendarFeedLoadFailedMessage;

  /// Settings (MvpSettings): the large title, and the screen's name for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Settings (MvpSettings): the back button's word, naming Your profile under it.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get settingsBack;

  /// Settings (MvpSettings): the heading over the four switches.
  ///
  /// In en, this message translates to:
  /// **'Notify me about'**
  String get settingsNotifyHeading;

  /// Settings (MvpSettings): the first switch's title.
  ///
  /// In en, this message translates to:
  /// **'Event reminders'**
  String get settingsEventReminders;

  /// Settings (MvpSettings): the line under Event reminders.
  ///
  /// In en, this message translates to:
  /// **'Before plans you’re going to.'**
  String get settingsEventRemindersDetail;

  /// Settings (MvpSettings): the second switch's title.
  ///
  /// In en, this message translates to:
  /// **'RSVP nudges'**
  String get settingsRsvpNudges;

  /// Settings (MvpSettings): the line under RSVP nudges.
  ///
  /// In en, this message translates to:
  /// **'When a host is waiting on your answer.'**
  String get settingsRsvpNudgesDetail;

  /// Settings (MvpSettings): the third switch's title.
  ///
  /// In en, this message translates to:
  /// **'Chat messages'**
  String get settingsChatMessages;

  /// Settings (MvpSettings): the line under Chat messages.
  ///
  /// In en, this message translates to:
  /// **'New messages in an event’s chat.'**
  String get settingsChatMessagesDetail;

  /// Settings (MvpSettings): the fourth switch's title. Covers the balance nudge and paid you back (Sprint 11, decision 4).
  ///
  /// In en, this message translates to:
  /// **'Balance reminders'**
  String get settingsBalanceReminders;

  /// Settings (MvpSettings): the line under Balance reminders.
  ///
  /// In en, this message translates to:
  /// **'When you owe, or someone pays you.'**
  String get settingsBalanceRemindersDetail;

  /// Settings (MvpSettings): the heading over the three reminder time tiles.
  ///
  /// In en, this message translates to:
  /// **'Remind me before an event'**
  String get settingsLeadHeading;

  /// Settings (MvpSettings): what a screen reader calls the three reminder time tiles together.
  ///
  /// In en, this message translates to:
  /// **'Reminder times'**
  String get settingsLeadLabel;

  /// Settings (MvpSettings): the reminder time tile for a week before an event.
  ///
  /// In en, this message translates to:
  /// **'1 week'**
  String get settingsLeadWeek;

  /// Settings (MvpSettings): the reminder time tile for a day before an event.
  ///
  /// In en, this message translates to:
  /// **'1 day'**
  String get settingsLeadDay;

  /// Settings (MvpSettings): the reminder time tile for two hours before an event.
  ///
  /// In en, this message translates to:
  /// **'2 hours'**
  String get settingsLeadHours;

  /// Settings: the heading over the Appearance switch (Caleb, Dec 5; no board).
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearanceHeading;

  /// Settings, Appearance: follow the phone's light or dark setting. The default.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get settingsAppearanceAutomatic;

  /// Settings, Appearance: always the light theme.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsAppearanceLight;

  /// Settings, Appearance: always the dark theme.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsAppearanceDark;

  /// Settings, Appearance: the footnote under the switch.
  ///
  /// In en, this message translates to:
  /// **'Automatic matches your phone.'**
  String get settingsAppearanceNote;

  /// Settings: the row under Appearance that opens the app icon picker, over the name of the icon on now (V2SettingsAppIcon). Only on iPhone. Rounds+ piece 2, Part B: the picker's own words go under this one, all starting appIcon.
  ///
  /// In en, this message translates to:
  /// **'App icon'**
  String get settingsAppIcon;

  /// The app icon picker's back button, to Settings (V2AppIconPick). plus-2 Part B.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get appIconBack;

  /// The app icon picker's title (V2AppIconPick). plus-2 Part B.
  ///
  /// In en, this message translates to:
  /// **'App icon'**
  String get appIconTitle;

  /// The line under the app icon picker's title (V2AppIconPick). {appName} is the app's name, from the app config. plus-2 Part B.
  ///
  /// In en, this message translates to:
  /// **'How {appName} looks on your Home Screen. Only your phone changes.'**
  String appIconIntro(String appName);

  /// The icon every phone starts with, in the app icon picker and under App icon in Settings (V2AppIconPick, V2SettingsAppIcon). plus-2 Part B.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get appIconStandard;

  /// Under Standard in the app icon picker (V2AppIconPick). plus-2 Part B.
  ///
  /// In en, this message translates to:
  /// **'The one everyone has'**
  String get appIconStandardDetail;

  /// One of the five app icons that come with Rounds+ (V2AppIconPick). plus-2 Part B.
  ///
  /// In en, this message translates to:
  /// **'Coral'**
  String get appIconCoral;

  /// One of the five app icons that come with Rounds+ (V2AppIconPick). plus-2 Part B.
  ///
  /// In en, this message translates to:
  /// **'Mono'**
  String get appIconMono;

  /// One of the five app icons that come with Rounds+ (V2AppIconPick). plus-2 Part B.
  ///
  /// In en, this message translates to:
  /// **'Party'**
  String get appIconParty;

  /// One of the five app icons that come with Rounds+ (V2AppIconPick). plus-2 Part B.
  ///
  /// In en, this message translates to:
  /// **'Daylight'**
  String get appIconDaylight;

  /// One of the five app icons that come with Rounds+ (V2AppIconPick). plus-2 Part B.
  ///
  /// In en, this message translates to:
  /// **'Midnight'**
  String get appIconMidnight;

  /// What a screen reader hears for the icon the phone wears now, in the app icon picker (V2AppIconPick). {name} is the icon's name. plus-2 Part B.
  ///
  /// In en, this message translates to:
  /// **'{name}, on now'**
  String appIconOnNow(String name);

  /// Under the list in the app icon picker, for a person in a group with Rounds+ (V2AppIconPick). {group} is that group's name. plus-2 Part B.
  ///
  /// In en, this message translates to:
  /// **'All but Standard come with Rounds+ in {group}. If it ends, your icon goes back to Standard.'**
  String appIconFoot(String group);

  /// The toast when the phone refuses to change the app icon, beside Retry (Motion 63, build notes). plus-2 Part B.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t change your icon.'**
  String get appIconFailed;

  /// The app icon picker when it can't ask whether the person has Rounds+: the error state's title. plus-2 Part B.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your icons'**
  String get appIconLoadFailedTitle;

  /// The app icon picker when it can't ask whether the person has Rounds+: the error state's message. plus-2 Part B.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get appIconLoadFailedMessage;

  /// Settings (MvpSettings): the row that opens Calendar feed (MvpCalFeed).
  ///
  /// In en, this message translates to:
  /// **'Calendar feed'**
  String get settingsCalendarFeed;

  /// Settings (MvpSettings): the line under Calendar feed.
  ///
  /// In en, this message translates to:
  /// **'See your plans in Apple or Google Calendar.'**
  String get settingsCalendarFeedDetail;

  /// Settings (MvpSettings): the row that writes an email to the team. Hidden until the app config has an address (Sprint 11, decision 8).
  ///
  /// In en, this message translates to:
  /// **'Help and contact'**
  String get settingsHelp;

  /// Settings (MvpSettings): the line under Help and contact. {appName} is the app config's name.
  ///
  /// In en, this message translates to:
  /// **'Email the {appName} team.'**
  String settingsHelpDetail(String appName);

  /// Settings (MvpSettings): the row that opens the privacy policy page, above Terms. Hidden until the domain exists (Sprint 17.6).
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get settingsPrivacy;

  /// Settings (MvpSettings): the row that opens the terms of use page. Read "Terms and privacy" until Sprint 17.6 gave the privacy policy its own row. Hidden until the domain exists (Sprint 11, decision 1).
  ///
  /// In en, this message translates to:
  /// **'Terms'**
  String get settingsTerms;

  /// Settings (MvpSettings): the problem toast when the phone can't open the email, the privacy policy or the terms page.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open that.'**
  String get settingsOpenFailed;

  /// Settings (MvpSettings): the row that opens the Sign out sheet (MvpSettingsSignOut).
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get settingsSignOut;

  /// Settings (MvpSettings): the red row that opens the Delete account sheet (MvpSettingsDelete).
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get settingsDeleteAccount;

  /// Settings (MvpSettingsEnd): the line at the end when the account has no email. {appName} is the app config's name.
  ///
  /// In en, this message translates to:
  /// **'{appName} {version}'**
  String settingsFooter(String appName, String version);

  /// Settings (MvpSettingsEnd): the line at the end. {appName} is the app config's name.
  ///
  /// In en, this message translates to:
  /// **'{appName} {version} · signed in as {email}'**
  String settingsFooterSignedIn(String appName, String version, String email);

  /// Settings (MvpSettingsOff): the banner's title while the phone has notifications off. {appName} is the app config's name.
  ///
  /// In en, this message translates to:
  /// **'Pushes are off for {appName}'**
  String settingsPushesOffTitle(String appName);

  /// Settings (MvpSettingsOff): the banner's line.
  ///
  /// In en, this message translates to:
  /// **'Your choices below are kept for when you turn them on.'**
  String get settingsPushesOffDetail;

  /// Settings (MvpSettingsOff): the banner's button. Shows the phone's prompt if it can, else opens the phone's Settings (Sprint 11, decision 9).
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get settingsPushesTurnOn;

  /// Settings (MvpSettings): the problem toast when a switch or reminder time can't be saved; it is put back.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save that change.'**
  String get settingsSaveFailed;

  /// Settings (MvpSettings): the offline banner's end while the switches and times are off.
  ///
  /// In en, this message translates to:
  /// **'Change these when you’re back'**
  String get settingsOfflineDetail;

  /// Settings (MvpSettings): the section error in place of the switches.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your choices'**
  String get settingsPrefsLoadFailedTitle;

  /// Settings (MvpSettings): the section error's line.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get settingsPrefsLoadFailedMessage;

  /// Sign out sheet (MvpSettingsSignOut): the title.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get settingsSignOutTitle;

  /// Sign out sheet (MvpSettingsSignOut): the line, while Sign in with Apple is on.
  ///
  /// In en, this message translates to:
  /// **'Nothing is deleted. You’ll sign back in with your email or with Apple.'**
  String get settingsSignOutBody;

  /// Sign out sheet (MvpSettingsSignOut): the line while Sign in with Apple is off (Sprint 11).
  ///
  /// In en, this message translates to:
  /// **'Nothing is deleted. You’ll sign back in with your email.'**
  String get settingsSignOutBodyEmail;

  /// Sign out sheet (MvpSettingsSignOut): the button that signs out.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get settingsSignOutConfirm;

  /// Settings: the problem toast when signing out fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t sign out. You’re still signed in.'**
  String get settingsSignOutFailed;

  /// Settings' sheets (MvpSettingsSignOut, MvpSettingsDelete): the button that closes the sheet.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get settingsCancel;

  /// Delete account sheet (MvpSettingsDelete): the title.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get settingsDeleteTitle;

  /// Delete account sheet (MvpSettingsDelete): the line. {group} is the group's name.
  ///
  /// In en, this message translates to:
  /// **'Your profile, pay links, RSVPs and chat messages are removed and you leave {group}. Anything you owe or are owed stays on the group’s books until it’s settled. This can’t be undone.'**
  String settingsDeleteBody(String group);

  /// Settings: the Delete account sheet's line for an owner who is their group's only member, so the group goes too (Sprint 13, decision 27). No board.
  ///
  /// In en, this message translates to:
  /// **'Your profile, pay links, RSVPs and chat messages are removed, and {group} is deleted with its plans, chat and costs, since nobody else is in it. This can’t be undone.'**
  String settingsDeleteBodySoleOwner(String group);

  /// Delete account sheet (MvpSettingsDelete): the red button.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get settingsDeleteConfirm;

  /// Delete account sheet (MvpSettingsDelete): the red button while the account is deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleting account'**
  String get settingsDeleting;

  /// Settings: the problem toast when the account can't be deleted.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t delete your account. Nothing was removed.'**
  String get settingsDeleteFailed;

  /// The owner's Delete account sheet (no board; Sprint 11): the title. {group} is the group's name.
  ///
  /// In en, this message translates to:
  /// **'Give {group} to someone else first'**
  String settingsOwnerTitle(String group);

  /// The owner's Delete account sheet (no board; Sprint 11): the line. {group} is the group's name.
  ///
  /// In en, this message translates to:
  /// **'You own {group}. Transfer it in the group’s settings, then you can delete your account.'**
  String settingsOwnerBody(String group);

  /// The owner's Delete account sheet (no board; Sprint 11): the button to Group settings (MvpManage).
  ///
  /// In en, this message translates to:
  /// **'Open group settings'**
  String get settingsOwnerConfirm;

  /// Your profile (MvpYou). Sprint 11. The top bar's word on the right that opens Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get youEdit;

  /// Your profile (MvpYou). Sprint 11. The heading over your pay links; also Edit profile's (MvpYouEdit).
  ///
  /// In en, this message translates to:
  /// **'How friends pay you'**
  String get youPayHeading;

  /// Your profile (MvpYou). Sprint 11. Under a pay app you haven't added.
  ///
  /// In en, this message translates to:
  /// **'Not added'**
  String get youPayNotAdded;

  /// Your profile (MvpYou). Sprint 11. The small button on a pay app you haven't added; opens Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get youPayAdd;

  /// Your profile (MvpYou). Sprint 11. Under your group's name: how many are in it and who owns it (8 members · Jordan owns it).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Just you so far} other{{count} members}} · {owner} owns it'**
  String youGroupLine(int count, String owner);

  /// Your profile (MvpYou). Sprint 11. Under your group's name when you own it.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Just you so far} other{{count} members}} · You own it'**
  String youGroupLineYours(int count);

  /// Your profile (MvpYou). Sprint 11. The row that opens Settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get youSettings;

  /// Your profile (MvpYou). Sprint 11. Under Settings: what is in it.
  ///
  /// In en, this message translates to:
  /// **'Notifications, calendar feed, account'**
  String get youSettingsDetail;

  /// Your profile (MvpYou). Sprint 11. The title when your profile can't be read.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your profile'**
  String get youLoadFailedTitle;

  /// Your profile (MvpYou). Sprint 11. The line under the title when your profile can't be read.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get youLoadFailedMessage;

  /// Edit profile (MvpYouEdit). Sprint 11. The top bar's title.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfileTitle;

  /// Edit profile (MvpYouEdit). Sprint 11. The top bar's confirming word.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get editProfileSave;

  /// Edit profile (MvpYouEdit). Sprint 11. The top bar's word while the profile saves.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get editProfileSaving;

  /// Edit profile (MvpYouEdit). Sprint 11. The avatar's name for screen readers: it opens the phone's photo choices.
  ///
  /// In en, this message translates to:
  /// **'Change your photo'**
  String get editProfilePhotoLabel;

  /// Edit profile (MvpYouEdit). Sprint 11. The switch's row: whether your group is told about your birthday.
  ///
  /// In en, this message translates to:
  /// **'Birthday reminders'**
  String get editProfileRemindersTitle;

  /// Edit profile (MvpYouEdit). Sprint 11. Under Birthday reminders.
  ///
  /// In en, this message translates to:
  /// **'Your group gets a heads-up a week before.'**
  String get editProfileRemindersDetail;

  /// Edit profile (MvpYouEdit). Sprint 11. The line under the pay links.
  ///
  /// In en, this message translates to:
  /// **'Only people in your group can see these.'**
  String get editProfilePayNote;

  /// Edit profile (MvpYouEdit). Sprint 11. The problem toast when Save fails; it has Retry.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your profile. Check your connection and try again.'**
  String get editProfileSaveFailed;

  /// Edit profile (MvpYouEdit). Sprint 11. The title when the form's values can't be read.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your profile'**
  String get editProfileLoadFailedTitle;

  /// Edit profile (MvpYouEdit). Sprint 11. The line under the title when the form's values can't be read.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get editProfileLoadFailedMessage;

  /// Bring list (MvpBring). Sprint 12. The screen's title.
  ///
  /// In en, this message translates to:
  /// **'Bring list'**
  String get bringTitle;

  /// Bring list (MvpBring). Sprint 12. The line under the title while the list is empty (MvpBringEmpty).
  ///
  /// In en, this message translates to:
  /// **'Add what’s needed. Anyone can, and friends each claim one thing.'**
  String get bringLineEmpty;

  /// Bring list (MvpBring). Sprint 12. The line under the title for a friend who hasn't claimed anything.
  ///
  /// In en, this message translates to:
  /// **'{claimed} of {total} claimed. One thing each, so it all gets covered.'**
  String bringLine(int claimed, int total);

  /// Bring list (MvpBring). Sprint 12. The line under the title once you claim something; label is the thing as it was typed (MvpBringMine).
  ///
  /// In en, this message translates to:
  /// **'{claimed} of {total} claimed. You’re bringing {label}.'**
  String bringLineMine(int claimed, int total, String label);

  /// Bring list (MvpBring). Sprint 12. The line under the title for the host (MvpBringHost).
  ///
  /// In en, this message translates to:
  /// **'{claimed} of {total} claimed. You’re hosting, so you can remove anything.'**
  String bringLineHost(int claimed, int total);

  /// Bring list (MvpBring). Sprint 12. The note under the tiles for a friend who hasn't claimed anything.
  ///
  /// In en, this message translates to:
  /// **'Anyone can add something. You can take back what you added until a friend claims it.'**
  String get bringFoot;

  /// Bring list (MvpBring). Sprint 12. The note under the tiles once you claim something (MvpBringMine).
  ///
  /// In en, this message translates to:
  /// **'One thing each. Undo yours if you’d rather bring something else.'**
  String get bringFootMine;

  /// Bring list (MvpBring). Sprint 12. The note under the tiles for the host (MvpBringHost).
  ///
  /// In en, this message translates to:
  /// **'Removing something a friend has claimed tells them.'**
  String get bringFootHost;

  /// Bring list (MvpBring). Sprint 12. The empty state's heading (MvpBringEmpty).
  ///
  /// In en, this message translates to:
  /// **'Nothing on the list yet'**
  String get bringEmptyTitle;

  /// Bring list (MvpBring). Sprint 12. The note under the empty state's heading (MvpBringEmpty).
  ///
  /// In en, this message translates to:
  /// **'Turkey, two sides, dessert, drinks. Or a ride, or a board game.'**
  String get bringEmptyFoot;

  /// Bring list (MvpBring). Sprint 12. The Add tile at the end of the tiles.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get bringAdd;

  /// Bring list (MvpBring). Sprint 12. The hint in the Add field tile (MvpBringEmpty).
  ///
  /// In en, this message translates to:
  /// **'What’s needed?'**
  String get bringAddHint;

  /// Bring list (MvpBring). Sprint 12. The note under the Add field tile's hint (MvpBringEmpty).
  ///
  /// In en, this message translates to:
  /// **'Type it, then press return.'**
  String get bringAddNote;

  /// Bring list (MvpBring). Sprint 12. The ask-first sheet's title when the host removes something a friend claimed.
  ///
  /// In en, this message translates to:
  /// **'Remove {label}?'**
  String bringRemoveTitle(String label);

  /// Bring list (MvpBring). Sprint 12. The ask-first sheet's line: the friend who claimed it is told.
  ///
  /// In en, this message translates to:
  /// **'{name} will be told.'**
  String bringRemoveBody(String name);

  /// Bring list (MvpBring). Sprint 12. The ask-first sheet's line when the friend who claimed it isn't in the group any more.
  ///
  /// In en, this message translates to:
  /// **'Whoever claimed it will be told.'**
  String get bringRemoveBodySomeone;

  /// Bring list (MvpBring). Sprint 12. The ask-first sheet's destructive button.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get bringRemoveConfirm;

  /// Bring list (MvpBring). Sprint 12. The ask-first sheet's button that keeps the thing.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get bringRemoveKeep;

  /// Bring list (MvpBring). Sprint 12. Toast: you tried to claim a second thing.
  ///
  /// In en, this message translates to:
  /// **'You’re already bringing something. Undo it first.'**
  String get bringAlreadyClaimed;

  /// Bring list (MvpBring). Sprint 12. Toast: the bring list was switched off.
  ///
  /// In en, this message translates to:
  /// **'The host switched the bring list off.'**
  String get bringOff;

  /// Bring list (MvpBring). Sprint 12. Toast: the event was cancelled.
  ///
  /// In en, this message translates to:
  /// **'This event was cancelled.'**
  String get bringCancelled;

  /// Bring list (MvpBring). Sprint 12. Toast: the thing was removed.
  ///
  /// In en, this message translates to:
  /// **'That’s no longer on the list.'**
  String get bringGone;

  /// Bring list (MvpBring). Sprint 12. Toast: a friend claimed what you added, so only the host can remove it.
  ///
  /// In en, this message translates to:
  /// **'Only the host can remove that now.'**
  String get bringNotYours;

  /// Bring list (MvpBring). Sprint 12. Toast: the list holds as many things as it can.
  ///
  /// In en, this message translates to:
  /// **'The list is full.'**
  String get bringFull;

  /// Bring list (MvpBring). Sprint 12. Toast: the thing's name is too long.
  ///
  /// In en, this message translates to:
  /// **'That’s too long for the list.'**
  String get bringBadLabel;

  /// Bring list (MvpBring). Sprint 12. The error state's heading when its first load failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the bring list'**
  String get bringLoadFailedTitle;

  /// Bring list (MvpBring). Sprint 12. The error state's line when its first load failed.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again. Nothing has been lost.'**
  String get bringLoadFailedMessage;

  /// Bring list (MvpBring). Sprint 12. The heading when the host has switched the bring list off for this event.
  ///
  /// In en, this message translates to:
  /// **'The bring list is off'**
  String get bringOffTitle;

  /// Bring list (MvpBring). Sprint 12. The line when the host has switched the bring list off for this event.
  ///
  /// In en, this message translates to:
  /// **'The host switched it off for this event.'**
  String get bringOffMessage;

  /// Bring list (MvpBring). Sprint 12. The heading when the event isn't there or the signed-in person can't see it.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t find this bring list'**
  String get bringNotFoundTitle;

  /// Bring list (MvpBring). Sprint 12. The line when the event isn't there or the signed-in person can't see it.
  ///
  /// In en, this message translates to:
  /// **'It may be for a group you’re not in any more.'**
  String get bringNotFoundMessage;

  /// Bring list (MvpBring). Sprint 12. The heading when the event was cancelled.
  ///
  /// In en, this message translates to:
  /// **'This event was cancelled'**
  String get bringCancelledTitle;

  /// Bring list (MvpBring). Sprint 12. The line when the event was cancelled.
  ///
  /// In en, this message translates to:
  /// **'Its bring list went with it.'**
  String get bringCancelledMessage;

  /// Invite link: the line over the group's name: who made the invite (MvpInvite). Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'{name} invited you to'**
  String invitePreviewInvitedBy(String name);

  /// Invite link: the line beside the faces: how many are in the group, the inviter included (MvpInvite). Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 friend is already here} other{{count} friends are already here}}'**
  String invitePreviewMembers(int count);

  /// Invite link: the label over the group's next plan, shown in capitals (MvpInvite). Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get invitePreviewUpNext;

  /// Invite link: the plan's weekday at the start of its line: Sat · 5 PM · Jordan’s (MvpInvite). Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String invitePreviewWeekday(DateTime day);

  /// Invite link: the main button (MvpInvite). Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'Join {group}'**
  String invitePreviewJoin(String group);

  /// Invite link: the line under Join for someone not signed in (MvpInvite). Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'You’ll make a quick account first. It takes about a minute.'**
  String get invitePreviewAccountFirst;

  /// Invite link: the heading of the sheet Join opens (MvpInviteSheet). Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'Make your account'**
  String get invitePreviewSheetTitle;

  /// Invite link: the line under the sheet's heading (MvpInviteSheet). Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'Then you’re in {group}.'**
  String invitePreviewSheetSubtitle(String group);

  /// Invite link: the sheet's main button (MvpInviteSheet). Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'Continue with email'**
  String get invitePreviewSheetEmail;

  /// Invite link: the sheet's last line, shown only once the app has a terms page; {terms} is the link (MvpInviteSheet). Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'By continuing you agree to the {terms}.'**
  String invitePreviewSheetTerms(String terms);

  /// Invite link: the link in the sheet's last line, which opens the terms page (MvpInviteSheet). Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'Terms and Privacy Policy'**
  String get invitePreviewSheetTermsLink;

  /// Invite link: the heading when the code has run out, was replaced, or isn't an invite at all (MvpInviteExpired). Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'This invite has expired'**
  String get invitePreviewExpiredTitle;

  /// Invite link: the line under the heading, with who made the invite, for someone not in a group yet (MvpInviteExpired). Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'Ask {name} for a new link. If you have a code instead, you can type it in.'**
  String invitePreviewExpiredAsk(String name);

  /// Invite link: the line under the heading when nobody is known to have made the invite, for someone not in a group yet (MvpInviteExpired). Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'Ask whoever sent it for a new link. If you have a code instead, you can type it in.'**
  String get invitePreviewExpiredAskNoName;

  /// Invite link: the line under the heading for someone already in a group, who has no code to type (MvpInviteExpired). Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'Ask {name} for a new link.'**
  String invitePreviewExpiredAskInGroup(String name);

  /// Invite link: the line under the heading for someone already in a group, when nobody is known to have made the invite (MvpInviteExpired). Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'Ask whoever sent it for a new link.'**
  String get invitePreviewExpiredAskNoNameInGroup;

  /// Invite link: the button to type an invite code instead (MvpInviteExpired). Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'Enter a code'**
  String get invitePreviewEnterCode;

  /// Invite link: the quiet button that leaves the invite; {app} is the app's name (MvpInviteExpired). Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'Go to {app}'**
  String invitePreviewGoToApp(String app);

  /// Invite link: the heading when the invite is for the group you are in, or you are in another (MvpInviteMember). Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'You’re already in {group}'**
  String invitePreviewMemberTitle(String group);

  /// Invite link: the line under the heading when the invite is for the group you are in (MvpInviteMember). Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'This invite is for a group you’ve joined. Nothing else to do.'**
  String get invitePreviewMemberMessage;

  /// Invite link: the line under the heading when the invite is for another group than yours (Sprint 13, decision 6); {app} is the app's name. Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'{app} is one group at a time, so this invite can’t add you to another.'**
  String invitePreviewOtherGroupMessage(String app);

  /// Invite link: the button to your group's Home (MvpInviteMember). Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'Open {group}'**
  String invitePreviewOpenGroup(String group);

  /// Invite link: the error state's heading when the invite couldn't be looked at. Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open this invite'**
  String get invitePreviewLoadFailedTitle;

  /// Invite link: the error state's line when the invite couldn't be looked at. Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get invitePreviewLoadFailedMessage;

  /// Invite link: the error state's heading when this network has tried too many wrong codes lately. Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'Too many tries'**
  String get invitePreviewTooManyTitle;

  /// Invite link: the error state's line when this network has tried too many wrong codes lately. Sprint 13.
  ///
  /// In en, this message translates to:
  /// **'Wait a few minutes, then try again.'**
  String get invitePreviewTooManyMessage;

  /// The joining place (no board). Sprint 13. Error state when the invite someone tapped Join on couldn't be used because the server couldn't be reached.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t join the group'**
  String get inviteJoiningFailedTitle;

  /// The joining place's error state line under inviteJoiningFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again. Your invite is still here.'**
  String get inviteJoiningFailedMessage;

  /// Group selector pill in the top bar: its screen reader label. Sprint 16.
  ///
  /// In en, this message translates to:
  /// **'{name}. Switch group'**
  String groupSelectorLabel(String name);

  /// Group selector menu: its screen reader label. Sprint 16.
  ///
  /// In en, this message translates to:
  /// **'Switch group'**
  String get groupSelectorMenuLabel;

  /// Group selector menu: the screen reader label of the scrim that closes it. Sprint 16.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get groupSelectorClose;

  /// Group selector menu: the heading over the groups. Sprint 16.
  ///
  /// In en, this message translates to:
  /// **'Your groups'**
  String get groupSelectorYourGroups;

  /// Group selector menu row: the group's next event and its day. Sprint 16.
  ///
  /// In en, this message translates to:
  /// **'Next: {title} · {day}'**
  String groupSelectorNext(String title, String day);

  /// Group selector menu row: the group's next event when it has no day yet. Sprint 16.
  ///
  /// In en, this message translates to:
  /// **'Next: {title}'**
  String groupSelectorNextNoDay(String title);

  /// Group selector menu row: the group has no upcoming event. Sprint 16.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned'**
  String get groupSelectorNothingPlanned;

  /// Group selector menu row: the badge's screen reader label. Sprint 16.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} waiting on you}}'**
  String groupSelectorWaiting(int count);

  /// Group selector menu row: the current group's tick, for the screen reader. Sprint 16.
  ///
  /// In en, this message translates to:
  /// **'You are here'**
  String get groupSelectorYouAreHere;

  /// Group selector menu: the button at the bottom. Sprint 16.
  ///
  /// In en, this message translates to:
  /// **'Start or join a group'**
  String get groupSelectorStartOrJoin;

  /// Notifications: a row's meta line, its group's name then when it came (V2Inbox: “The Usuals · 2 hours ago”), Sprint 16.
  ///
  /// In en, this message translates to:
  /// **'{group} · {when}'**
  String inboxGroupAndWhen(String group, String when);

  /// Start or join another group: the top bar's title, beside Cancel (V2GroupAdd), Sprint 16.
  ///
  /// In en, this message translates to:
  /// **'Add a group'**
  String get groupAddTitle;

  /// Start or join another group: the heading (V2GroupAdd), Sprint 16.
  ///
  /// In en, this message translates to:
  /// **'Join or start another group'**
  String get groupAddHeading;

  /// Start or join another group: the line under the heading (V2GroupAdd), Sprint 16.
  ///
  /// In en, this message translates to:
  /// **'Join the group a friend already made, or start your own. You stay in the groups you’re already in.'**
  String get groupAddNote;

  /// Invite link opened by someone already in a group: the title (V2InviteJoin: “Join Work Friends?”), Sprint 16.
  ///
  /// In en, this message translates to:
  /// **'Join {group}?'**
  String inviteJoinTitle(String group);

  /// Invite link opened by someone already in a group: who invited them, how many are in it, and the group they stay in (V2InviteJoin), Sprint 16.
  ///
  /// In en, this message translates to:
  /// **'{inviter} invited you. {count, plural, =1{1 member} other{{count} members}}. You’ll stay in {current} too.'**
  String inviteJoinMessage(String inviter, int count, String current);

  /// Invite link opened by someone already in a group: in place of the message when Join couldn't reach the server, Sprint 16.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t join {group}. Check your connection and try again.'**
  String inviteJoinFailed(String group);

  /// Invite link opened by someone already in a group: the quiet button that goes back to their group without joining (V2InviteJoin), Sprint 16.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get inviteJoinNotNow;

  /// Group settings (V2ManageMute). Sprint 16. The switch row above Leave group.
  ///
  /// In en, this message translates to:
  /// **'Mute this group'**
  String get manageMuteTitle;

  /// Group settings (V2ManageMute). Sprint 16. Under Mute this group. Notifications 1 (notify-1): says what still gets through a mute, the always list (a mention, and a change or cancel of a plan the person said Going or Maybe to).
  ///
  /// In en, this message translates to:
  /// **'From {groupName}, only mentions and changes to plans you’re going to. It all shows in the bell.'**
  String manageMuteDetail(String groupName);

  /// Group settings. Sprint 16. The problem toast when Mute this group didn't save; the switch has gone back. No board words it.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t change that. Check your connection and try again.'**
  String get manageMuteFailed;

  /// nudges-1 Part C. Group settings (V2NudgeDown). The switch row under Mute this group; on means nudges come.
  ///
  /// In en, this message translates to:
  /// **'Nudges'**
  String get manageNudgesTitle;

  /// nudges-1 Part C. Group settings (V2NudgeDown). Under Nudges.
  ///
  /// In en, this message translates to:
  /// **'Asks to answer, pay or bring something. Event reminders still come.'**
  String get manageNudgesDetail;

  /// nudges-1 Part C. Group settings. The problem toast when the Nudges switch didn't save; the switch has gone back. No board words it.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t change that. Check your connection and try again.'**
  String get manageNudgesFailed;

  /// nudges-1 Part C. Who hasn't (V2NudgeAuto). The row's title and the sheet's title.
  ///
  /// In en, this message translates to:
  /// **'Automatic nudges'**
  String get autoNudgesTitle;

  /// nudges-1 Part C. Who hasn't (V2NudgeWho). The Automatic nudges row's line while nothing is switched on.
  ///
  /// In en, this message translates to:
  /// **'Off. {appName} can ask for you.'**
  String autoNudgesOff(String appName);

  /// nudges-1 Part C. Who hasn't (V2NudgeAuto). The Automatic nudges row's line once something is on: what Rounds asks about (autoNudgesWhat) and its pace (autoNudgesPaceWords).
  ///
  /// In en, this message translates to:
  /// **'On. {what}, {pace} at most.'**
  String autoNudgesOn(String what, String pace);

  /// nudges-1 Part C. Who hasn't (V2NudgeAuto). What is switched on, for autoNudgesOn: a answers, p payments, b the bring list, in that order.
  ///
  /// In en, this message translates to:
  /// **'{asks, select, a{Answers} p{Payments} b{The bring list} ap{Answers and payments} ab{Answers and the bring list} pb{Payments and the bring list} other{Answers, payments and the bring list}}'**
  String autoNudgesWhat(String asks);

  /// nudges-1 Part C. Who hasn't (V2NudgeAuto). The pace in the row's line, for autoNudgesOn, by its days: 1, 2 or 7.
  ///
  /// In en, this message translates to:
  /// **'{days, select, 1{once a day} 7{once a week} other{every 2 days}}'**
  String autoNudgesPaceWords(String days);

  /// nudges-1 Part C. Who hasn't. The Automatic nudges row's line when its choices couldn't be read. No board words it.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this. Tap to try again.'**
  String get autoNudgesLoadFailed;

  /// nudges-1 Part C. Automatic nudges sheet (V2NudgeAuto). Under its title.
  ///
  /// In en, this message translates to:
  /// **'{appName} asks for you, for {title} only.'**
  String autoNudgesSheetNote(String appName, String title);

  /// nudges-1 Part C. Automatic nudges sheet (V2NudgeAuto). What a screen reader calls the three switches together.
  ///
  /// In en, this message translates to:
  /// **'What {appName} asks about'**
  String autoNudgesAsksLabel(String appName);

  /// nudges-1 Part C. Automatic nudges sheet (V2NudgeAuto). The first switch.
  ///
  /// In en, this message translates to:
  /// **'Answers'**
  String get autoNudgesAnswers;

  /// nudges-1 Part C. Automatic nudges sheet (V2NudgeAuto). Under Answers.
  ///
  /// In en, this message translates to:
  /// **'People who haven’t said if they’re coming'**
  String get autoNudgesAnswersNote;

  /// nudges-1 Part C. Automatic nudges sheet (V2NudgeAuto). The second switch.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get autoNudgesPayments;

  /// nudges-1 Part C. Automatic nudges sheet (V2NudgeAuto). Under Payments.
  ///
  /// In en, this message translates to:
  /// **'People who still owe for this event'**
  String get autoNudgesPaymentsNote;

  /// nudges-1 Part C. Automatic nudges sheet (V2NudgeAuto). The third switch.
  ///
  /// In en, this message translates to:
  /// **'The bring list'**
  String get autoNudgesBring;

  /// nudges-1 Part C. Automatic nudges sheet (V2NudgeAuto). Under The bring list.
  ///
  /// In en, this message translates to:
  /// **'While things still need someone'**
  String get autoNudgesBringNote;

  /// nudges-1 Part C. Automatic nudges sheet (V2NudgeAuto). The heading over the three paces.
  ///
  /// In en, this message translates to:
  /// **'How often at most'**
  String get autoNudgesPaceHeading;

  /// nudges-1 Part C. Automatic nudges sheet (V2NudgeAuto). The first pace.
  ///
  /// In en, this message translates to:
  /// **'Once a day'**
  String get autoNudgesDaily;

  /// nudges-1 Part C. Automatic nudges sheet (V2NudgeAuto). Under Once a day.
  ///
  /// In en, this message translates to:
  /// **'The most {appName} will ask'**
  String autoNudgesDailyNote(String appName);

  /// nudges-1 Part C. Automatic nudges sheet (V2NudgeAuto). The second pace, picked at first.
  ///
  /// In en, this message translates to:
  /// **'Every 2 days'**
  String get autoNudgesEveryTwoDays;

  /// nudges-1 Part C. Automatic nudges sheet (V2NudgeAuto). Under Every 2 days.
  ///
  /// In en, this message translates to:
  /// **'A gentler pace'**
  String get autoNudgesEveryTwoDaysNote;

  /// nudges-1 Part C. Automatic nudges sheet (V2NudgeAuto). The third pace.
  ///
  /// In en, this message translates to:
  /// **'Once a week'**
  String get autoNudgesWeekly;

  /// nudges-1 Part C. Automatic nudges sheet (V2NudgeAuto). Under Once a week.
  ///
  /// In en, this message translates to:
  /// **'For plans that are far off'**
  String get autoNudgesWeeklyNote;

  /// nudges-1 Part C. Automatic nudges sheet (V2NudgeAuto). What a screen reader hears for the tick on the pace picked.
  ///
  /// In en, this message translates to:
  /// **'Picked'**
  String get autoNudgesPicked;

  /// nudges-1 Part C. Automatic nudges sheet (V2NudgeAuto). The last line.
  ///
  /// In en, this message translates to:
  /// **'Three asks at most for each thing. Answers and the bring list stop when the event starts.'**
  String get autoNudgesLimits;

  /// nudges-1 Part C. Automatic nudges sheet. The problem toast when a change didn't save; the choices have gone back. No board words it.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t change automatic nudges. Check your connection and try again.'**
  String get autoNudgesFailed;

  /// Your groups (V2YouGroups). Sprint 16. Its title, and the row on Your profile that opens it.
  ///
  /// In en, this message translates to:
  /// **'Your groups'**
  String get yourGroupsTitle;

  /// Your groups (V2YouGroups). Sprint 16. Under the title.
  ///
  /// In en, this message translates to:
  /// **'One profile and one set of pay links for all of them. Open a group to mute it or leave it.'**
  String get yourGroupsIntro;

  /// Your groups (V2YouGroups). Sprint 16. At the end of a muted group's row.
  ///
  /// In en, this message translates to:
  /// **'Muted'**
  String get yourGroupsMuted;

  /// Your profile (V2You). Sprint 16. Under your name when you are in more than one group.
  ///
  /// In en, this message translates to:
  /// **'In {count} groups'**
  String yourGroupsIn(int count);

  /// Your profile (V2You). Sprint 16. The Your groups row's subtitle: the last group's name joined on (The Usuals, Work Friends and Roommates).
  ///
  /// In en, this message translates to:
  /// **'{start} and {last}'**
  String yourGroupsNamesLast(String start, String last);

  /// Your profile (V2You). Sprint 16. The Your groups row's subtitle: a group's name joined on before the last (The Usuals, Work Friends).
  ///
  /// In en, this message translates to:
  /// **'{start}, {next}'**
  String yourGroupsNamesNext(String start, String next);

  /// Your groups. Sprint 16. Its error state title.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your groups'**
  String get yourGroupsLoadFailedTitle;

  /// Your groups. Sprint 16. Its error state line.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get yourGroupsLoadFailedMessage;

  /// Crew tab: the heading of the circles you're in, above Members. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Circles'**
  String get circlesHeading;

  /// Crew tab: the line under a circle's name on its tile. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person} other{{count} people}}'**
  String circlePeopleCount(int count);

  /// Crew tab: the tile after your circles that starts a new one. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'New circle'**
  String get circleNew;

  /// A circle: the line under its name. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{A circle in {group}. Only the 1 person in it can see it.} other{A circle in {group}. Only the {count} people in it can see it.}}'**
  String circleIntro(int count, String group);

  /// A circle: the heading over the people in it. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'In this circle · {count}'**
  String circleMembersHeading(int count);

  /// A circle: what a screen reader calls the people in it, as one group. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'People in this circle'**
  String get circleMembersLabel;

  /// A circle: the line under whoever started it. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Started it'**
  String get circleStartedIt;

  /// A circle: the heading over its upcoming events. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Coming up'**
  String get circleComingUp;

  /// A circle: under Coming up when none of its events are coming up. Not drawn. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned for this circle yet.'**
  String get circleNothingComingUp;

  /// A circle: the button that starts an event for it. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'New event for {name}'**
  String circleNewEventFor(String name);

  /// A circle: the top bar word that opens Edit circle, for whoever started it. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get circleEdit;

  /// A circle: the error state's title. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this circle'**
  String get circleLoadFailedTitle;

  /// A circle: the error state's line. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get circleLoadFailedMessage;

  /// A circle: the state when it was deleted or you're no longer in it. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t find this circle'**
  String get circleGoneTitle;

  /// A circle: the gone state's line. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'It may have been deleted, or you’re no longer in it.'**
  String get circleGoneMessage;

  /// A circle: the gone state's button, back to the Crew tab. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Back to {screen}'**
  String circleGoneBack(String screen);

  /// New circle: the title in the top bar. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'New circle'**
  String get circleFormNewTitle;

  /// Edit circle: the title in the top bar. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Edit circle'**
  String get circleFormEditTitle;

  /// New and Edit circle: the top bar's Cancel. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get circleFormCancel;

  /// New and Edit circle: the name field's label. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Circle name'**
  String get circleFormName;

  /// New and Edit circle: the heading over the people to pick. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Who’s in · {count} picked'**
  String circleFormWho(int count);

  /// New and Edit circle: what a screen reader calls the people to pick, as one group. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Who’s in'**
  String get circleFormWhoLabel;

  /// New and Edit circle: the line under the people. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'You’re in it too. Only the people in a circle can see it, and the rest of {group} aren’t told.'**
  String circleFormNote(String group);

  /// New circle: the main button. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Create circle'**
  String get circleFormCreate;

  /// New circle: the main button while it saves, for a screen reader. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Creating circle'**
  String get circleFormCreating;

  /// Edit circle: the main button. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get circleFormSave;

  /// Edit circle: the main button while it saves, for a screen reader. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get circleFormSaving;

  /// Edit circle: the error state's title. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this circle'**
  String get circleFormLoadFailedTitle;

  /// Edit circle: the error state's line. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get circleFormLoadFailedMessage;

  /// Edit circle: the destructive row at the bottom. Not drawn. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Delete circle'**
  String get circleFormDelete;

  /// Edit circle: the sheet that asks before deleting it. Not drawn. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Delete this circle?'**
  String get circleDeleteTitle;

  /// Edit circle: what deleting means, in the ask-first sheet. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Its events stay, seen only by the people in it.'**
  String get circleDeleteNote;

  /// Edit circle: the ask-first sheet's danger button. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get circleDeleteConfirm;

  /// Edit circle: the ask-first sheet's way out. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get circleDeleteKeep;

  /// Crew tab: the toast once a circle is deleted. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Circle deleted'**
  String get circleDeleted;

  /// New and Edit circle: a problem toast when you've left or been removed. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'You’re no longer in this group.'**
  String get circleProblemNotAMember;

  /// Edit circle: a problem toast when the circle no longer exists. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'This circle is gone. It may have been deleted.'**
  String get circleProblemNotFound;

  /// New and Edit circle: a problem toast when nobody else is picked. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one person for the circle.'**
  String get circleProblemNeedsPeople;

  /// Edit circle: a problem toast for someone who didn't start it. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Only the person who started this circle can change it.'**
  String get circleProblemNotCreator;

  /// New and Edit circle: a problem toast when a picked person is no longer in the group. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Someone you picked has left the group. Check who’s in and try again.'**
  String get circleProblemMemberGone;

  /// New and Edit circle: a problem toast when the server refuses the name. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'That name can’t be used. Try a shorter one, on one line.'**
  String get circleProblemNameRefused;

  /// New and Edit circle: a problem toast when saving didn't reach the server. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save the circle. Check your connection and try again.'**
  String get circleProblemUnreachable;

  /// Edit circle: a problem toast when deleting didn't reach the server. Sprint 16.5.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t delete the circle. Check your connection and try again.'**
  String get circleProblemDeleteUnreachable;

  /// Who's it for: the group plus guests, named (V2CreateWhoSheet), on the sheet's row, New event's field and the event page's host line (V2EventGuests). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'{groupName} + guests'**
  String whosItForGroupAndGuests(String groupName);

  /// Who's it for sheet: the line under the group plus guests (V2CreateWhoSheet). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'The group, plus anyone you send the link to. Guests see this event and nothing else.'**
  String get whosItForGroupAndGuestsLine;

  /// Who's it for: a one-off with no group (V2CreateWhoSheet, V2CreateOneOff). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Just a guest list'**
  String get whosItForGuestList;

  /// Who's it for sheet: the line under Just a guest list (V2CreateWhoSheet). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'A one-off with no group. Only people with the link are invited.'**
  String get whosItForGuestListLine;

  /// New event with Just a guest list: the main button (V2CreateOneOff). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Create and share the link'**
  String get eventFormCreateAndShare;

  /// Toast, with Retry, when Create and share the link couldn't read the one-off's link or open the share sheet (Sprint 17).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open sharing. Your link is on the Guests tab.'**
  String get oneOffShareFailed;

  /// The text the share sheet opens with after a one-off is made. No board words it. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'You’re invited to {title}. Answer here: {link}'**
  String oneOffShareMessage(String title, String link);

  /// Event page: the host line of a group event with guests, "Hosted by Jordan · The Usuals + guests" (V2EventGuests). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'{hosting} · {guests}'**
  String eventHostLineWithGuests(String hosting, String guests);

  /// Group selector menu: the heading over the one-offs (V2SelectorOpen). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'One-offs'**
  String get groupSelectorOneOffs;

  /// Group selector menu: a one-off's line when you host it (V2SelectorOpen). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'{day} · You’re hosting'**
  String groupSelectorOneOffHosting(String day);

  /// Group selector menu: a one-off's line when you host it and it has no day yet. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'You’re hosting'**
  String get groupSelectorOneOffHostingNoDay;

  /// Group selector menu: the line of a one-off that's over (V2SelectorOpen). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Over · {day}'**
  String groupSelectorOneOffOver(String day);

  /// Group selector menu: the line of a one-off that's over with no day. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Over'**
  String get groupSelectorOneOffOverNoDay;

  /// Group selector menu: a one-off's line with no day yet. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Day not set yet'**
  String get groupSelectorOneOffNoDay;

  /// A one-off's tab bar: the Event tab (V2OneOffInside). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get oneOffTabEvent;

  /// A one-off's tab bar: the Guests tab (V2OneOffInside). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Guests'**
  String get oneOffTabGuests;

  /// A one-off's Guests tab: its title (V2OneOffGuests). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Guests'**
  String get oneOffGuestsTitle;

  /// A one-off's Guests tab: the error state's title. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the guests'**
  String get oneOffGuestsLoadFailedTitle;

  /// A one-off's Guests tab: the error state's line. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get oneOffGuestsLoadFailedMessage;

  /// A one-off's Event tab: the Costs card's line with no cost yet (V2OneOffInside). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Nothing to split yet'**
  String get oneOffCostsNone;

  /// A one-off's Money tab: its title while the tab is still to come. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get oneOffMoneyTitle;

  /// A one-off's Settings tab: the heading over the one-off's rows (V2OneOffSettings). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'This one-off'**
  String get oneOffSettingsThis;

  /// A one-off's Settings tab: the line under its name, "Hosted by Maya · Sat, Dec 5" (V2OneOffSettings). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'{hosting} · {day}'**
  String oneOffSettingsLine(String hosting, String day);

  /// A one-off's Settings tab: the mute switch (V2OneOffSettings). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Mute this one-off'**
  String get oneOffMuteTitle;

  /// A one-off's Settings tab: the line under Mute this one-off (V2OneOffSettings). Sprint 17. Notifications 1 (notify-1): says what still gets through a mute, the always list (a mention, and a change or cancel if the person said Going or Maybe).
  ///
  /// In en, this message translates to:
  /// **'Only mentions, and changes if you’re going. It all shows in the bell.'**
  String get oneOffMuteDetail;

  /// A one-off's Settings tab: the problem toast when Mute didn't save; the switch has gone back. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t change Mute. Check your connection and try again.'**
  String get oneOffMuteFailed;

  /// A one-off's Settings tab: the leave row (V2OneOffSettings). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Leave this one-off'**
  String get oneOffLeave;

  /// Leave this one-off's confirm sheet: its title. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Leave {title}?'**
  String oneOffLeaveAskTitle(String title);

  /// Leave this one-off's confirm sheet, for a guest. No board words it. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'It leaves your list, and you won’t hear about it again.'**
  String get oneOffLeaveAskGuest;

  /// Leave this one-off's confirm sheet, for its host once it's over. No board words it. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'It’s over, so it leaves your list for good.'**
  String get oneOffLeaveAskHost;

  /// Leave this one-off's confirm sheet: the danger button. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get oneOffLeaveConfirm;

  /// A one-off's Settings tab: the problem toast when leaving didn't go through. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t leave. Check your connection and try again.'**
  String get oneOffLeaveFailed;

  /// A group event with guests' list: the members going, headed with the group's name (V2GuestList). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Going from {group} · {count}'**
  String guestsGoingFromSection(String group, int count);

  /// A group event with guests' list: the guests from its link who are going (V2GuestList). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Guests · {count}'**
  String guestsLinkSection(int count);

  /// A guest list row: a guest who answered through the event's link (V2GuestList). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Answered by link'**
  String get guestsAnsweredByLink;

  /// A group event with guests' list: the line under it (V2GuestList). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Guests see this event and nothing else from {group}.'**
  String guestsOnlyThisEvent(String group);

  /// A group event with guests: the counts under Who's coming, leaving out what nobody said (V2EventGuests, V2GuestList). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'{going} going, {guests, plural, =1{1 of them a guest} other{{guests} of them guests}}{maybe, plural, =0{} other{ · {maybe} maybe}}{noReply, plural, =0{} other{ · {noReply} no reply}}'**
  String guestsOnCounts(int going, int guests, int maybe, int noReply);

  /// The host's invite link card: the label over the link (V2OneOffHostGuests). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Invite link'**
  String get guestLinkLabel;

  /// The host's invite link card: copies the link (V2OneOffHostGuests). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get guestLinkCopy;

  /// Toast after the host copies their event's invite link. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get guestLinkCopied;

  /// The host's invite link card: opens the phone's share sheet (V2OneOffHostGuests). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Share the link'**
  String get guestLinkShare;

  /// The host's invite link card: reads the link again after it couldn't load. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get guestLinkRetry;

  /// The host's invite link card: in the link's place when it couldn't be read. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the link'**
  String get guestLinkLoadFailed;

  /// The host's invite link card: the words in the hint that make a new link. Must appear exactly in guestLinkHint (V2OneOffHostGuests). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'make a new link'**
  String get guestLinkNewLink;

  /// The host's invite link card: the line under Share (V2OneOffHostGuests). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Anyone with the link can answer. Tap a guest to remove them, or {newLink}.'**
  String guestLinkHint(String newLink);

  /// Make a new link's confirm sheet: the title. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Make a new link?'**
  String get guestLinkNewTitle;

  /// Make a new link's confirm sheet: what happens. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'The old link stops working. Anyone who already answered stays on the list. Share the new one to invite more people.'**
  String get guestLinkNewMessage;

  /// Make a new link's confirm sheet: the button. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Make a new link'**
  String get guestLinkNewConfirm;

  /// Make a new link's confirm sheet: keeps the old link. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get guestLinkNewCancel;

  /// Make a new link's confirm sheet: the button while it works. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Making a new link'**
  String get guestLinkNewWorking;

  /// Toast once a new invite link is made. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'New link made. The old one no longer works'**
  String get guestLinkNewMade;

  /// Problem toast when a new invite link couldn't be made. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t make a new link. Check your connection and try again.'**
  String get guestLinkNewFailed;

  /// Remove a guest's confirm sheet: the title (V2GuestRemove). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String guestRemoveTitle(String name);

  /// Remove a guest's confirm sheet: what happens (V2GuestRemove). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'{name} comes off the guest list and can’t see {event} any more. The invite link still works, so {name} could answer again. Make a new link to end the old one.'**
  String guestRemoveMessage(String name, String event);

  /// Remove a guest's confirm sheet: the danger button (V2GuestRemove). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String guestRemoveConfirm(String name);

  /// Problem toast when a guest couldn't be removed. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t remove {name}. Check your connection and try again.'**
  String guestRemoveFailed(String name);

  /// Toast once a guest is removed. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'{name} is off the guest list'**
  String guestRemoved(String name);

  /// The host's guest list offline: the end of the offline banner. Sharing, a new link and removing a guest are off. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Changes wait until you’re back'**
  String get guestsOfflineDetail;

  /// A one-off's Money tab, no costs yet: the empty state's line (V2OneOffMoney). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Paid for something for this event? Add it and {appName} splits it evenly between everyone going.'**
  String oneOffMoneyEmptyMessage(String appName);

  /// A finished one-off's page, for its host: in place of Do it again, opens Make it a round (V2OneOffOver). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Make it a round'**
  String get pastEventMakeRound;

  /// Make it a round's sheet: the title (V2RoundSheet). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Make it a round'**
  String get roundSheetTitle;

  /// Make it a round's sheet: under the title (V2RoundSheet). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'{title} · {count} came'**
  String roundSheetSubtitle(String title, int count);

  /// Make it a round's sheet: the group choice (V2RoundSheet). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Start a group with these {count}'**
  String roundSheetGroup(int count);

  /// Make it a round's sheet: under the group choice (V2RoundSheet). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Everyone who came is invited. This night becomes the group’s first past event.'**
  String get roundSheetGroupLine;

  /// Make it a round's New group: the top bar title (V2RoundGroup). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get roundGroupTitle;

  /// Make it a round's New group: the heading over who came (V2RoundGroup). Shown in capitals. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Who’s in · {count}'**
  String roundGroupWhosIn(int count);

  /// Make it a round's New group once the group is made: the heading (Motion 28). Shown in capitals. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Members · {count}'**
  String roundGroupMembers(int count);

  /// Make it a round's New group: under your row, as the group's owner (V2RoundGroup). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get roundGroupOwner;

  /// Make it a round's New group: someone with an account, added to the group (V2RoundGroup). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Has Rounds'**
  String get roundGroupHasRounds;

  /// Make it a round's New group: a guest from the web, sent the group's invite link (V2RoundGroup). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Gets the link'**
  String get roundGroupGetsLink;

  /// Make it a round's New group once made: someone added (Motion 28). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get roundGroupMember;

  /// Make it a round's New group once made: a web guest sent the invite link (Motion 28). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Invite sent'**
  String get roundGroupInviteSent;

  /// Make it a round's New group: the line under who's in (V2RoundGroup). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Friends with the app are added. The others get the group’s invite link. {title} moves into the group’s past events.'**
  String roundGroupNote(String title);

  /// Make it a round's New group once made: who was sent the invite link (Motion 28). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'{names} {count, plural, =1{doesn’t have Rounds yet. They got the group’s invite link.} other{don’t have Rounds yet. They got the group’s invite link.}}'**
  String roundGroupLinkSent(String names, int count);

  /// Make it a round's New group once made, when everyone had the app. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Everyone who came is in the group.'**
  String get roundGroupAllAdded;

  /// Make it a round's New group: the main button (V2RoundGroup). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Start the group'**
  String get roundGroupStart;

  /// Make it a round's New group: the main button while it works. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Starting the group'**
  String get roundGroupStarting;

  /// Make it a round's New group once made: the button that goes into the group (Motion 28). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Open {name}'**
  String roundGroupOpen(String name);

  /// Make it a round's New group: error state title. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load who came'**
  String get roundGroupLoadFailedTitle;

  /// Make it a round's New group: error state line. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get roundGroupLoadFailedMessage;

  /// Make it a round's New group: problem toast when the group couldn't be made. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t start the group. Check your connection and try again.'**
  String get roundStartFailed;

  /// Make it a round's New group: problem toast when the invite link couldn't be shared. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open sharing for the invite link.'**
  String get roundShareFailed;

  /// Joins the next item onto a list: 'Kai, Robin', 'Venmo, Cash App'. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'{start}, {next}'**
  String listNext(String start, String next);

  /// Joins the last name in a list: 'Kai and Robin'. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'{start} and {last}'**
  String listLast(String start, String last);

  /// Group selector menu: a one-off's line when you're a guest on it (V2SelectorOpen). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'{day} · {host} invited you'**
  String groupSelectorOneOffInvited(String day, String host);

  /// Group selector menu: a one-off's line when you're a guest on it and it has no day yet. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'{host} invited you'**
  String groupSelectorOneOffInvitedNoDay(String host);

  /// A guest link opened in the app: the question before the web answer comes along. {title} is the event's name. Audit fixes for 1.6.0.
  ///
  /// In en, this message translates to:
  /// **'Join {title}?'**
  String guestJoinTitle(String title);

  /// A guest link opened in the app: the question when the link was replaced, so the event's name isn't known. Audit fixes for 1.6.0.
  ///
  /// In en, this message translates to:
  /// **'Join this event?'**
  String get guestJoinTitleNoName;

  /// A guest link opened in the app: who hosts, and what joining shows the others. {host} is a first name. Audit fixes for 1.6.0.
  ///
  /// In en, this message translates to:
  /// **'{host} is hosting. Everyone on the event will see your name, photo and pay links.'**
  String guestJoinMessage(String host);

  /// A guest link opened in the app: what joining shows the others, when the host isn't known. Audit fixes for 1.6.0.
  ///
  /// In en, this message translates to:
  /// **'Everyone on the event will see your name, photo and pay links.'**
  String get guestJoinMessageNoHost;

  /// A guest link opened in the app: the button that joins. Audit fixes for 1.6.0.
  ///
  /// In en, this message translates to:
  /// **'Join the event'**
  String get guestJoinConfirm;

  /// A guest link opened in the app: leaves without joining. Audit fixes for 1.6.0.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get guestJoinNotNow;

  /// A guest gets the app: the title once their web answer is theirs (V2GuestApp). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'You’re in, {name}'**
  String guestClaimTitle(String name);

  /// A guest gets the app: their web answer came with them (V2GuestApp). {answer} is guestClaimGoing, guestClaimMaybe or guestClaimCantGo. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Your {answer} for {title} came with you from the web page.'**
  String guestClaimAnswer(String answer, String title);

  /// A guest gets the app: the Going answer, inside guestClaimAnswer. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Going'**
  String get guestClaimGoing;

  /// A guest gets the app: the Maybe answer, inside guestClaimAnswer. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Maybe'**
  String get guestClaimMaybe;

  /// A guest gets the app: the Can't go answer, inside guestClaimAnswer. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Can’t go'**
  String get guestClaimCantGo;

  /// A guest gets the app, with no answer to bring along. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'You’re on the guest list for {title}.'**
  String guestClaimNoAnswer(String title);

  /// A guest gets the app: the button into the event (V2GuestApp). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Open the event'**
  String get guestClaimOpen;

  /// A guest gets the app: error state title when the claim couldn't reach the server. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the event'**
  String get guestClaimFailedTitle;

  /// A guest gets the app: error state line. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get guestClaimFailedMessage;

  /// Toast when a guest link's code or token isn't good any more (RD055). Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'That link didn’t work. Ask the host to send it again.'**
  String get guestClaimBadLink;

  /// Toast after a sign-in, or after Answered an invite on the web?, when answers given on a guest page came over into the account: how many events. Sprint 18, Part D. No board draws it (plan, Decided Dec 12). Wording approved by Caleb, Dec 18, 2026.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Your answer from the web came over.} other{{count} answers from the web came over.}}'**
  String webAnswersCameOver(int count);

  /// Toast after Answered an invite on the web? when the code was right but no answer on the web was kept with that email. Sprint 18, Part D. No board draws it (plan, Decided Dec 12). Wording approved by Caleb, Dec 18, 2026.
  ///
  /// In en, this message translates to:
  /// **'No answers from the web use that email.'**
  String get webAnswersNoneFound;

  /// Your profile: the row that brings over answers given on a guest page with another email, such as with Apple's Hide My Email. Sprint 18, Part D. No board draws it (plan, Decided Dec 12). Wording approved by Caleb, Dec 18, 2026.
  ///
  /// In en, this message translates to:
  /// **'Answered an invite on the web?'**
  String get webAnswersRow;

  /// Your profile: the line under Answered an invite on the web?. Sprint 18, Part D. No board draws it (plan, Decided Dec 12). Wording approved by Caleb, Dec 18, 2026.
  ///
  /// In en, this message translates to:
  /// **'Bring it over with the email you used'**
  String get webAnswersRowDetail;

  /// Answered an invite on the web?: the heading on the email step (MvpEmail's layout). Sprint 18, Part D. No board draws it (plan, Decided Dec 12). Wording approved by Caleb, Dec 18, 2026.
  ///
  /// In en, this message translates to:
  /// **'Answered on the web?'**
  String get webAnswersEmailTitle;

  /// Answered an invite on the web?: the line under the heading on the email step. Sprint 18, Part D. No board draws it (plan, Decided Dec 12). Wording approved by Caleb, Dec 18, 2026.
  ///
  /// In en, this message translates to:
  /// **'Type the email you kept your answer with on the invite page. We’ll send it a 6-digit code.'**
  String get webAnswersEmailNote;

  /// Answered an invite on the web?: the main button on the email step. Sprint 18, Part D. No board draws it (plan, Decided Dec 12). Wording approved by Caleb, Dec 18, 2026.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get webAnswersSendCode;

  /// Answered an invite on the web?: the main button while the code is being sent. Sprint 18, Part D. No board draws it (plan, Decided Dec 12). Wording approved by Caleb, Dec 18, 2026.
  ///
  /// In en, this message translates to:
  /// **'Sending code'**
  String get webAnswersSendingCode;

  /// Answered an invite on the web?: the problem toast when the code couldn't be sent. Retry sends it again. Sprint 18, Part D. No board draws it (plan, Decided Dec 12). Wording approved by Caleb, Dec 18, 2026.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send the code. Check your connection and try again.'**
  String get webAnswersSendFailed;

  /// Answered an invite on the web?: the error under the email, or on the code step, when too many codes were asked for (3 an hour to one email). Sprint 18, Part D. No board draws it (plan, Decided Dec 12). Wording approved by Caleb, Dec 18, 2026.
  ///
  /// In en, this message translates to:
  /// **'Too many codes for now. Wait a while, then try again.'**
  String get webAnswersTooManyCodes;

  /// Answered an invite on the web?: the line under Check your email on the code step, the address in body-strong (MvpCode's layout). Sprint 18, Part D. No board draws it (plan, Decided Dec 12). Wording approved by Caleb, Dec 18, 2026.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {email}. Type it here to bring your answers over.'**
  String webAnswersCodeNote(String email);

  /// Answered an invite on the web?: the error under a code that is wrong, expired or used (the server says the same for each). Sprint 18, Part D. No board draws it (plan, Decided Dec 12). Wording approved by Caleb, Dec 18, 2026.
  ///
  /// In en, this message translates to:
  /// **'That code didn’t match, or it has run out. Try again or send a new one.'**
  String get webAnswersCodeWrong;

  /// Answered an invite on the web?: the line beside the tick once the code matches. Sprint 18, Part D. No board draws it (plan, Decided Dec 12). Wording approved by Caleb, Dec 18, 2026.
  ///
  /// In en, this message translates to:
  /// **'That’s the one. Bringing your answers over.'**
  String get webAnswersCodeAccepted;

  /// Toast when a guest link without a token can't be opened in the app or on the web. Sprint 17.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open that event.'**
  String get eventLinkCantOpen;

  /// Chat: the + button's label beside the message box, which opens the Add menu (V2ChatAddMenu). Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get chatAdd;

  /// Chat: the + button's label while the Add menu is open, when it shows an X and closes the menu (V2ChatAddMenu). Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get chatAddClose;

  /// Chat: what a screen reader hears for the small Add menu over the message box (V2ChatAddMenu). Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Add to the chat'**
  String get chatAddMenuLabel;

  /// Crew chat's Add menu: the line under Make an event, which opens New event for the crew; the event's card lands in the chat (V2ChatAddMenu, Crew chat). Caleb, Dec 16, 2026.
  ///
  /// In en, this message translates to:
  /// **'Lands in the chat for RSVPs'**
  String get chatAddMakeEventLine;

  /// Crew chat's Add menu: the line under Start a date poll, which opens Start a poll for the crew; the poll's card lands in the chat (V2ChatAddMenu, Crew chat). Caleb, Dec 16, 2026.
  ///
  /// In en, this message translates to:
  /// **'Friends vote on the day'**
  String get chatAddDatePollLine;

  /// Crew chat's Add menu: the line under Ask who’s free (V2ChatAddMenu, Crew chat). Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'In, Maybe or Out'**
  String get chatAddAskWhosFreeLine;

  /// Chat hold menu on a headcount (and from Part E a poll): closes it, so it takes no more answers. Only whoever asked sees it, while it is open. Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get chatHoldClose;

  /// Ask who’s free sheet: the question field's label (V2HeadcountAsk). Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get headcountQuestionLabel;

  /// Ask who’s free sheet: the day row's name (V2HeadcountAsk). Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get headcountDayLabel;

  /// Ask who’s free sheet: the line under Day (V2HeadcountAsk). Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get headcountDayOptional;

  /// Ask who’s free sheet: the day row's value before a day is picked; tapping the row opens the phone's own date picker. Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Add a day'**
  String get headcountDayAdd;

  /// Ask who’s free sheet: the X beside the picked day, for a screen reader (V2HeadcountAsk). Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Clear the day'**
  String get headcountDayClear;

  /// Ask who’s free sheet: the note above Ask (V2HeadcountAsk). groupName is the group's name. Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Everyone in {groupName} can answer In, Maybe or Out.'**
  String headcountAskNote(String groupName);

  /// Ask who’s free sheet: the main button (V2HeadcountAsk). Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get headcountAsk;

  /// Ask who’s free sheet: the main button while the headcount is sent. Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Asking…'**
  String get headcountAsking;

  /// Ask who’s free sheet: under the field when the headcount didn't reach the server. Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t ask. Check your connection and try again.'**
  String get headcountAskFailed;

  /// Ask who’s free sheet: under the field when the server refused the question's text. Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'That question can’t be asked. Try different words.'**
  String get headcountAskRefused;

  /// Headcount card: who asked it, over the question (V2HeadcountCard: Priya asked). name is their first name, or chatYou. Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'{name} asked'**
  String headcountAsked(String name);

  /// Headcount card: the In row (V2HeadcountCard). Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'In'**
  String get headcountIn;

  /// Headcount card: the Maybe row (V2HeadcountCard). Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Maybe'**
  String get headcountMaybe;

  /// Headcount card: the Out row (V2HeadcountCard). Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Out'**
  String get headcountOut;

  /// Headcount card: what a screen reader hears for a row (V2HeadcountCard: In, 4). answer is headcountIn, headcountMaybe or headcountOut. Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'{answer}, {count}'**
  String headcountRow(String answer, int count);

  /// Headcount card: what a screen reader hears for the row you picked (V2HeadcountCard: In, 5, your answer). Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'{answer}, {count}, your answer'**
  String headcountRowYours(String answer, int count);

  /// Headcount card: the line under the rows (V2HeadcountCard: 6 of 9 answered). total is the group's members. Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'{answered} of {total} answered'**
  String headcountAnswered(int answered, int total);

  /// Headcount card: the line under the rows once it is closed or became an event the reader can't see (V2HeadcountDone, Closed without one). Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get headcountClosed;

  /// Headcount card: the button that opens New event filled in from the headcount (V2HeadcountHost). Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Make it an event'**
  String get headcountMakeEvent;

  /// Headcount card: the line under Make it an event (V2HeadcountHost). groupName is the group's name. Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Anyone in {groupName} can do this.'**
  String headcountMakeEventAnyone(String groupName);

  /// Headcount card: the line under the dimmed Make it an event while nobody has said In (V2HeadcountHost, Nobody In yet). Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Once someone says In, anyone can make it an event.'**
  String get headcountMakeEventNobody;

  /// Headcount card: the problem toast when an answer didn't reach the server; the row goes back as it was. Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your answer.'**
  String get headcountAnswerFailed;

  /// Headcount card: the problem toast when Close in the hold menu didn't reach the server. Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t close the headcount.'**
  String get headcountCloseFailed;

  /// Headcount card: in place of the rows when the headcount couldn't be read; Try again under it. Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this.'**
  String get headcountLoadFailed;

  /// Make it an event: the problem toast in the crew chat when someone else made it an event first (RD065). The form closes back to the chat. Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'It’s already an event.'**
  String get headcountAlreadyEvent;

  /// Make it an event: the problem toast in the crew chat when whoever asked closed it while the form was open (RD067). Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'This headcount was closed.'**
  String get headcountNowClosed;

  /// Make it an event: the problem toast in the crew chat when everyone took back their In while the form was open (RD070). Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'Nobody’s In anymore.'**
  String get headcountNobodyInNow;

  /// Crew chat: the toast after Make it an event made the event (Motion 43: Lake day is made. 4 people are Going.). title is the event's name; count is how many said In. Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'{title} is made. {count, plural, =1{1 person is Going.} other{{count} people are Going.}}'**
  String headcountEventMade(String title, int count);

  /// New event from a headcount: the banner's first line (V2CreateFromHeadcount: 4 people said In.). Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person said In.} other{{count} people said In.}}'**
  String eventFromHeadcountSaidIn(int count);

  /// New event from a headcount: the banner's second line (V2CreateFromHeadcount). count is the group's other members, who get the invite as for any event. Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{They’ll be marked Going.} =1{They’ll be marked Going. The other 1 gets the invite.} other{They’ll be marked Going. The other {count} get the invite.}}'**
  String eventFromHeadcountInvite(int count);

  /// Crew chat: the grey line when a headcount became an event (V2HeadcountDone: Priya made Lake day an event). name is their first name, or chatYou; title is the event's name. Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'{name} made {title} an event'**
  String chatLineMadeEvent(String name, String title);

  /// Crew chat card on the Crew tab, and the event page's Chat card: the last line when the last message is a headcount. name is the asker's first name, or chatYou. Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'{name} asked who’s free'**
  String chatCardAsked(String name);

  /// Crew chat card on the Crew tab: the last line when the last message is the event card a headcount became. name is the maker's first name, or chatYou. Chat piece 2, Part D.
  ///
  /// In en, this message translates to:
  /// **'{name} made an event'**
  String chatCardMadeEvent(String name);

  /// Chat's Add menu: the Poll item, in an event chat and a crew chat (V2ChatAddMenu); also a reply's quote of a poll. Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'Poll'**
  String get chatAddPoll;

  /// Chat's Add menu: the line under Poll (V2ChatAddMenu). Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'Ask a question with choices'**
  String get chatAddPollLine;

  /// Crew chat card on the Crew tab, and the event page's Chat card: the last line when the last message is a poll. name is the asker's first name, or chatYou. Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'{name} started a poll'**
  String chatCardStartedPoll(String name);

  /// Poll card: who asked it, over the question (V2PollCard: You asked). name is their first name, or chatYou. Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'{name} asked'**
  String chatPollAsked(String name);

  /// Poll card: under the question when each person picks one choice (V2PollCard). Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'Pick one'**
  String get chatPollPickOne;

  /// Poll card: under the question when people can pick more than one (V2PollCard, More than one allowed). Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'Pick any'**
  String get chatPollPickAny;

  /// Poll card: what a screen reader hears for a choice (V2PollCard: Pecan, 2). Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'{choice}, {count}'**
  String chatPollRow(String choice, int count);

  /// Poll card: what a screen reader hears for a choice you picked (V2PollCard: Pumpkin, 5, your answer). Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'{choice}, {count}, your answer'**
  String chatPollRowYours(String choice, int count);

  /// Poll card: the line under the choices while it is open (V2PollCard: 6 of 12 voted). total is everyone who can read the chat. Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'{voted} of {total} voted'**
  String chatPollVoted(int voted, int total);

  /// Poll card: the line under a closed poll's choices when one choice had the most votes (V2PollCard, Closed). Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'Closed. {choice} won.'**
  String chatPollClosedWon(String choice);

  /// Poll card: the line under a closed poll's choices when choices tied for the most votes. choices is each that tied, joined with chatPollListComma and chatPollListAnd. Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'Closed. {choices} tied.'**
  String chatPollClosedTied(String choices);

  /// Poll card: the line under a closed poll's choices when nobody voted. Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'Closed. No votes.'**
  String get chatPollClosedNoVotes;

  /// Poll card: joins the last choice that tied to the ones before it (Pumpkin and Apple). Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'{before} and {last}'**
  String chatPollListAnd(String before, String last);

  /// Poll card: joins choices that tied before the last (Pumpkin, Pecan). Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'{before}, {next}'**
  String chatPollListComma(String before, String next);

  /// Poll card: toast when a vote didn't reach the server; it has Retry. Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your vote.'**
  String get chatPollVoteFailed;

  /// Poll card: toast when Close from the hold menu didn't reach the server; it has Retry. Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t close the poll.'**
  String get chatPollCloseFailed;

  /// Poll card: in place of the choices when the poll couldn't be read, over Try again. Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this.'**
  String get chatPollLoadFailed;

  /// New poll sheet: its title (V2PollAsk). Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'New poll'**
  String get chatPollNew;

  /// New poll sheet: the question field's label (V2PollAsk). Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get chatPollQuestionLabel;

  /// New poll sheet: the heading over the choices, shown in capitals (V2PollAsk). Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'Choices'**
  String get chatPollChoices;

  /// New poll sheet: the hint in an empty choice's field (V2PollAsk). Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'Choice'**
  String get chatPollChoiceHint;

  /// New poll sheet: what a screen reader hears for the X that removes a choice (V2PollAsk: Remove Pumpkin). Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'Remove {choice}'**
  String chatPollRemove(String choice);

  /// New poll sheet: what a screen reader hears for the X on a choice with nothing typed yet. Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'Remove this choice'**
  String get chatPollRemoveEmpty;

  /// New poll sheet: the row under the choices that adds one (V2PollAsk). Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'Add a choice'**
  String get chatPollAddChoice;

  /// New poll sheet: the switch's row (V2PollAsk). Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'People can pick more than one'**
  String get chatPollMany;

  /// New poll sheet: the note over Send poll (V2PollAsk). Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'Everyone in this chat can vote, and change their vote until you close it.'**
  String get chatPollNote;

  /// New poll sheet: the button that starts the poll (V2PollAsk). Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'Send poll'**
  String get chatPollSend;

  /// New poll sheet: Send poll while it is working. Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get chatPollSending;

  /// New poll sheet: under the question when the poll didn't reach the server. Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send the poll. Check your connection and try again.'**
  String get chatPollFailed;

  /// New poll sheet: under the question when the server refused the question's or a choice's text (23514). Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'That poll can’t be sent. Try different words.'**
  String get chatPollRefused;

  /// New poll sheet: under the question when the server refused the choices (RD069). Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'Check the choices and try again.'**
  String get chatPollBadChoices;

  /// New poll sheet: under the question when the event was cancelled meanwhile (RD015). Chat piece 2, Part E.
  ///
  /// In en, this message translates to:
  /// **'This event was cancelled, so its chat takes no polls.'**
  String get chatPollCancelled;

  /// The banner over a form filled in from a chat message, when the message is your own (V2BringFromChat, V2ExpenseFromChat, V2CreateFromChat, V2PollFromChat: From your message). The message's words go under it. Chat piece 4, Part G.
  ///
  /// In en, this message translates to:
  /// **'From your message'**
  String get fromYourMessage;

  /// The banner over a form filled in from a friend's chat message (V2BringFromChat: From Dana’s message). {name} is the friend's name. Chat piece 4, Part G.
  ///
  /// In en, this message translates to:
  /// **'From {name}’s message'**
  String fromTheirMessage(String name);

  /// Home, the split offer card: its eyebrow, shown in capitals: the event's title and when its day was (V2CostOffer: Friendsgiving · last night). Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'{title} · {when}'**
  String splitOfferWhen(String title, String when);

  /// Home, the split offer card: when the event's day was, the day before today on this phone (V2CostOffer). Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'last night'**
  String get splitOfferLastNight;

  /// Home, the split offer card: when the event's day was, today on this phone, as when its time zone is ahead of the phone's. Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get splitOfferToday;

  /// Home, the split offer card: when the event's day was, 2 or more days ago on this phone: the weekday, as Notifications words its days (Saturday). Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String splitOfferWeekday(DateTime day);

  /// Home, the split offer card: its title (V2CostOffer). Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Split the cost?'**
  String get splitOfferTitle;

  /// Home, the split offer card: under the title. count is everyone who came, the host included (V2CostOffer: 8 people came.). Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person came.} other{{count} people came.}} Add what you spent and it’s split evenly among them.'**
  String splitOfferMessage(int count);

  /// Home, the split offer card: the main button, which opens Split the cost (V2CostOffer). Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Split it'**
  String get splitOfferSplit;

  /// Home, the split offer card: the second button, which takes the offer away for good (V2CostOffer). Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Not this time'**
  String get splitOfferNotThisTime;

  /// Home: the problem toast, with Retry, when Not this time didn't reach the server; the card comes back. Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t close the offer.'**
  String get splitOfferCloseFailed;

  /// Split the cost: the top bar's title (V2CostSplit). Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Split the cost'**
  String get splitTitle;

  /// Split the cost: the label of the field for what the cost was for (V2CostSplit). Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'What it was for'**
  String get splitNoteLabel;

  /// Split the cost: the label of the amount field (V2CostSplit). Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get splitTotalLabel;

  /// Split the cost: the heading over the people, shown in capitals, with everyone in (V2CostSplit: Who came · 8). Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Who came · {count}'**
  String splitWhoCame(int count);

  /// Split the cost: the heading over the people, shown in capitals, once someone is left out (MotionSplit: Who came · 8, splitting among 7). Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Who came · {count}, splitting among {among}'**
  String splitWhoCameAmong(int count, int among);

  /// Split the cost: what a screen reader calls the group of people's tiles. Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Who came'**
  String get splitPeopleLabel;

  /// Split the cost: the host's own tile (V2CostSplit). Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get splitYou;

  /// Split the cost: under You, the host's share, born paid (V2CostSplit: Paid · $15.00). Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Paid · {amount}'**
  String splitPaid(String amount);

  /// Split the cost: under someone tapped out of the split (MotionSplit). Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Left out'**
  String get splitLeftOut;

  /// Split the cost: the line under the people (V2CostSplit). {appName} is the app config's name. Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Split evenly among the people who came. Tap someone to leave them out. {appName} never moves the money.'**
  String splitNote(String appName);

  /// Split the cost: the main button (V2CostSplit: Split $120 among 8). count is everyone in, the host included. Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Split {amount} among {count}'**
  String splitButton(String amount, int count);

  /// Split the cost: the main button, grey, before there is a total. Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Split among {count}'**
  String splitButtonNoAmount(int count);

  /// Split the cost: the main button while the cost is being added. Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Splitting'**
  String get splitWorking;

  /// Split the cost: the problem toast, with Retry, when the cost didn't get through. Everything typed stays. Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t split the cost.'**
  String get splitFailed;

  /// Split the cost: the problem toast when the event was cancelled or can no longer be seen. Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'This event can’t take costs now.'**
  String get splitEventClosed;

  /// Split the cost: the error state's title when who came couldn't be read. Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load who came'**
  String get splitLoadFailedTitle;

  /// Split the cost: the error state's message under its title. Money piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get splitLoadFailedMessage;

  /// Split the cost from a chat message before the event's day ends: the heading over the people, shown in capitals, with everyone in (V2ExpenseFromChat: Going · 8). Chat piece 4, Part C.
  ///
  /// In en, this message translates to:
  /// **'Going · {count}'**
  String splitGoing(int count);

  /// Split the cost from a chat message before the event's day ends: the heading over the people, shown in capitals, once someone is left out (Going · 8, splitting among 7). Chat piece 4, Part C.
  ///
  /// In en, this message translates to:
  /// **'Going · {count}, splitting among {among}'**
  String splitGoingAmong(int count, int among);

  /// Split the cost from a chat message before the event's day ends: the line under the people (V2ExpenseFromChat). {appName} is the app's name. Chat piece 4, Part C.
  ///
  /// In en, this message translates to:
  /// **'Split evenly among the people going. Tap someone to leave them out. {appName} never moves the money.'**
  String splitNoteGoing(String appName);

  /// Find a date opened from a chat message that names days: the line under the days to offer (V2PollFromChat, days found). Chat piece 4, Part C.
  ///
  /// In en, this message translates to:
  /// **'The days in the message are filled in. Add more if you like.'**
  String get pollFormDaysFromMessage;

  /// Find a date opened from a chat message that names no days: the line under the empty days (V2PollFromChat, no days in the message: Add two days or more to send it.). {minDays} is the fewest days a poll offers. Chat piece 4, Part C.
  ///
  /// In en, this message translates to:
  /// **'{minDays, plural, =1{Add a day or more to send it.} =2{Add two days or more to send it.} other{Add {minDays} days or more to send it.}}'**
  String pollFormNoDaysFromMessage(int minDays);

  /// A date poll's card in the chat: who started it, beside the time (V2ChatCardPoll: Dana started a date poll). {name} is "You" for your own. Chat piece 5, Part B.
  ///
  /// In en, this message translates to:
  /// **'{name} started a date poll'**
  String chatCardStartedDatePoll(String name);

  /// An event's card in the chat: the line beside the faces of those going (V2ChatCardRsvp: 4 going · 1 maybe). With nobody maybe, eventGoingCount is used. Chat piece 5, Part B.
  ///
  /// In en, this message translates to:
  /// **'{going} going · {maybe} maybe'**
  String chatCardGoingMaybe(int going, int maybe);

  /// An event's card in the chat: the line in place of the counts while nobody has said Going or Maybe. Chat piece 5, Part B.
  ///
  /// In en, this message translates to:
  /// **'No answers yet'**
  String get chatCardNoAnswers;

  /// A date poll's card in the chat: the line under its name when its days have a time (V2ChatCardPoll: Which days work for you? · 7 PM). Without a time, pollVoteHeading is used. Chat piece 5, Part B.
  ///
  /// In en, this message translates to:
  /// **'Which days work for you? · {time}'**
  String chatCardPollAskAt(String time);

  /// A date poll's card in the chat, once you've voted on every day it shows: the line beside Open (V2ChatCardPoll, Answered: 7 of 9 answered · Dana picks the day). {name} is the host's. Chat piece 5, Part B.
  ///
  /// In en, this message translates to:
  /// **'{answered} of {total} answered · {name} picks the day'**
  String chatCardAnsweredHostPicks(int answered, int total, String name);

  /// A date poll's card in the chat: under the first four days when it offers more; Open shows them all (chat-5 plan: and 2 more days). Chat piece 5, Part B.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{and 1 more day} other{and {count} more days}}'**
  String chatCardMoreDays(int count);

  /// A card in the chat: the link at its end that opens the event or the date poll (V2ChatCardRsvp, V2ChatCardPoll). Chat piece 5, Part B.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get chatCardOpen;

  /// A card in the chat: what a screen reader hears for Open. {title} is the event's name. Chat piece 5, Part B.
  ///
  /// In en, this message translates to:
  /// **'Open {title}'**
  String chatCardOpenLabel(String title);

  /// A card in the chat whose event was cancelled: the line under its struck-through name (V2ChatCardGone, Event cancelled). Chat piece 5, Part B.
  ///
  /// In en, this message translates to:
  /// **'Cancelled. Nothing to answer any more.'**
  String get chatCardCancelled;

  /// A date poll's card in the chat once the poll was called off: the line under its struck-through name (V2ChatCardGone, Date poll deleted). Says Cancelled, as the poll's own menu does (Caleb, Dec 15). Chat piece 5, Part B.
  ///
  /// In en, this message translates to:
  /// **'Cancelled. Nothing to vote on any more.'**
  String get chatCardPollGone;

  /// An event's card in the chat: what a screen reader hears for the card as a whole (V2ChatCardRsvp, aria-label Event). Chat piece 5, Part B.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get chatCardEventLabel;

  /// A date poll's card in the chat: what a screen reader hears for the card as a whole (V2ChatCardPoll, aria-label Date poll). Chat piece 5, Part B.
  ///
  /// In en, this message translates to:
  /// **'Date poll'**
  String get chatCardPollLabel;

  /// The host's row on an event's chat card: how many haven't answered (V2ChatCardWaiting: 3 haven’t answered). Tapping it opens Who hasn't. Chat piece 6, Part B.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hasn’t answered} other{{count} haven’t answered}}'**
  String hostRowWaiting(int count);

  /// The host's row on an event's chat card, under how many haven't answered, before nudging (V2ChatCardWaiting). Chat piece 6, Part B.
  ///
  /// In en, this message translates to:
  /// **'One push each. Rounds asks politely.'**
  String get hostRowAsk;

  /// The host's row on an event's chat card: the button that sends each person who hasn't answered one answer nudge (V2ChatCardWaiting: Nudge 3). Chat piece 6, Part B.
  ///
  /// In en, this message translates to:
  /// **'Nudge {count}'**
  String hostRowNudge(int count);

  /// The host row's Nudge button while the nudges are on their way. No board words it. Chat piece 6, Part B.
  ///
  /// In en, this message translates to:
  /// **'Nudging'**
  String get hostRowNudging;

  /// The host's row on an event's chat card once nudged, in place of the button (V2ChatCardWaiting, Host, nudged today). Chat piece 6, Part B.
  ///
  /// In en, this message translates to:
  /// **'Nudged today'**
  String get hostRowNudgedToday;

  /// The host's row on an event's chat card once nudged, when Nudge comes back tomorrow (V2ChatCardWaiting, Host, nudged today). Chat piece 6, Part B.
  ///
  /// In en, this message translates to:
  /// **'You can nudge again tomorrow.'**
  String get hostRowAgainTomorrow;

  /// The host's row on an event's chat card once nudged, when Nudge comes back later today. {time} is a time on the phone's clock, such as 9:40 PM. No board words it. Chat piece 6, Part B.
  ///
  /// In en, this message translates to:
  /// **'You can nudge again at {time}.'**
  String hostRowAgainAt(String time);

  /// The problem toast when the host row's Nudge didn't get through; Retry sends it again. No board words it. Chat piece 6, Part B.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send the nudges. Check your connection and try again.'**
  String get hostRowFailed;

  /// The toast when the host row's Nudge found nobody still to answer (RD017). No board words it. Chat piece 6, Part B.
  ///
  /// In en, this message translates to:
  /// **'Everyone has answered, so there’s no need to nudge'**
  String get hostRowAllAnswered;

  /// The problem toast when the host row's Nudge was refused because the event changed (cancelled, or no longer theirs); Retry reads it again. No board words it. Chat piece 6, Part B.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t nudge. Something changed since this loaded.'**
  String get hostRowOutOfDate;

  /// What’s new: the heading over the deck, and the name a screen reader hears for its dialog (V2WhatsNew). What’s new piece 1, Part G (the frame’s words, shared by Parts A to C).
  ///
  /// In en, this message translates to:
  /// **'What’s new'**
  String get whatsNewTitle;

  /// What’s new: the coral overline over the heading (V2WhatsNew, “WHAT’S NEW IN 1.6”). Shown in upper case. {version} is the cards’ version as the stores write it: 1.6 for 1.6.0, 1.6.1 for a fixes release. What’s new piece 1, Part G (the frame’s words, shared by Parts A to C).
  ///
  /// In en, this message translates to:
  /// **'What’s new in {version}'**
  String whatsNewOverline(String version);

  /// What’s new: the X beside the heading, for screen readers (V2WhatsNew). What’s new piece 1, Part G (the frame’s words, shared by Parts A to C).
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get whatsNewClose;

  /// What’s new: the button under every window but the last (V2WhatsNew, V2WhatsNewCard). What’s new piece 1, Part G (the frame’s words, shared by Parts A to C).
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get whatsNewNext;

  /// What’s new: the button under the last window, and the only one in a one-card release (V2WhatsNewAlso, V2WhatsNewOne). What’s new piece 1, Part G (the frame’s words, shared by Parts A to C).
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get whatsNewDone;

  /// What’s new: what a screen reader hears for a window and for the dots under the deck (V2WhatsNewCard, “Card 2 of 5”). What’s new piece 1, Part G (the frame’s words, shared by Parts A to C).
  ///
  /// In en, this message translates to:
  /// **'Card {n} of {count}'**
  String whatsNewCardOf(int n, int count);

  /// What’s new: the title of the last window, the smaller things (V2WhatsNewAlso). What’s new piece 1, Part G (the frame’s words, shared by Parts A to C).
  ///
  /// In en, this message translates to:
  /// **'Also new'**
  String get whatsNewAlsoTitle;

  /// What’s new: the line under Also new (V2WhatsNewAlso). What’s new piece 1, Part G (the frame’s words, shared by Parts A to C).
  ///
  /// In en, this message translates to:
  /// **'Smaller things in this update.'**
  String get whatsNewAlsoLine;

  /// Settings: the first row of the group with Help and contact, which opens the What’s new deck (V2SettingsWhatsNew). Hidden when the app has no cards for its version. What’s new piece 1, Part G (the frame’s words, shared by Parts A to C).
  ///
  /// In en, this message translates to:
  /// **'What’s new'**
  String get settingsWhatsNew;

  /// Settings: the line under What’s new (V2SettingsWhatsNew, “See what came in Rounds 1.6.”). {appName} is the app config’s name; {version} is the cards’ version as the stores write it. What’s new piece 1, Part G (the frame’s words, shared by Parts A to C).
  ///
  /// In en, this message translates to:
  /// **'See what came in {appName} {version}.'**
  String settingsWhatsNewDetail(String appName, String version);

  /// What’s new 1.6, card 1: its title (V2WhatsNew). At most 30 characters. What’s new piece 1, Part C: the 1.6 cards. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'React and reply'**
  String get whatsNewReactReplyTitle;

  /// What’s new 1.6, card 1: its line. At most 90 characters. What’s new piece 1, Part C: the 1.6 cards. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'Answer any message with a reaction, or reply right under it.'**
  String get whatsNewReactReplyLine;

  /// What’s new 1.6, card 1: where the feature is, beside the pin. What’s new piece 1, Part C: the 1.6 cards. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'In every chat'**
  String get whatsNewReactReplyWhere;

  /// What’s new 1.6, card 1: what a screen reader hears for its picture. What’s new piece 1, Part C: the 1.6 cards. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'A message in a chat with the reaction row open above it'**
  String get whatsNewReactReplyPictureLabel;

  /// What’s new 1.6, card 1’s picture: the friend’s message the reaction row is open over. What’s new piece 1, Part C: words inside a 1.6 card’s picture, which keep their drawn size. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'Turkey’s handled. Who’s doing snacks?'**
  String get whatsNewReactReplyPictureMessage;

  /// What’s new 1.6, card 2: its title (V2WhatsNewCard). At most 30 characters. What’s new piece 1, Part C: the 1.6 cards. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'Crew chat'**
  String get whatsNewCrewChatTitle;

  /// What’s new 1.6, card 2: its line. At most 90 characters. What’s new piece 1, Part C: the 1.6 cards. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'Talk with your whole group, not just about one event.'**
  String get whatsNewCrewChatLine;

  /// What’s new 1.6, card 2: where the feature is, beside the pin. The crew chat card sits under the group’s own card on the Crew tab. What’s new piece 1, Part C: the 1.6 cards. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'Crew tab, under your group'**
  String get whatsNewCrewChatWhere;

  /// What’s new 1.6, card 2: what a screen reader hears for its picture. What’s new piece 1, Part C: the 1.6 cards. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'The Crew tab with the crew chat card'**
  String get whatsNewCrewChatPictureLabel;

  /// What’s new 1.6, card 2’s picture: the last message on the drawn crew chat card. What’s new piece 1, Part C: words inside a 1.6 card’s picture, which keep their drawn size. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'{name}: Anyone up for bowling Friday?'**
  String whatsNewCrewChatPictureLast(String name);

  /// What’s new 1.6, card 2’s picture: beside the faces under the drawn crew chat card (“8 in The Usuals”). What’s new piece 1, Part C: words inside a 1.6 card’s picture, which keep their drawn size. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'{count} in {groupName}'**
  String whatsNewCrewChatPictureFaces(int count, String groupName);

  /// What’s new 1.6, card 3: its title. At most 30 characters. What’s new piece 1, Part C: the 1.6 cards. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'Plans from a message'**
  String get whatsNewPlansTitle;

  /// What’s new 1.6, card 3: its line. At most 90 characters. An event’s chat offers a bring list item and a cost; only the crew chat makes an event or a date poll (Caleb, Dec 15). What’s new piece 1, Part C: the 1.6 cards. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'Turn a message into a bring list item or a cost. In the crew chat, an event or date poll.'**
  String get whatsNewPlansLine;

  /// What’s new 1.6, card 3: where the feature is, beside the pin. What’s new piece 1, Part C: the 1.6 cards. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'In every chat, under your message'**
  String get whatsNewPlansWhere;

  /// What’s new 1.6, card 3: what a screen reader hears for its picture. What’s new piece 1, Part C: the 1.6 cards. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'Your message I’ll bring chips, with a suggestion under it to add it to the bring list'**
  String get whatsNewPlansPictureLabel;

  /// What’s new 1.6, card 3’s picture: the friend’s message. What’s new piece 1, Part C: words inside a 1.6 card’s picture, which keep their drawn size. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'Who’s doing snacks?'**
  String get whatsNewPlansPictureAsk;

  /// What’s new 1.6, card 3’s picture: your message, with the suggestion under it. What’s new piece 1, Part C: words inside a 1.6 card’s picture, which keep their drawn size. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'I’ll bring chips'**
  String get whatsNewPlansPictureAnswer;

  /// What’s new 1.6, card 4: its title. At most 30 characters. What’s new piece 1, Part C: the 1.6 cards; written at 1.6.0’s release prep. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'A card for every birthday'**
  String get whatsNewBirthdayTitle;

  /// What’s new 1.6, card 4: its line. At most 90 characters. What’s new piece 1, Part C: the 1.6 cards; written at 1.6.0’s release prep. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'Friends sign a secret card, see a wishlist and chip in on a gift. It opens on the day.'**
  String get whatsNewBirthdayLine;

  /// What’s new 1.6, card 4: where the feature is, beside the pin: Home’s birthday card (V2BdayHome). What’s new piece 1, Part C: the 1.6 cards; written at 1.6.0’s release prep. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'Home, two weeks before'**
  String get whatsNewBirthdayWhere;

  /// What’s new 1.6, card 4: what a screen reader hears for its picture. What’s new piece 1, Part C: the 1.6 cards; written at 1.6.0’s release prep. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'Priya’s birthday in two weeks, with a Sign the card button'**
  String get whatsNewBirthdayPictureLabel;

  /// What’s new 1.6, Also new: a line (V2WhatsNewAlso). At most 50 characters. What’s new piece 1, Part C: the 1.6 cards. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'One-off plans with people outside your group'**
  String get whatsNewAlsoOneOffs;

  /// What’s new 1.6, Also new: a line. At most 50 characters. What’s new piece 1, Part C: the 1.6 cards. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'Date polls and headcounts in the crew chat'**
  String get whatsNewAlsoPolls;

  /// What’s new 1.6, Also new: a line. At most 50 characters. What’s new piece 1, Part C: the 1.6 cards. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'Mention a friend with @, even past a mute'**
  String get whatsNewAlsoMention;

  /// What’s new 1.6, Also new: a line. At most 50 characters. What’s new piece 1, Part C: the 1.6 cards; written at 1.6.0’s release prep. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'Hosts: nudge everyone who hasn’t answered'**
  String get whatsNewAlsoNudge;

  /// What’s new 1.6, Also new: a line. At most 50 characters. What’s new piece 1, Part C: the 1.6 cards. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'Add a cost inside an event and split it'**
  String get whatsNewAlsoCost;

  /// What’s new 1.6 pictures: a made-up friend drawn in the card pictures. What’s new piece 1, Part C: words inside a 1.6 card’s picture, which keep their drawn size. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'Jordan'**
  String get whatsNewPictureJordan;

  /// What’s new 1.6 pictures: a made-up friend drawn in the card pictures. What’s new piece 1, Part C: words inside a 1.6 card’s picture, which keep their drawn size. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'Priya'**
  String get whatsNewPicturePriya;

  /// What’s new 1.6 pictures: a made-up friend drawn in the card pictures. What’s new piece 1, Part C: words inside a 1.6 card’s picture, which keep their drawn size. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'Sam'**
  String get whatsNewPictureSam;

  /// What’s new 1.6 pictures: a made-up group drawn in the card pictures. What’s new piece 1, Part C: words inside a 1.6 card’s picture, which keep their drawn size. Release prep removes it with the next release’s cards (Decided 16).
  ///
  /// In en, this message translates to:
  /// **'The Usuals'**
  String get whatsNewPictureGroup;

  /// The tour’s offer: the coral overline over its title (V2TourOffer, “NEW TO ROUNDS”). Shown in upper case. {appName} is the app config’s name. Tour piece 1, Part G (the frame’s words, shared by Parts A to C).
  ///
  /// In en, this message translates to:
  /// **'New to {appName}'**
  String tourOfferOverline(String appName);

  /// The tour’s offer: the title on the blur over the window, and the name a screen reader hears for its dialog (V2TourOffer). Tour piece 1, Part G (the frame’s words, shared by Parts A to C).
  ///
  /// In en, this message translates to:
  /// **'Take the tour'**
  String get tourOfferTitle;

  /// The tour’s offer: the heading inside the window, under its drawing of a tip (V2TourOffer). Tour piece 1, Part G (the frame’s words, shared by Parts A to C).
  ///
  /// In en, this message translates to:
  /// **'A quick look around'**
  String get tourOfferHeading;

  /// The tour’s offer: the line under the heading (V2TourOffer). {group} is the selected group’s name. Tour piece 1, Part G (the frame’s words, shared by Parts A to C).
  ///
  /// In en, this message translates to:
  /// **'A few short stops show where things are in {group}. Skip any time, or take it later from Settings.'**
  String tourOfferLine(String group);

  /// The tour’s offer: the primary button, which starts the tour (V2TourOffer). Tour piece 1, Part G (the frame’s words, shared by Parts A to C).
  ///
  /// In en, this message translates to:
  /// **'Show me'**
  String get tourOfferShowMe;

  /// The tour’s offer: the plain second button under Show me, and what a screen reader hears for the X beside the title (V2TourOffer). Both end the offer for good. Tour piece 1, Part G (the frame’s words, shared by Parts A to C).
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get tourOfferNotNow;

  /// The tour: the plain button on every tip but the last, which ends the tour (V2TourStop). Tour piece 1, Part G (the frame’s words, shared by Parts A to C).
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get tourSkip;

  /// The tour: the primary button on every tip but the last (V2TourStop). Tour piece 1, Part G (the frame’s words, shared by Parts A to C).
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get tourNext;

  /// The tour: the primary button on the last tip, which has no Skip (V2TourStopLast). Tour piece 1, Part G (the frame’s words, shared by Parts A to C).
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get tourDone;

  /// The tour: what a screen reader hears for a tip and for its dots (V2TourStop, “Tip 3 of 9”). {count} counts only the stops that will show. Tour piece 1, Part G (the frame’s words, shared by Parts A to C).
  ///
  /// In en, this message translates to:
  /// **'Tip {n} of {count}'**
  String tourTipOf(int n, int count);

  /// Settings: the row right under What’s new, which closes Settings and plays the tour from its first stop (V2SettingsTour). Hidden inside a one-off. Tour piece 1, Part G (the frame’s words, shared by Parts A to C).
  ///
  /// In en, this message translates to:
  /// **'Take the tour'**
  String get settingsTour;

  /// Settings: the line under Take the tour (V2SettingsTour, “A quick look around Rounds.”). {appName} is the app config’s name. Tour piece 1, Part G (the frame’s words, shared by Parts A to C).
  ///
  /// In en, this message translates to:
  /// **'A quick look around {appName}.'**
  String settingsTourDetail(String appName);

  /// The tour’s offer: what a screen reader hears for the small drawing of a tip inside the window (V2TourOffer). Tour piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Home’s top bar with New ringed in coral and a tip under it'**
  String get tourOfferPictureLabel;

  /// The tour: the title of stop 1, the group selector on the top bar (V2TourStopGroups). At most 30 characters (TourLimits). Tour piece 1, Part D (the pick, docs/tour-pick.md).
  ///
  /// In en, this message translates to:
  /// **'Switch group'**
  String get tourStopGroupsTitle;

  /// The tour: the line of stop 1, the group selector on the top bar (V2TourStopGroups). At most 90 characters (TourLimits). Tour piece 1, Part D (the pick, docs/tour-pick.md).
  ///
  /// In en, this message translates to:
  /// **'Move between your groups and one-offs, or start or join another group.'**
  String get tourStopGroupsLine;

  /// The tour: the title of stop 2, the bell on the top bar (V2TourStopBell). At most 30 characters (TourLimits). Tour piece 1, Part D (the pick, docs/tour-pick.md).
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get tourStopBellTitle;

  /// The tour: the line of stop 2, the bell on the top bar (V2TourStopBell). At most 90 characters (TourLimits). Tour piece 1, Part D (the pick, docs/tour-pick.md).
  ///
  /// In en, this message translates to:
  /// **'New invites, replies and reminders from all your groups land here.'**
  String get tourStopBellLine;

  /// The tour: the title of stop 3, the top bar’s New event (V2TourStop). At most 30 characters (TourLimits). Tour piece 1, Part D (the pick, docs/tour-pick.md).
  ///
  /// In en, this message translates to:
  /// **'New event'**
  String get tourStopNewEventTitle;

  /// The tour: the line of stop 3, the top bar’s New event (V2TourStop). At most 90 characters (TourLimits). Tour piece 1, Part D (the pick, docs/tour-pick.md).
  ///
  /// In en, this message translates to:
  /// **'Plan something for the whole group, or just a few of you, from here.'**
  String get tourStopNewEventLine;

  /// The tour: the title of stop 4, the choices on the first plan on Home still waiting on your answer (V2TourStopLow). At most 30 characters (TourLimits). Tour piece 1, Part D (the pick, docs/tour-pick.md).
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get tourStopReplyTitle;

  /// The tour: the line of stop 4, the choices on the first plan on Home still waiting on your answer (V2TourStopLow). At most 90 characters (TourLimits). Tour piece 1, Part D (the pick, docs/tour-pick.md).
  ///
  /// In en, this message translates to:
  /// **'Say Going, Maybe or Can’t right here, without opening the plan.'**
  String get tourStopReplyLine;

  /// The tour: the title of stop 5, the tab bar’s Events (V2TourStopEvents). At most 30 characters (TourLimits). Tour piece 1, Part D (the pick, docs/tour-pick.md).
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get tourStopEventsTitle;

  /// The tour: the line of stop 5, the tab bar’s Events (V2TourStopEvents). At most 90 characters (TourLimits). Tour piece 1, Part D (the pick, docs/tour-pick.md).
  ///
  /// In en, this message translates to:
  /// **'Every plan in the group, and the ones that already happened.'**
  String get tourStopEventsLine;

  /// The tour: the title of stop 6, the tab bar’s Crew (V2TourStopTab). At most 30 characters (TourLimits). Tour piece 1, Part D (the pick, docs/tour-pick.md).
  ///
  /// In en, this message translates to:
  /// **'Crew'**
  String get tourStopCrewTitle;

  /// The tour: the line of stop 6, the tab bar’s Crew (V2TourStopTab). At most 90 characters (TourLimits). Tour piece 1, Part D (the pick, docs/tour-pick.md).
  ///
  /// In en, this message translates to:
  /// **'Everyone in the group, their birthdays, and the crew chat.'**
  String get tourStopCrewLine;

  /// The tour: the title of stop 7, the crew chat card on the Crew tab (V2TourStopCrewChat). At most 30 characters (TourLimits). Tour piece 1, Part D (the pick, docs/tour-pick.md).
  ///
  /// In en, this message translates to:
  /// **'Crew chat'**
  String get tourStopCrewChatTitle;

  /// The tour: the line of stop 7, the crew chat card on the Crew tab (V2TourStopCrewChat). At most 90 characters (TourLimits). Tour piece 1, Part D (the pick, docs/tour-pick.md).
  ///
  /// In en, this message translates to:
  /// **'Talk with the whole group, not just about one plan.'**
  String get tourStopCrewChatLine;

  /// The tour: the title of stop 8, the Circles section on the Crew tab (V2TourStopCircles). At most 30 characters (TourLimits). Tour piece 1, Part D (the pick, docs/tour-pick.md).
  ///
  /// In en, this message translates to:
  /// **'Circles'**
  String get tourStopCirclesTitle;

  /// The tour: the line of stop 8, the Circles section on the Crew tab (V2TourStopCircles). At most 90 characters (TourLimits). Tour piece 1, Part D (the pick, docs/tour-pick.md).
  ///
  /// In en, this message translates to:
  /// **'Smaller groups inside the crew. Only the people in a circle see it and its plans.'**
  String get tourStopCirclesLine;

  /// The tour: the title of stop 9, the tab bar’s Money, the last stop (V2TourStopLast). At most 30 characters (TourLimits). Tour piece 1, Part D (the pick, docs/tour-pick.md).
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get tourStopMoneyTitle;

  /// The tour: the line of stop 9, the tab bar’s Money, the last stop (V2TourStopLast). At most 90 characters (TourLimits). Tour piece 1, Part D (the pick, docs/tour-pick.md).
  ///
  /// In en, this message translates to:
  /// **'See who owes who across every plan, and settle up.'**
  String get tourStopMoneyLine;

  /// A friend’s birthday plan: its title on the plan page and Home’s birthday cards (V2BdayPlan, V2BdayHome: Priya’s birthday). Birthday piece 1 (bday-1), Part G: the frame's strings, shared by Parts B to E.
  ///
  /// In en, this message translates to:
  /// **'{name}’s birthday'**
  String birthdayPlanTitle(String name);

  /// The button that opens a friend’s birthday plan: on their profile, Home’s birthday cards (V2BdayMember, V2BdayHome, V2BdayHomeLast, V2BdayHomeToday). Birthday piece 1 (bday-1), Part G: the frame's strings, shared by Parts B to E.
  ///
  /// In en, this message translates to:
  /// **'Open the birthday plan'**
  String get birthdayOpenPlan;

  /// Signs the group card: the button on Sign the group card and Home’s last-call card, and a Crew tile’s line until you have signed (V2BdayCard, V2BdayHomeLast, V2BdayCrew). Birthday piece 1 (bday-1), Part G: the frame's strings, shared by Parts B to E.
  ///
  /// In en, this message translates to:
  /// **'Sign the card'**
  String get birthdaySignCard;

  /// Under Open the birthday plan on a friend’s profile (V2BdayMember: Priya can’t see the plan.). Birthday piece 1 (bday-1), Part G: the frame's strings, shared by Parts B to E.
  ///
  /// In en, this message translates to:
  /// **'{name} can’t see the plan.'**
  String birthdayCantSeePlan(String name);

  /// The heading over the notes once you have signed (V2BdayCardSigned: Signed so far · 5 of 7). {total} is everyone in the group but the birthday person (Decided 3). Shown in upper case. Birthday piece 1 (bday-1), Part G: the frame's strings, shared by Parts B to E.
  ///
  /// In en, this message translates to:
  /// **'Signed so far · {count} of {total}'**
  String birthdaySignedSoFar(int count, int total);

  /// A screen reader’s line for one note on a birthday card (Builds 23: Jordan: Happy birthday, P. Cake’s on us.). Birthday piece 1 (bday-1), Part G: the frame's strings, shared by Parts B to E.
  ///
  /// In en, this message translates to:
  /// **'{name}: {words}'**
  String birthdayNoteLabel(String name, String words);

  /// Push, a friend's birthday plan opened (birthday_heads_up, V2BdayPush; bday-1 Builds 10): at the first 9 AM in your zone after it opens, 14 days ahead. Its title. Never to the birthday person. Birthday piece 1 (bday-1), Part A. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{name}’s birthday is in 2 weeks'**
  String pushBirthdayHeadsUpTitle(String name);

  /// Push, a friend's birthday plan opened (birthday_heads_up): its words, as V2BdayPush draws them once the wishlist is built (bday-1 Decided 9; bday-2 Builds 7). Tapping it opens the plan. Birthday piece 1 (bday-1), Part A; words Birthday piece 2 (bday-2), Part B. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'There’s a card to sign and a wishlist to look at. {name} can’t see any of it.'**
  String pushBirthdayHeadsUpBody(String name);

  /// Push, the last call (birthday_last_call, V2BdayPushMore; bday-1 Builds 10): at 9 AM in your zone the day before, once, only if you haven't signed. Its title. Birthday piece 1 (bday-1), Part A. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{name}’s card goes out tomorrow'**
  String pushBirthdayLastCallTitle(String name);

  /// Push, the last call (birthday_last_call): its words. {total} is everyone in the group but the birthday person (Decided 3). Tapping it opens the plan. Birthday piece 1 (bday-1), Part A. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{signed} of {total} have signed. Add yours before it goes.'**
  String pushBirthdayLastCallBody(String signed, String total);

  /// Push, your card (birthday_card, V2BdayPush; bday-1 Builds 12): to the birthday person at 9 AM in their zone on the day, past the group's mute. {name} is their own first name. Its title. Birthday piece 1 (bday-1), Part A. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'Happy birthday, {name}'**
  String pushBirthdayCardTitle(String name);

  /// Push, your card (birthday_card): its words, on a phone that can open the card. {group} is the group's name when the card went out. Tapping it opens Home with the envelope up. Birthday piece 1 (bday-1), Part A. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{group} signed a card for you. Open it.'**
  String pushBirthdayCardBody(String group);

  /// Push, your card, on a phone below the version that opens it (birthday_card, V2BdayPushMore; bday-1 Builds 12): its title. Birthday piece 1 (bday-1), Part A. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'Happy birthday, {name}'**
  String pushBirthdayCardUpdateTitle(String name);

  /// Push, your card, on a phone below birthday_plan_min_app_version (V2BdayPushMore): its words. Birthday piece 1 (bday-1), Part A. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'{group} signed a card for you. Update Rounds to open it.'**
  String pushBirthdayCardUpdateBody(String group);

  /// Push, a friend's birthday is today (birthday_today, V2BdayPushMore; bday-1 Builds 18): at 9 AM in your zone, when no card went out. Its title. Tapping it opens the crew chat. Birthday piece 1 (bday-1), Part A. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'It’s {name}’s birthday'**
  String pushBirthdayTodayTitle(String name);

  /// Push, a friend's birthday is today, when no card went out (birthday_today): its words, the card's sentence left out (Builds 18). Birthday piece 1 (bday-1), Part A. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'Say happy birthday in crew chat.'**
  String get pushBirthdayTodayBody;

  /// Push, a friend's birthday is today and the card went out (birthday_today): its title. Birthday piece 1 (bday-1), Part A. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'It’s {name}’s birthday'**
  String pushBirthdayTodayCardTitle(String name);

  /// Push, a friend's birthday is today and the card went out with more than one note (birthday_today, V2BdayPushMore): its words. Birthday piece 1 (bday-1), Part A. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'The card went out with {count} messages. Say happy birthday in crew chat.'**
  String pushBirthdayTodayCardBody(String count);

  /// Push, a friend's birthday is today and the card went out with one note (birthday_today): its title. Birthday piece 1 (bday-1), Part A. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'It’s {name}’s birthday'**
  String pushBirthdayTodayCardOneTitle(String name);

  /// Push, a friend's birthday is today and the card went out with one note (birthday_today): its words, the one-note form (push words have no plurals). Birthday piece 1 (bday-1), Part A. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals.
  ///
  /// In en, this message translates to:
  /// **'The card went out with 1 message. Say happy birthday in crew chat.'**
  String get pushBirthdayTodayCardOneBody;

  /// How long until a friend’s birthday on their plan page and Home’s heads-up card, when it isn’t a whole number of weeks (V2BdayMember: in 14 days reads birthdayPlanWeeks instead). Lower case: it follows the date. Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{today} =1{tomorrow} other{in {count} days}}'**
  String birthdayPlanCountdown(int count);

  /// How long until a friend’s birthday on their plan page and Home’s heads-up card, a whole number of weeks away (V2BdayPlan, V2BdayHome: in 2 weeks). Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{in a week} other{in {count} weeks}}'**
  String birthdayPlanWeeks(int count);

  /// How long since a friend’s birthday on their plan page after the day (V2BdayPlanAfter: 2 days ago). Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{yesterday} other{{count} days ago}}'**
  String birthdayPlanAgo(int count);

  /// The line under the plan page’s title (V2BdayPlan: Tuesday, Dec 15 · in 2 weeks; V2BdayPlanAfter: Tuesday, Dec 15 · 2 days ago). {when} is birthdayPlanCountdown or birthdayPlanAgo. Never the year. Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'{weekday}, {date} · {when}'**
  String birthdayPlanDayLine(DateTime weekday, DateTime date, String when);

  /// The plan page’s note under its title, before the card goes out (V2BdayPlan). Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'Everyone in {group} can see this page except {name}.'**
  String birthdayPlanWhoSees(String group, String name);

  /// The plan page’s note once the card has gone out (V2BdayPlanAfter). Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'The card went out on the day. This plan stays open from {name}’s profile until {date}.'**
  String birthdayPlanAfterSent(String name, DateTime date);

  /// The plan page’s note after the day when nobody signed (Builds 11). Not drawn on a board. Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'Nobody signed, so no card went out. This plan stays open from {name}’s profile until {date}.'**
  String birthdayPlanAfterNone(String name, DateTime date);

  /// The plan page’s Group card row’s title (V2BdayPlan). Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'Group card'**
  String get birthdayGroupCardTitle;

  /// The Group card row, and Home’s card the day before, while you haven’t signed (V2BdayPlan, V2BdayHomeLast). {total} is everyone in the group but the birthday person. Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total} have signed. You haven’t yet.'**
  String birthdayGroupCardNotSigned(int count, int total);

  /// The Group card row once you have signed. Not drawn on a board. Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total} have signed, you included.'**
  String birthdayGroupCardSigned(int count, int total);

  /// The Group card row once the card has gone out, before it is opened (V2BdayPlanAfter). Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'Sent with {count, plural, =1{1 message} other{{count} messages}}'**
  String birthdayGroupCardSent(int count);

  /// The Group card row once the birthday person has opened the card (V2BdayPlanAfter: Sent with 7 messages · Priya opened it). Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'Sent with {count, plural, =1{1 message} other{{count} messages}} · {name} opened it'**
  String birthdayGroupCardSentOpened(int count, String name);

  /// The Group card row after the day when nobody signed. Not drawn on a board. Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'Nobody signed, so no card went out.'**
  String get birthdayGroupCardNone;

  /// Home’s heads-up card: the line over the title, shown in capitals (V2BdayHome: Tue, Dec 15 · in 2 weeks). {countdown} is birthdayPlanCountdown. Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'{date} · {countdown}'**
  String birthdayHomeHeadsUpEyebrow(DateTime date, String countdown);

  /// Home’s heads-up card, before you sign (V2BdayHome). bday-1 held it to the card (its Decided 9); bday-2 put back the board’s words, chip-in included (bday-3 Decided 7). Birthday piece 1 (bday-1), Part B; words from Birthday piece 2 (bday-2), join.
  ///
  /// In en, this message translates to:
  /// **'Sign the card, look at the wishlist or chip in on a gift. {name} can’t see any of it.'**
  String birthdayHomeHeadsUpLine(String name);

  /// Home’s heads-up card once you have signed. Not drawn on a board. Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'You signed the card. {name} can’t see any of it.'**
  String birthdayHomeHeadsUpSignedLine(String name);

  /// Home’s card the day before, the line over the title, shown in capitals (V2BdayHomeLast: Tomorrow · Tue, Dec 15). Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow · {date}'**
  String birthdayHomeLastEyebrow(DateTime date);

  /// Home’s card the day before, for someone who hasn’t signed (V2BdayHomeLast). Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'{name}’s card goes out tomorrow'**
  String birthdayHomeLastTitle(String name);

  /// Home’s card on a friend’s birthday, the line over the title, shown in capitals (V2BdayHomeToday). Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get birthdayHomeTodayEyebrow;

  /// Home’s card on a friend’s birthday, once the card has gone out (V2BdayHomeToday). Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'The card went out with {count, plural, =1{1 message} other{{count} messages}}.'**
  String birthdayHomeTodaySent(int count);

  /// Home’s card on a friend’s birthday, once the card is opened (V2BdayHomeToday: The card went out with 7 messages. Priya opened it at 9:14 AM.). {sent} is birthdayHomeTodaySent; {time} is on this phone’s clock. Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'{sent} {name} opened it at {time}.'**
  String birthdayHomeTodayOpened(String sent, String name, String time);

  /// Home’s card on a friend’s birthday: the button that opens the crew chat (V2BdayHomeToday). Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'Say happy birthday'**
  String get birthdayHomeSayHappy;

  /// Crew tab’s Birthdays strip: what a screen reader says for a tile with an open plan, once you have signed (Builds 23). {tile} is crewBirthdayCountdownLabel. Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'{tile}. Birthday plan open.'**
  String birthdayCrewPlanLabel(String tile);

  /// Crew tab’s Birthdays strip: what a screen reader says for a tile with an open plan you haven’t signed (V2BdayCrew). Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'{tile}. Birthday plan open. You haven’t signed the card.'**
  String birthdayCrewPlanUnsignedLabel(String tile);

  /// Notifications: the row the heads-up leaves (Decided 7). Not drawn on a board; follows the push’s words (V2BdayPush), wishlist added by Birthday piece 2 (bday-2), join. Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'{name}’s birthday is in 2 weeks. There’s a card to sign and a wishlist to look at.'**
  String inboxBirthdayHeadsUp(String name);

  /// Notifications: the row the last call leaves (Decided 7). Not drawn on a board; the push’s words (V2BdayPushMore). Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'{name}’s card goes out tomorrow. Add yours before it goes.'**
  String inboxBirthdayLastCall(String name);

  /// Notifications: the row a friend’s birthday leaves on the day (Decided 7). Not drawn on a board; the push’s words (V2BdayPushMore). Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'It’s {name}’s birthday. Say happy birthday in crew chat.'**
  String inboxBirthdayToday(String name);

  /// The plan page when the plan can’t be read: closed, or the person left. Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'This plan has closed'**
  String get birthdayPlanGoneTitle;

  /// Under birthdayPlanGoneTitle. Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'A birthday plan stays open for a week after the day.'**
  String get birthdayPlanGoneMessage;

  /// The way back from a closed plan. {place} is the tab’s or person’s name. Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'Back to {place}'**
  String birthdayPlanGoneBack(String place);

  /// The plan page when its first read fails. Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this plan'**
  String get birthdayPlanLoadFailedTitle;

  /// Under birthdayPlanLoadFailedTitle. Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get birthdayPlanLoadFailedMessage;

  /// What a screen reader says for the plan page’s skeleton. Birthday piece 1 (bday-1), Part B.
  ///
  /// In en, this message translates to:
  /// **'Loading the birthday plan'**
  String get birthdayPlanLoadingLabel;

  /// Sign the group card: the title (V2BdayCard, V2BdayCardSigned: Sign Priya’s card). Birthday piece 1 (bday-1), Part C: signing.
  ///
  /// In en, this message translates to:
  /// **'Sign {name}’s card'**
  String birthdaySignTitle(String name);

  /// Sign the group card: the line under the title (V2BdayCard). {date} is the birthday, the month and day in the order of the phone’s region, never the year. Birthday piece 1 (bday-1), Part C: signing.
  ///
  /// In en, this message translates to:
  /// **'{name} opens it on the day, {date}, and not before.'**
  String birthdaySignOpensOn(String name, DateTime date);

  /// Sign the group card: the note field’s label (V2BdayCard). At most birthday_note_max_length characters, with no counter, as the chat box. Birthday piece 1 (bday-1), Part C: signing.
  ///
  /// In en, this message translates to:
  /// **'Your message'**
  String get birthdaySignField;

  /// Sign the group card, before you sign: the heading over everyone’s notes so far (V2BdayCard: Signed so far · 4). Once you have signed it reads birthdaySignedSoFar (5 of 7). Shown in upper case. Birthday piece 1 (bday-1), Part C: signing.
  ///
  /// In en, this message translates to:
  /// **'Signed so far · {count}'**
  String birthdaySignSoFar(int count);

  /// Sign the group card, signed: the row that replaces the field (V2BdayCardSigned). Birthday piece 1 (bday-1), Part C: signing.
  ///
  /// In en, this message translates to:
  /// **'You signed'**
  String get birthdaySignYouSigned;

  /// Sign the group card, signed: the line under You signed while the note can still change (V2BdayCardSigned). {date} is the birthday, month and day, never the year. Birthday piece 1 (bday-1), Part C: signing.
  ///
  /// In en, this message translates to:
  /// **'You can change it until the card goes out on {date}.'**
  String birthdaySignChangeUntil(DateTime date);

  /// Sign the group card, signed, once the card has gone out and the note can no longer change: the line under You signed, with no Edit. No board draws it (Part C, decision C4). Birthday piece 1 (bday-1), Part C: signing.
  ///
  /// In en, this message translates to:
  /// **'Your note went out with the card.'**
  String get birthdaySignWentOut;

  /// Sign the group card, signed: the small button that brings the field back with your note in it (V2BdayCardSigned). Birthday piece 1 (bday-1), Part C: signing.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get birthdaySignEdit;

  /// Sign the group card, signed: what a screen reader says for Edit. Birthday piece 1 (bday-1), Part C: signing.
  ///
  /// In en, this message translates to:
  /// **'Edit your message'**
  String get birthdaySignEditLabel;

  /// Sign the group card: the button once your note is in, with a check, greyed (Motion 34 · Signing the card). Birthday piece 1 (bday-1), Part C: signing.
  ///
  /// In en, this message translates to:
  /// **'Signed'**
  String get birthdaySignSigned;

  /// Sign the group card: Sign the card while the note is on its way. Birthday piece 1 (bday-1), Part C: signing.
  ///
  /// In en, this message translates to:
  /// **'Signing'**
  String get birthdaySignSigning;

  /// Sign the group card: the name under your own note (V2BdayCardSigned). Your face keeps your initial. Birthday piece 1 (bday-1), Part C: signing.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get birthdaySignYou;

  /// Sign the group card, signed: who hasn’t signed yet, in name order (V2BdayCardSigned: Still to sign: Alex and Tess. Rounds reminds them the day before.). {names} is birthdaySignNamesPair and birthdaySignNamesMore. {appName} is the app config’s name. From the day before on it reads birthdaySignStillToSignNow. Birthday piece 1 (bday-1), Part C: signing.
  ///
  /// In en, this message translates to:
  /// **'Still to sign: {names}. {appName} reminds them the day before.'**
  String birthdaySignStillToSign(String names, String appName);

  /// Sign the group card, from the day before on, when the reminder has gone or is going: who hasn’t signed yet, in name order. No board draws it (Part C, decision C5). Birthday piece 1 (bday-1), Part C: signing.
  ///
  /// In en, this message translates to:
  /// **'Still to sign: {names}.'**
  String birthdaySignStillToSignNow(String names);

  /// Sign the group card: the last two names in Still to sign (Alex and Tess). {first} may itself be a list from birthdaySignNamesMore. Birthday piece 1 (bday-1), Part C: signing.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}'**
  String birthdaySignNamesPair(String first, String second);

  /// Sign the group card: one more name in a longer Still to sign, before the last two are joined by birthdaySignNamesPair (Alex, Dana and Tess). Birthday piece 1 (bday-1), Part C: signing.
  ///
  /// In en, this message translates to:
  /// **'{names}, {next}'**
  String birthdaySignNamesMore(String names, String next);

  /// Sign the group card: the problem toast when signing or saving an edit fails, with Retry. Birthday piece 1 (bday-1), Part C: signing.
  ///
  /// In en, this message translates to:
  /// **'Your message didn’t go through. Check your connection and try again.'**
  String get birthdaySignFailed;

  /// Sign the group card: the toast when an edit reaches the server after the card went out (Builds 3). Birthday piece 1 (bday-1), Part C: signing.
  ///
  /// In en, this message translates to:
  /// **'The card has gone out, so your message can’t change now.'**
  String get birthdaySignTooLate;

  /// Sign the group card: what a screen reader says while it loads. Birthday piece 1 (bday-1), Part C: signing.
  ///
  /// In en, this message translates to:
  /// **'Loading the card'**
  String get birthdaySignLoading;

  /// Sign the group card: the error state’s title when it can’t load. Birthday piece 1 (bday-1), Part C: signing.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the card'**
  String get birthdaySignLoadFailedTitle;

  /// Sign the group card: the title when the plan can’t be read: closed, or you are no longer in the group. Birthday piece 1 (bday-1), Part C: signing.
  ///
  /// In en, this message translates to:
  /// **'This plan isn’t open'**
  String get birthdaySignNotFoundTitle;

  /// Sign the group card: the line under This plan isn’t open. Birthday piece 1 (bday-1), Part C: signing.
  ///
  /// In en, this message translates to:
  /// **'It may have closed, or you’re no longer in the group.'**
  String get birthdaySignNotFoundMessage;

  /// The birthday the card is for, over the envelope's greeting (in upper case, with the cake) and over the card's greeting (V2BdayEnvelope, V2BdayCardOpen: Tuesday, Dec 15). Never the year. Birthday piece 1 (bday-1), Part D: the card.
  ///
  /// In en, this message translates to:
  /// **'{weekday}, {date}'**
  String birthdayCardDay(DateTime weekday, DateTime date);

  /// Over the envelope's greeting in place of the date, in upper case, when cards came from two groups or more: which envelope this is (Decided 11: 1 of 2, then 2 of 2). The date moves under the greeting. No board draws it. Birthday piece 1 (bday-1), Part D: the card.
  ///
  /// In en, this message translates to:
  /// **'{at} of {count}'**
  String birthdayCardPlace(int at, int count);

  /// The greeting on the envelope and the card (V2BdayEnvelope, V2BdayCardOpen: Happy birthday, Priya). On the card the name starts its own line, in coral. {name} is the birthday person's first name. Birthday piece 1 (bday-1), Part D: the card.
  ///
  /// In en, this message translates to:
  /// **'Happy birthday, {name}'**
  String birthdayGreeting(String name);

  /// The greeting on the envelope and the card when the birthday person's name couldn't be read. No board draws it. Birthday piece 1 (bday-1), Part D: the card.
  ///
  /// In en, this message translates to:
  /// **'Happy birthday'**
  String get birthdayGreetingNoName;

  /// The envelope's title in its window, and the name a screen reader hears for the envelope's dialog (V2BdayEnvelope; Builds 23). Birthday piece 1 (bday-1), Part D: the card.
  ///
  /// In en, this message translates to:
  /// **'A card from {group}'**
  String birthdayCardFrom(String group);

  /// The line under the envelope's title (V2BdayEnvelope: Seven friends signed it for you.). The count is the notes on the card, less any from people the birthday person blocked (Builds 14). {word} is the count as a word, one to ten (`birthdaySignerWord`), else other, when {count} is written in figures. Birthday piece 1 (bday-1), Part D: the card.
  ///
  /// In en, this message translates to:
  /// **'{word, select, one{One friend signed it for you.} two{Two friends signed it for you.} three{Three friends signed it for you.} four{Four friends signed it for you.} five{Five friends signed it for you.} six{Six friends signed it for you.} seven{Seven friends signed it for you.} eight{Eight friends signed it for you.} nine{Nine friends signed it for you.} ten{Ten friends signed it for you.} other{{count} friends signed it for you.}}'**
  String birthdayCardSigners(String word, int count);

  /// What a screen reader hears for the envelope's picture (V2BdayEnvelope). Birthday piece 1 (bday-1), Part D: the card.
  ///
  /// In en, this message translates to:
  /// **'A sealed envelope from {group}, addressed to {name}'**
  String birthdayEnvelopePicture(String group, String name);

  /// What a screen reader hears for the envelope's picture when the birthday person's name couldn't be read. No board draws it. Birthday piece 1 (bday-1), Part D: the card.
  ///
  /// In en, this message translates to:
  /// **'A sealed envelope from {group}'**
  String birthdayEnvelopePictureNoName(String group);

  /// The envelope's main button, which opens the card (V2BdayEnvelope, Motion 49). Birthday piece 1 (bday-1), Part D: the card.
  ///
  /// In en, this message translates to:
  /// **'Open it'**
  String get birthdayEnvelopeOpen;

  /// The envelope's second button: the window goes and the card waits on Home for the day (V2BdayEnvelope, Builds 13). Birthday piece 1 (bday-1), Part D: the card.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get birthdayEnvelopeLater;

  /// The line under the card's greeting (V2BdayCardOpen: The Usuals signed a card for you.). Birthday piece 1 (bday-1), Part D: the card.
  ///
  /// In en, this message translates to:
  /// **'{group} signed a card for you.'**
  String birthdayCardSigned(String group);

  /// What a screen reader hears for the card's sheet of notes (V2BdayCardOpen). Birthday piece 1 (bday-1), Part D: the card.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get birthdayCardMessages;

  /// What a screen reader hears for the card's close button, the X at its top (V2BdayCardOpen). Birthday piece 1 (bday-1), Part D: the card.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get birthdayCardClose;

  /// Under the last note on the card (V2BdayCardThanks). Birthday piece 1 (bday-1), Part D: the card.
  ///
  /// In en, this message translates to:
  /// **'That’s everyone. The card stays on your profile.'**
  String get birthdayCardEnd;

  /// The button at the card's end: it closes the card and opens the group's crew chat with the thanks in the message box (V2BdayCardThanks, Builds 15). Only on a card that came today. Birthday piece 1 (bday-1), Part D: the card.
  ///
  /// In en, this message translates to:
  /// **'Say thanks in crew chat'**
  String get birthdayCardSayThanks;

  /// What Say thanks puts in the crew chat's message box, for the birthday person to send or change (Builds 15, Decided 10). Birthday piece 1 (bday-1), Part D: the card.
  ///
  /// In en, this message translates to:
  /// **'Thank you, everyone! I loved the card.'**
  String get birthdayCardThanksDraft;

  /// The overline on Home's card on your birthday (V2BdayHomeDay: TODAY · YOUR BIRTHDAY). Shown in upper case. Birthday piece 1 (bday-1), Part E.
  ///
  /// In en, this message translates to:
  /// **'Today · your birthday'**
  String get birthdayYourDayOverline;

  /// The title of Home's card on your birthday (V2BdayHomeDay: A card from The Usuals). {group} is the group's name as the card keeps it. Birthday piece 1 (bday-1), Part E.
  ///
  /// In en, this message translates to:
  /// **'A card from {group}'**
  String birthdayCardFromGroup(String group);

  /// How many notes are on a birthday card, beside the signers' faces on Home's card on your birthday (V2BdayHomeDay: 7 messages). Birthday piece 1 (bday-1), Part E.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 message} other{{count} messages}}'**
  String birthdayMessageCount(int count);

  /// A screen reader's line for the signers' faces on Home's card on your birthday (V2BdayHomeDay). Birthday piece 1 (bday-1), Part E.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 friend signed it} other{{count} friends signed it}}'**
  String birthdaySignersLabel(int count);

  /// The button on Home's card on your birthday, which opens the card (V2BdayHomeDay: Open your card). Birthday piece 1 (bday-1), Part E.
  ///
  /// In en, this message translates to:
  /// **'Open your card'**
  String get birthdayOpenYourCard;

  /// The heading over your profile's birthday cards (V2BdayYouCards: BIRTHDAY CARDS). Shown in upper case. Birthday piece 1 (bday-1), Part E.
  ///
  /// In en, this message translates to:
  /// **'Birthday cards'**
  String get youBirthdayCardsHeading;

  /// The line under a group's name in your profile's Birthday cards: the birthday it was for, with its year, and how many notes it has (V2BdayYouCards: Dec 15, 2026 · 7 messages). Birthday piece 1 (bday-1), Part E.
  ///
  /// In en, this message translates to:
  /// **'{day} · {count, plural, =1{1 message} other{{count} messages}}'**
  String youBirthdayCardLine(DateTime day, int count);

  /// Under your profile's Birthday cards (V2BdayYouCards). Birthday piece 1 (bday-1), Part E.
  ///
  /// In en, this message translates to:
  /// **'Only you see your cards.'**
  String get youBirthdayCardsOnlyYou;

  /// The crew chat's line on someone's birthday, for everyone in the group, the birthday person too (V2BdayCrewChatDay: Priya’s birthday is today). The part that reads as birthdayPlanTitle is drawn bolder. Also the crew chat card's line while it is the last thing said. Birthday piece 1 (bday-1), Part E.
  ///
  /// In en, this message translates to:
  /// **'{name}’s birthday is today'**
  String chatLineBirthdayToday(String name);

  /// The birthday plan's Gift chip-in row: its heading (V2BdayPlan, V2BdayPlanAfter). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Gift chip-in'**
  String get chipInRowTitle;

  /// The Gift chip-in row's line while nobody has started one; a tap opens Start a chip-in (Builds 1). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Start a chip-in'**
  String get chipInRowStart;

  /// The Gift chip-in row's line (V2BdayPlan: Stand mixer · $140 of $220 · Jordan’s organizing). Over the target it reads $240 of $220 (Decided 5). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'{gift} · {paid} of {target} · {name}’s organizing'**
  String chipInRowLine(String gift, String paid, String target, String name);

  /// The Gift chip-in row's line when you started the chip-in. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'{gift} · {paid} of {target} · You’re organizing'**
  String chipInRowLineYours(String gift, String paid, String target);

  /// The Gift chip-in row's line when the chip-in couldn't be read; a tap reads it again. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the chip-in. Tap to try again.'**
  String get chipInRowFailed;

  /// What a screen reader says for the Gift chip-in row: its heading and its line. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Gift chip-in. {line}'**
  String chipInRowLabel(String line);

  /// Start a chip-in: the title in the middle of the top bar (V2BdayChipInNew). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Start a chip-in'**
  String get chipInStartTitle;

  /// The organizer's form for changing the gift, link and target: its title (Decided 6). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Change the chip-in'**
  String get chipInChangeTitle;

  /// Start a chip-in: the gift's field label (V2BdayChipInNew). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'The gift'**
  String get chipInGiftLabel;

  /// Start a chip-in: the link's field label (V2BdayChipInNew). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Link, if there is one'**
  String get chipInLinkLabel;

  /// Start a chip-in: the target amount's field label (V2BdayChipInNew). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get chipInTargetLabel;

  /// Start a chip-in: the footnote under the fields (V2BdayChipInNew). {appName} is the app config's name; {name} is the birthday person. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'You’re the organizer. Friends pay you with your pay links, and you buy the gift. {appName} never moves the money. {name} can’t see this.'**
  String chipInStartNote(String appName, String name);

  /// Start a chip-in: the button pinned at the bottom (V2BdayChipInNew). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Start the chip-in'**
  String get chipInStartButton;

  /// Start the chip-in while it is on its way. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Starting the chip-in'**
  String get chipInStarting;

  /// Change the chip-in: the button pinned at the bottom. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get chipInSave;

  /// Save on Change the chip-in while it is on its way. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get chipInSaving;

  /// Change the chip-in: the button that removes it, while nobody else has marked paid (Decided 6). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Cancel the chip-in'**
  String get chipInCancelChipIn;

  /// Cancel the chip-in while it is on its way. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Cancelling the chip-in'**
  String get chipInCancelling;

  /// Change the chip-in: the line in place of Cancel the chip-in once anyone else has marked paid (Decided 6). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Friends have chipped in, so it can’t be cancelled now.'**
  String get chipInCantCancel;

  /// The sheet that asks before cancelling: its title. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Cancel the chip-in?'**
  String get chipInCancelAskTitle;

  /// The sheet that asks before cancelling: its line. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'The plan goes back to Start a chip-in.'**
  String get chipInCancelAskMessage;

  /// The sheet that asks before cancelling: the button that keeps the chip-in. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get chipInCancelKeep;

  /// The toast on the plan once the chip-in is cancelled. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Chip-in cancelled'**
  String get chipInCancelled;

  /// The chip-in's top bar: the organizer's pencil, for a screen reader (Decided 6). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Change the chip-in'**
  String get chipInChange;

  /// The chip-in: who started it, under the gift (V2BdayChipIn: Jordan’s organizing). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'{name}’s organizing'**
  String chipInOrganising(String name);

  /// The chip-in: under the gift, when you started it. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'You’re organizing'**
  String get chipInYouOrganise;

  /// The chip-in: who is organizing, then the gift's site (V2BdayChipIn: Jordan’s organizing · example.com). A tap opens the link. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'{who} · {site}'**
  String chipInOrganisingWithLink(String who, String site);

  /// What a screen reader says for the organizer's line when the gift has a link. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Open {site}'**
  String chipInOpenLink(String site);

  /// The chip-in: under the amount in so far (V2BdayChipIn: of $220 · $80 to go). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'of {target} · {left} to go'**
  String chipInOf(String target, String left);

  /// The chip-in: under the amount in so far once the target is reached or passed (Decided 5). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'of {target}'**
  String chipInOfReached(String target);

  /// What a screen reader says for the amount in so far and the bar. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'{paid} of {target} in'**
  String chipInProgressLabel(String paid, String target);

  /// The chip-in: the heading over who has marked paid (V2BdayChipIn: Who’s in · 5). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Who’s in · {count}'**
  String chipInWhoIn(int count);

  /// The chip-in: in place of the tiles while nobody has marked paid. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Nobody has chipped in yet.'**
  String get chipInNobodyYet;

  /// The chip-in: your own tile's name (Motion 33: You). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get chipInYou;

  /// What a screen reader says for one tile under Who’s in. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'{name}, {amount}'**
  String chipInShareLabel(String name, String amount);

  /// The chip-in: the footnote under Who’s in (V2BdayChipIn). {appName} is the app config's name. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'{name} can’t see this. {appName} never moves the money.'**
  String chipInPrivate(String name, String appName);

  /// The chip-in, to the organizer with no pay links: a tap opens Edit profile, where they are (Decided 4). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Add your pay links so friends can pay you.'**
  String get chipInAddPayLinks;

  /// The chip-in: the button pinned at the bottom (V2BdayChipIn). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Chip in'**
  String get chipInButton;

  /// The chip-in: the button pinned at the bottom once you have marked paid. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Change your part'**
  String get chipInChangeYours;

  /// Chip in: the sheet's title (V2BdayChipInPay: Chip in for the stand mixer). {gift} starts small unless it is a name such as iPad. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Chip in for the {gift}'**
  String chipInPayTitle(String gift);

  /// Chip in: the sheet's line (V2BdayChipInPay). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Pay {name}, then mark it paid.'**
  String chipInPaySubtitle(String name);

  /// Chip in: the sheet's line for the organizer, who has no pay links to use (Builds 5). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'You’re the organizer, so there’s nobody to pay. Mark your part paid.'**
  String get chipInPaySubtitleOrganiser;

  /// Chip in: the sheet's line once you have marked paid. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'You’re in for {amount}. Change it or take it back.'**
  String chipInPaySubtitleIn(String amount);

  /// Chip in: the amount field's label (V2BdayChipInPay). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Your amount'**
  String get chipInYourAmount;

  /// Chip in: in place of the ways to pay when the organizer has none (Decided 4). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'{name} hasn’t added a way to be paid yet.'**
  String chipInNoPayLinks(String name);

  /// The note Venmo opens with. Venmo notes can be public, so it names neither the gift nor the birthday person. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Gift chip-in'**
  String get chipInVenmoNote;

  /// Chip in: the line under the circles once you mark paid (Motion 6). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'You’re in for {amount}.'**
  String chipInPaidLine(String amount);

  /// Chip in: the ghost button that takes your part back, once you have marked paid. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Take back your {amount}'**
  String chipInTakeBack(String amount);

  /// Take back while it is on its way. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Taking it back'**
  String get chipInTakingBack;

  /// What a screen reader says while the chip-in loads. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Loading the chip-in'**
  String get chipInLoading;

  /// The chip-in's error state: its heading. Try again is under it. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the chip-in'**
  String get chipInLoadFailedTitle;

  /// The chip-in's way-back state, when it was cancelled or the plan has closed. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'This chip-in isn’t open'**
  String get chipInGoneTitle;

  /// The line under This chip-in isn’t open. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'It may have been cancelled, or the plan has closed.'**
  String get chipInGoneMessage;

  /// The toast when a second chip-in is refused; the first opens (Done when 1). Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Someone has just started one. Here it is.'**
  String get chipInProblemStarted;

  /// The toast when someone who isn't the organizer tries to change or cancel the chip-in. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Only the organizer can change this.'**
  String get chipInProblemNotOrganiser;

  /// The toast when cancelling is refused because someone else marked paid. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Friends have chipped in, so it can’t be cancelled now.'**
  String get chipInProblemOthersPaid;

  /// The toast when the server refuses a gift, link or amount. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'That didn’t go through. Check the gift and amounts and try again.'**
  String get chipInProblemRefused;

  /// The toast when the chip-in or plan has gone. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'This chip-in isn’t open any more.'**
  String get chipInProblemNotFound;

  /// The toast when the server can't be reached. {appName} is the app config's name. Birthday piece 3 (bday-3), Part B.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t reach {appName}. Check your connection and try again.'**
  String chipInProblemUnreachable(String appName);

  /// A friend's wishlist: the end of the tile of the wish whose link is the plan's gift chip-in's, in place of Claim (V2BdayWish: The group’s chip-in). Tapping it opens the chip-in. Birthday piece 3 (bday-3), Part C.
  ///
  /// In en, this message translates to:
  /// **'The group’s chip-in'**
  String get wishlistGroupChipIn;

  /// A friend's wishlist: what a screen reader hears for “The group’s chip-in” on a wish. Birthday piece 3 (bday-3), Part C.
  ///
  /// In en, this message translates to:
  /// **'The group’s chip-in for {wish}. Opens the chip-in.'**
  String wishlistGroupChipInLabel(String wish);

  /// The last tile of an event in the album and on the event chat's photos card, over its picture: how many more photos there are (V2Album). Photos piece 1, shared.
  ///
  /// In en, this message translates to:
  /// **'+{count}'**
  String photosMore(int count);

  /// The event's second page, beside Details, and its half of the switch while there are no photos (V2PhotosEmpty). Photos piece 1, Part B: its words go under this one, all starting photosEvent.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get photosEventPage;

  /// The Photos half of the event's switch once the event has photos (V2PhotosAll: Photos · 24). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Photos · {count}'**
  String photosEventPageCount(int count);

  /// What a screen reader hears after the Photos half of the switch while photos from this phone are still uploading, where the board draws a small ring (V2PhotosUploadingEvent). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Photos, adding'**
  String get photosEventPageAdding;

  /// The event's first page, the event as it has always been, and its half of the switch (V2EventDetails). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get photosEventDetails;

  /// What a screen reader hears for the Details and Photos switch (V2EventDetails). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Event pages'**
  String get photosEventPagesLabel;

  /// The line over an event's photos when only you have added any (V2PhotosFew). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo} other{{count} photos}} from you'**
  String photosEventFromYou(int count);

  /// The line over an event's photos when one other person added them all (V2PhotosFew). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo} other{{count} photos}} from {name}'**
  String photosEventFromOne(int count, String name);

  /// The line over an event's photos when you and one other person added them (V2PhotosFew: 3 photos from Sam and you). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo} other{{count} photos}} from {name} and you'**
  String photosEventFromOneAndYou(int count, String name);

  /// The line over an event's photos when two other people added them (V2PhotosUpcoming: 3 photos from Jordan and Priya). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo} other{{count} photos}} from {first} and {second}'**
  String photosEventFromTwo(int count, String first, String second);

  /// The line over an event's photos when three or more people added them, or someone who has left the group did (V2PhotosAll: 24 photos from 6 people). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo} other{{count} photos}} from {people, plural, =1{1 person} other{{people} people}}'**
  String photosEventFromPeople(int count, int people);

  /// The small button beside the count line that opens Add photos (V2PhotosAll). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get photosEventAdd;

  /// The button of an event with no photos, the title of the sheet it opens, and what a screen reader hears for the + in the top bar once the page is scrolled (V2PhotosEmpty, V2PhotosAdd, V2PhotosScrolled). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Add photos'**
  String get photosEventAddPhotos;

  /// The heading of an event's Photos page with no photos (V2PhotosEmpty). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'No photos yet'**
  String get photosEventEmptyTitle;

  /// Under No photos yet on an event that is over (V2PhotosEmpty). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Add yours. Everyone in this event can see and save them.'**
  String get photosEventEmptyPast;

  /// Under No photos yet on an event that is on, or still to come (V2PhotosLiveEmpty). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Add them as the night goes on. Everyone in the event sees them right away.'**
  String get photosEventEmptyLive;

  /// The heading when an event's photos couldn't be read (V2PhotosError). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the photos'**
  String get photosEventErrorTitle;

  /// Under Couldn’t load the photos (V2PhotosError). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again. Nothing has been lost.'**
  String get photosEventErrorMessage;

  /// What a screen reader hears while an event's photos load (V2PhotosLoading). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Loading photos'**
  String get photosEventLoading;

  /// The line under Add photos in its sheet (V2PhotosAdd: To Bonfire night. Everyone in the event sees them.). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'To {event}. Everyone in the event sees them.'**
  String photosEventSheetLine(String event);

  /// Add photos: opens the phone's own photo picker (V2PhotosAdd). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Choose from your phone'**
  String get photosEventChoose;

  /// Under Choose from your phone (V2PhotosAdd: Up to 20 at a time). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Up to {limit} at a time'**
  String photosEventChooseNote(int limit);

  /// Add photos: opens the phone's own camera (V2PhotosAdd). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get photosEventTake;

  /// The card over the photos while photos from this phone upload (V2PhotosUploading: Adding 8 photos). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Adding 1 photo} other{Adding {count} photos}}'**
  String photosEventAdding(int count);

  /// Under Adding 8 photos (V2PhotosUploading: 5 done. You can leave, they keep going.). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'{done} done. You can leave, they keep going.'**
  String photosEventAddingDone(int done);

  /// The card over the photos when photos from this phone didn't go and can be tried again (V2PhotosFailed: 2 photos didn’t upload). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo didn’t upload} other{{count} photos didn’t upload}}'**
  String photosEventFailed(int count);

  /// Under 2 photos didn’t upload (V2PhotosFailed: Only you see these two.). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Only you see this one.} =2{Only you see these two.} other{Only you see these.}}'**
  String photosEventFailedNote(int count);

  /// The button on the card that tries the failed photos again, and what a screen reader hears for a failed photo's tile (V2PhotosFailed). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get photosEventTryAgain;

  /// The card over the photos when photos from this phone were refused and trying again can't help. No board draws it; it takes V2PhotosFailed's card. Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo can’t be added} other{{count} photos can’t be added}}'**
  String photosEventCantAdd(int count);

  /// Under 2 photos can’t be added, when the event holds as many photos as it can. Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'This event is full.'**
  String get photosEventCantAddFull;

  /// Under 2 photos can’t be added, when the group's Rounds+ ran out on the way. Rounds+ is the pass's name. Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Rounds+ has ended for this group.'**
  String get photosEventCantAddEnded;

  /// Under 2 photos can’t be added, when the event was cancelled on the way. Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'This event was cancelled.'**
  String get photosEventCantAddCancelled;

  /// Under 2 photos can’t be added, for any other reason trying again can't fix. Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Your phone couldn’t read them, or the event is gone.'**
  String get photosEventCantAddOther;

  /// The button on the card that takes the refused photos off the page, and what a screen reader hears for a refused photo's tile. Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get photosEventRemoveFailed;

  /// The card over the photos while the phone is offline and photos wait to upload (V2PhotosOffline). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'You’re offline'**
  String get photosEventOfflineTitle;

  /// Under You’re offline (V2PhotosOffline: 3 photos will add when you’re back.). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo will add when you’re back.} other{{count} photos will add when you’re back.}}'**
  String photosEventOfflineNote(int count);

  /// The card over the photos once the event holds as many as it can (V2PhotosFull). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'This event is full'**
  String get photosEventFullTitle;

  /// Under This event is full (V2PhotosFull: It holds 300 photos. Remove one to add another.). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'It holds {limit} photos. Remove one to add another.'**
  String photosEventFullNote(int limit);

  /// What a screen reader hears for a photo on an event's Photos page. Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Photo from {name}'**
  String photosEventPhoto(String name);

  /// What a screen reader hears for a photo you added, on an event's Photos page. Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Your photo'**
  String get photosEventPhotoYours;

  /// What a screen reader hears for a photo whose adder has left the group. Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get photosEventPhotoSomeone;

  /// What a screen reader hears for a photo still on its way from this phone (V2PhotosUploading). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Photo uploading'**
  String get photosEventUploading;

  /// What a screen reader hears for a photo waiting for the phone to be back online (V2PhotosOffline). Photos piece 1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Photo waiting to upload'**
  String get photosEventWaiting;

  /// Saves the open photo to the phone (V2PhotoOpen). Photos piece 1, Part C: its words go under this one, all starting photoOpen.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get photoOpenSave;

  /// The open photo's Save button once the photo is on the phone, beside a check (Motion 55). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get photoOpenSaved;

  /// Opens the phone's share sheet with the open photo (V2PhotoOpen, V2PhotoShare). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get photoOpenShare;

  /// What a screen reader says for the open photo's X, which closes it back to its tile (V2PhotoOpen). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get photoOpenClose;

  /// What a screen reader says for the open photo's three dots, which open its menu (V2PhotoOpen). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get photoOpenMore;

  /// The middle of the open photo's top bar: which of its event's photos is showing (V2PhotoOpen). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'{position} of {count}'**
  String photoOpenCount(int position, int count);

  /// Under the open photo, in place of a first name, on a photo the person added themselves (V2PhotoMenuOwn). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get photoOpenYou;

  /// Under the open photo, in place of a first name, when whoever added it has left the group, so their name can't be read. No board draws it. Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Someone'**
  String get photoOpenSomeone;

  /// What a screen reader says for the open photo. The name is a first name or photoOpenSomeone; the when is its day and time on this phone. Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Photo {position} of {count}, added by {name}, {when}'**
  String photoOpenLabel(int position, int count, String name, String when);

  /// What a screen reader says for the open photo when the person added it themselves. Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Photo {position} of {count}, added by you, {when}'**
  String photoOpenLabelYours(int position, int count, String when);

  /// The toast once the open photo is in the phone's photos (V2PhotoSaved). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Saved to your phone'**
  String get photoOpenSavedToast;

  /// The toast when the open photo couldn't be saved to the phone, with Retry. No board draws it. Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save the photo. Try again.'**
  String get photoOpenSaveFailed;

  /// The sheet after Save when adding to the phone's photos is turned off for the app (V2PhotoSaveOff). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'{appName} can’t save photos'**
  String photoOpenSaveOffTitle(String appName);

  /// Under photoOpenSaveOffTitle: what to do (V2PhotoSaveOff). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Adding to your photos is turned off for {appName}. Turn it on in Settings, then save again.'**
  String photoOpenSaveOffMessage(String appName);

  /// The main button of the sheet that says photos can't be saved: opens the phone's Settings on the app's page (V2PhotoSaveOff). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get photoOpenSaveOffSettings;

  /// Closes the sheet that says photos can't be saved (V2PhotoSaveOff). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get photoOpenSaveOffNotNow;

  /// The name the open photo is shared and saved under, shown at the top of the phone's share sheet (V2PhotoShare). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Photo from {event}'**
  String photoOpenShareName(String event);

  /// The name the open photo is shared and saved under while its event's name can't be read. No board draws it. Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'{appName} photo'**
  String photoOpenShareNamePlain(String appName);

  /// The toast when the open photo couldn't be fetched to share, with Retry. No board draws it. Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t share the photo. Check your connection and try again.'**
  String get photoOpenShareFailed;

  /// The title of the open photo's menu on a photo the person added (V2PhotoMenuOwn). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Your photo'**
  String get photoOpenMenuYours;

  /// The title of the open photo's menu on a friend's photo, by their first name (V2PhotoMenu, V2PhotoMenuOther). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'{name}’s photo'**
  String photoOpenMenuTheirs(String name);

  /// The title of the open photo's menu when whoever added it has left the group. No board draws it. Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Someone’s photo'**
  String get photoOpenMenuSomeones;

  /// The open photo's menu, on a friend's photo, and the button that confirms it (V2PhotoMenu, V2PhotoReport). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Report photo'**
  String get photoOpenReport;

  /// The open photo's menu, for whoever added the photo, the event's host and the group's owner, and the button that confirms it (V2PhotoMenu, V2PhotoRemove). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get photoOpenRemove;

  /// Asks before a photo is removed (V2PhotoRemove). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Remove this photo?'**
  String get photoOpenRemoveTitle;

  /// Under photoOpenRemoveTitle (V2PhotoRemove). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'It’s removed for everyone in the group, and from the album. Copies people saved stay on their phones.'**
  String get photoOpenRemoveMessage;

  /// Backs out of removing or reporting the open photo (V2PhotoRemove, V2PhotoReport). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get photoOpenCancel;

  /// The toast on the screen under, once the open photo has been removed and has closed (V2PhotoRemoved). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Photo removed'**
  String get photoOpenRemovedToast;

  /// The toast when removing the open photo didn't go through, with Retry. No board draws it. Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t remove the photo. Check your connection and try again.'**
  String get photoOpenRemoveFailed;

  /// Asks before a friend's photo is reported (V2PhotoReport). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Report this photo?'**
  String get photoOpenReportTitle;

  /// Under photoOpenReportTitle, naming who added the photo (V2PhotoReport). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'It’s hidden for you right away and sent to the {appName} team to review. {name} isn’t told who reported it.'**
  String photoOpenReportMessage(String appName, String name);

  /// Under photoOpenReportTitle when whoever added the photo has left the group. No board draws it. Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'It’s hidden for you right away and sent to the {appName} team to review. Whoever added it isn’t told who reported it.'**
  String photoOpenReportMessageSomeone(String appName);

  /// The toast on the screen under, once the open photo has been reported and has closed (V2PhotoReported). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Thanks. It’s hidden for you while we look.'**
  String get photoOpenReportedToast;

  /// The toast when reporting the open photo didn't go through, with Retry. No board draws it. Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send the report. Check your connection and try again.'**
  String get photoOpenReportFailed;

  /// The toast on the screen under, when someone else removed the photo while it was open, so it closed (V2PhotoGone). Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'That photo was just removed'**
  String get photoOpenGoneToast;

  /// The open photo when it was opened without its tile, such as from a link, and its event's photos couldn't be read. No board draws it. Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this photo'**
  String get photoOpenLoadFailedTitle;

  /// Under photoOpenLoadFailedTitle. Photos piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get photoOpenLoadFailedMessage;

  /// The group album's title, its card on Crew and its row in Group settings (V2Album, V2AlbumCrew, V2AlbumManage). Photos piece 1, Part D: its words go under this one, all starting photosAlbum.
  ///
  /// In en, this message translates to:
  /// **'Album'**
  String get photosAlbumTitle;

  /// The line under the album's title once it has photos: the group's name, then photosAlbumCounts (V2Album: The Usuals · 85 photos from 4 events). Empty or loading, the line is the group's name alone (V2AlbumEmpty, V2AlbumLoading).
  ///
  /// In en, this message translates to:
  /// **'{group} · {counts}'**
  String photosAlbumSubtitle(String group, String counts);

  /// How much the album holds: under its title after the group's name (V2Album), and under Album on its row in Group settings (V2AlbumManage: 85 photos from 4 events).
  ///
  /// In en, this message translates to:
  /// **'{photos, plural, =1{1 photo} other{{photos} photos}} from {events, plural, =1{1 event} other{{events} events}}'**
  String photosAlbumCounts(int photos, int events);

  /// Under Album on its row in Group settings while the album is empty, in place of photosAlbumCounts. No board draws it: V2AlbumManage has photos.
  ///
  /// In en, this message translates to:
  /// **'No photos yet'**
  String get photosAlbumNone;

  /// What a screen reader calls the row of years over the album, each of which scrolls the album to that year's events (V2Album, Motion 56).
  ///
  /// In en, this message translates to:
  /// **'Jump to a year'**
  String get photosAlbumYearsLabel;

  /// Under an event's name in the album: its day on this phone's calendar and how many photos it has (V2Album: Sat, Jan 16 · 12 photos). The year is the heading over it. In the phone's region's order.
  ///
  /// In en, this message translates to:
  /// **'{day} · {count, plural, =1{1 photo} other{{count} photos}}'**
  String photosAlbumEventLine(DateTime day, int count);

  /// Under an event's name in the album when its day is still being picked, so there is no day to say: how many photos it has alone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo} other{{count} photos}}'**
  String photosAlbumPhotoCount(int count);

  /// What a screen reader calls one of an event's photos in the album. A tap opens it full screen (V2Album).
  ///
  /// In en, this message translates to:
  /// **'Photo from {event}'**
  String photosAlbumPhoto(String event);

  /// What a screen reader calls an event's last tile in the album, the one with +9 over it. A tap opens the event on its Photos page (V2Album).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more photo} other{{count} more photos}} from {event}'**
  String photosAlbumMore(int count, String event);

  /// Under Album on the album's card on the Crew tab: how many photos the album holds, and its newest event (V2AlbumCrew: 85 photos · newest from Snow cabin).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo} other{{count} photos}} · newest from {event}'**
  String photosAlbumCardLine(int count, String event);

  /// What a screen reader calls the album's card on the Crew tab, which opens the album (V2AlbumCrew, aria-label: Album, 85 photos).
  ///
  /// In en, this message translates to:
  /// **'Album, {count, plural, =1{1 photo} other{{count} photos}}'**
  String photosAlbumCardLabel(int count);

  /// The album with nothing in it yet: its heading (V2AlbumEmpty).
  ///
  /// In en, this message translates to:
  /// **'Every event, in one place'**
  String get photosAlbumEmptyTitle;

  /// The album with nothing in it yet: the line under the heading (V2AlbumEmpty).
  ///
  /// In en, this message translates to:
  /// **'Photos you all add to events land here. Past events count too, so start with one you remember.'**
  String get photosAlbumEmptyMessage;

  /// The album with nothing in it yet: the button, which opens the Events tab on Past (V2AlbumEmpty).
  ///
  /// In en, this message translates to:
  /// **'Pick a past event'**
  String get photosAlbumEmptyAction;

  /// The album when its first load failed: the heading, as the event's Photos page words its own (V2PhotosError). No board draws the album's.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the album'**
  String get photosAlbumLoadFailedTitle;

  /// The album when its first load failed: the line under the heading, as V2PhotosError words it.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again. Nothing has been lost.'**
  String get photosAlbumLoadFailedMessage;

  /// The line over a group's photos once its Rounds+ has ended, on an event's Photos page and in the album (V2PhotosLapsed, V2AlbumLapsed). {date} is the day it ended, such as Mar 3. Photos piece 1, Part E.
  ///
  /// In en, this message translates to:
  /// **'Rounds+ ended on {date}'**
  String photosLockedEndedOn(String date);

  /// The same line when the day Rounds+ ended isn't known (V2PhotosLapsed). Photos piece 1, Part E.
  ///
  /// In en, this message translates to:
  /// **'Rounds+ ended'**
  String get photosLockedEnded;

  /// Under “Rounds+ ended on Mar 3”: what still works (V2PhotosLapsed, V2AlbumLapsed). Photos piece 1, Part E.
  ///
  /// In en, this message translates to:
  /// **'You can still see and save every photo.'**
  String get photosLockedEndedKept;

  /// Chat: what a screen reader hears for the seventh spot at the end of the hold menu's reaction row, a face with a plus, which opens the phone's emoji keyboard or picker (V2ReactMore). Only shown where the chat's group has Rounds+; nothing is said without it. limits-1, Part B.
  ///
  /// In en, this message translates to:
  /// **'React with another emoji'**
  String get chatReactMoreLabel;

  /// Chat: what a screen reader hears for the seventh spot while the phone's emoji keyboard or picker is open from it, a ring with a caret waiting for an emoji (V2EmojiPick, V2EmojiPickDroid). limits-1, Part B.
  ///
  /// In en, this message translates to:
  /// **'Pick an emoji'**
  String get chatEmojiPickLabel;

  /// Chat: the line under the held message after a letter was typed where an emoji was wanted, when the keyboard was switched to letters. Nothing is sent (V2EmojiLetters; limits-1, Decided 10). limits-1, Part B.
  ///
  /// In en, this message translates to:
  /// **'That’s a letter. Tap ☺ on your keyboard for emoji.'**
  String get chatEmojiLetterHint;

  /// Push, an emoji reaction to your message in a chat (chat_reaction, reaction an emoji, from a group with Rounds+): the push's title, the event's title, or the group's name for a crew chat. Only to the message's writer, only for a new reaction, never for a muted chat, nor across a block. No bell row. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. limits-1, Part B.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushChatReactionEmojiTitle(String title);

  /// Push, an emoji reaction to your message: the reactor's first name, the emoji itself, and the start of your message, cut to 200 characters with an ellipsis (limits-1, Decided 19). No board draws it. Tapping it opens the chat. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. limits-1, Part B.
  ///
  /// In en, this message translates to:
  /// **'{name} reacted {emoji}: {message}'**
  String pushChatReactionEmojiBody(String name, String emoji, String message);

  /// Under the first six choices of a longer poll in a chat: opens the rest in place (V2PollCardTwelve). {count} is how many more there are. Limits piece 1, Part C: its words go under this one, all starting limits.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{and 1 more choice} other{and {count} more choices}}'**
  String limitsPollMoreChoices(int count);

  /// Under a longer poll's choices once the rest are open, and under your wishlist once all its links show: folds them away again (V2PollCardTwelveOpen, V2WishManyOpen). limits-1 Part C.
  ///
  /// In en, this message translates to:
  /// **'Show fewer'**
  String get limitsShowFewer;

  /// Under the first ten links of your own wishlist when it holds more: opens the rest in place (V2WishMany, V2WishLapsed). {count} is every link on the list, always more than ten. limits-1 Part C.
  ///
  /// In en, this message translates to:
  /// **'Show all {count} links'**
  String limitsWishShowAll(int count);

  /// The small line at the top of the crew chat of a group whose messages are kept, beside a tick (V2CrewChatKept). Other groups read crewChatNotice. limits-1 Part C.
  ///
  /// In en, this message translates to:
  /// **'Messages are kept'**
  String get limitsChatKept;

  /// The empty crew chat of a group whose messages are kept: the line under the title (V2CrewChatKeptEmpty). Other groups read crewChatEmptyMessage. limits-1 Part C.
  ///
  /// In en, this message translates to:
  /// **'Everyone in the group can read this chat. Messages are kept.'**
  String get limitsChatKeptEmpty;

  /// The grey line in the crew chat of a group whose Rounds+ has ended, where its locked messages start; tapping it opens Rounds+ (V2CrewChatLocked). {day} is the day they are deleted, on this phone's calendar. Only such a group sees it. limits-1 Part C.
  ///
  /// In en, this message translates to:
  /// **'Older messages are locked until Rounds+ is renewed. They’re deleted on {day}.'**
  String limitsChatLocked(DateTime day);

  /// The grey line the crew chat of a group whose Rounds+ has ended gets 14 days before its older messages are deleted (V2CrewChatClearing). {day} is that day, on this phone's calendar. Only such a group gets it, and it stays after a renewal. limits-1 Part C.
  ///
  /// In en, this message translates to:
  /// **'Without Rounds+, messages over a year old are deleted on {day}.'**
  String limitsChatClearing(DateTime day);

  /// Push, pushRsvpNudgeBody in the Playful voice, for a nudge from a group with Rounds+ whose owner picked it: the row “You nudge someone to reply” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'{name} is looking at your empty chair. {when}.'**
  String pushRsvpNudgeBodyPlayful(String name, String when);

  /// Push, pushRsvpNudgeBody in the Dry voice, for a nudge from a group with Rounds+ whose owner picked it: the row “You nudge someone to reply” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'{name} is still waiting on your answer. {when}.'**
  String pushRsvpNudgeBodyDry(String name, String when);

  /// Push, pushPollNudgeBody in the Playful voice, for a nudge from a group with Rounds+ whose owner picked it: the row “You nudge for a vote” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'{name} can’t pick a day without you. Which ones work?'**
  String pushPollNudgeBodyPlayful(String name);

  /// Push, pushPollNudgeBody in the Dry voice, for a nudge from a group with Rounds+ whose owner picked it: the row “You nudge for a vote” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'{name} has a poll. You have a calendar.'**
  String pushPollNudgeBodyDry(String name);

  /// Push, pushSantaNudgeBody in the Playful voice, for a nudge from a group with Rounds+ whose owner picked it: the row “Secret Santa” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'{name} is passing the Secret Santa hat. Are you in?'**
  String pushSantaNudgeBodyPlayful(String name);

  /// Push, pushSantaNudgeBody in the Dry voice, for a nudge from a group with Rounds+ whose owner picked it: the row “Secret Santa” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'Secret Santa needs a yes or a no. {name} would take either.'**
  String pushSantaNudgeBodyDry(String name);

  /// Push, pushBalanceNudgeBody in the Playful voice, for a nudge from a group with Rounds+ whose owner picked it: the row “What someone owes” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'You owe {name} {amount}. Make their day?'**
  String pushBalanceNudgeBodyPlayful(String name, String amount);

  /// Push, pushBalanceNudgeBody in the Dry voice, for a nudge from a group with Rounds+ whose owner picked it: the row “What someone owes” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'You owe {name} {amount}. {name} remembers.'**
  String pushBalanceNudgeBodyDry(String name, String amount);

  /// Push, pushNudgeAnswerBody in the Playful voice, for a nudge from a group with Rounds+ whose owner picked it: the row “You nudge someone to answer” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'{name} is saving you a spot. Are you in?'**
  String pushNudgeAnswerBodyPlayful(String name);

  /// Push, pushNudgeAnswerBody in the Dry voice, for a nudge from a group with Rounds+ whose owner picked it: the row “You nudge someone to answer” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'{name} needs a number. Are you one of them?'**
  String pushNudgeAnswerBodyDry(String name);

  /// Push, pushNudgePayNoteBody in the Playful voice, for a nudge from a group with Rounds+ whose owner picked it: the row “Their share of one cost” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'{name}’s wallet says hi, about {note}. Your share is in Rounds.'**
  String pushNudgePayNoteBodyPlayful(String name, String note);

  /// Push, pushNudgePayNoteBody in the Dry voice, for a nudge from a group with Rounds+ whose owner picked it: the row “Their share of one cost” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'There’s still the matter of {note}. Your share is in Rounds.'**
  String pushNudgePayNoteBodyDry(String note);

  /// Push, pushNudgePayBody in the Playful voice, for a nudge from a group with Rounds+ whose owner picked it: the row “Their share” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'{name}’s wallet says hi. Your share is in Rounds.'**
  String pushNudgePayBodyPlayful(String name);

  /// Push, pushNudgePayBody in the Dry voice, for a nudge from a group with Rounds+ whose owner picked it: the row “Their share” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'Your share hasn’t paid itself. It’s in Rounds.'**
  String get pushNudgePayBodyDry;

  /// Push, pushNudgeAnswerAndPayBody in the Playful voice, for a nudge from a group with Rounds+ whose owner picked it: the row “An answer and a share” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'{name} has two questions: are you in, and is your share?'**
  String pushNudgeAnswerAndPayBodyPlayful(String name);

  /// Push, pushNudgeAnswerAndPayBody in the Dry voice, for a nudge from a group with Rounds+ whose owner picked it: the row “An answer and a share” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'{name} needs an answer and your share. In that order.'**
  String pushNudgeAnswerAndPayBodyDry(String name);

  /// Push, pushNudgePayAndBringBody in the Playful voice, for a nudge from a group with Rounds+ whose owner picked it: the row “A share and the bring list” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'{name} is rounding up shares and the bring list. Take a look?'**
  String pushNudgePayAndBringBodyPlayful(String name);

  /// Push, pushNudgePayAndBringBody in the Dry voice, for a nudge from a group with Rounds+ whose owner picked it: the row “A share and the bring list” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'Your share and the bring list both remember you.'**
  String get pushNudgePayAndBringBodyDry;

  /// Push, pushNudgeBringOneBody in the Playful voice, for a nudge from a group with Rounds+ whose owner picked it: the row “Something to bring” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'{label} is looking for a ride. Can you bring it?'**
  String pushNudgeBringOneBodyPlayful(String label);

  /// Push, pushNudgeBringOneBody in the Dry voice, for a nudge from a group with Rounds+ whose owner picked it: the row “Something to bring” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'{label}: still nobody. Can you bring it?'**
  String pushNudgeBringOneBodyDry(String label);

  /// Push, pushNudgeBringTwoBody in the Playful voice, for a nudge from a group with Rounds+ whose owner picked it: no row of V2NudgeVoiceWords: it follows its neighbours (plus-plan.md, Decided 25). The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'{label} and {label2} are looking for a ride. Can you bring one?'**
  String pushNudgeBringTwoBodyPlayful(String label, String label2);

  /// Push, pushNudgeBringTwoBody in the Dry voice, for a nudge from a group with Rounds+ whose owner picked it: no row of V2NudgeVoiceWords: it follows its neighbours (plus-plan.md, Decided 25). The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'{label} and {label2}: still nobody. Can you bring one?'**
  String pushNudgeBringTwoBodyDry(String label, String label2);

  /// Push, pushNudgeBringMoreBody in the Playful voice, for a nudge from a group with Rounds+ whose owner picked it: the row “A few things to bring” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'{label}, {label2} and more are looking for a ride. Can you bring one?'**
  String pushNudgeBringMoreBodyPlayful(String label, String label2);

  /// Push, pushNudgeBringMoreBody in the Dry voice, for a nudge from a group with Rounds+ whose owner picked it: the row “A few things to bring” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'{label}, {label2} and more: still nobody. Can you bring one?'**
  String pushNudgeBringMoreBodyDry(String label, String label2);

  /// Push, pushNudgeAutoAnswerBody in the Playful voice, for a nudge from a group with Rounds+ whose owner picked it: the row “Rounds asks: no answer yet” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'There’s a you-shaped gap on the list. Are you going?'**
  String get pushNudgeAutoAnswerBodyPlayful;

  /// Push, pushNudgeAutoAnswerBody in the Dry voice, for a nudge from a group with Rounds+ whose owner picked it: the row “Rounds asks: no answer yet” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'Yes or no. Both are answers. Are you going?'**
  String get pushNudgeAutoAnswerBodyDry;

  /// Push, pushNudgeAutoPayBody in the Playful voice, for a nudge from a group with Rounds+ whose owner picked it: the row “Rounds asks: share still open” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'Your share is feeling left out. It’s in Rounds.'**
  String get pushNudgeAutoPayBodyPlayful;

  /// Push, pushNudgeAutoPayBody in the Dry voice, for a nudge from a group with Rounds+ whose owner picked it: the row “Rounds asks: share still open” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'Your share is still open. So is Rounds.'**
  String get pushNudgeAutoPayBodyDry;

  /// Push, pushNudgeAutoAnswerAndPayBody in the Playful voice, for a nudge from a group with Rounds+ whose owner picked it: the row “Rounds asks: both” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'Two little things: are you going, and your share is still open.'**
  String get pushNudgeAutoAnswerAndPayBodyPlayful;

  /// Push, pushNudgeAutoAnswerAndPayBody in the Dry voice, for a nudge from a group with Rounds+ whose owner picked it: the row “Rounds asks: both” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'No answer, open share. Are you going?'**
  String get pushNudgeAutoAnswerAndPayBodyDry;

  /// Push, pushNudgeAutoPayAndBringBody in the Playful voice, for a nudge from a group with Rounds+ whose owner picked it: the row “Rounds asks: share and bring list” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'Your share and the bring list are asking about you. Go say hi.'**
  String get pushNudgeAutoPayAndBringBodyPlayful;

  /// Push, pushNudgeAutoPayAndBringBody in the Dry voice, for a nudge from a group with Rounds+ whose owner picked it: the row “Rounds asks: share and bring list” of V2NudgeVoiceWords. The title doesn't change. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-2 Part A1.
  ///
  /// In en, this message translates to:
  /// **'Your share and the bring list are waiting. Quietly.'**
  String get pushNudgeAutoPayAndBringBodyDry;

  /// Nudge voice: the row in Group settings, for the owner of a group with Rounds+ (V2NudgeVoiceRow), and the title of the page it opens (V2NudgeVoice). Rounds+ piece 2, Part A2. Its words go under this one, all starting nudgeVoice.
  ///
  /// In en, this message translates to:
  /// **'Nudge voice'**
  String get nudgeVoiceTitle;

  /// Group settings: the line under Nudge voice (V2NudgeVoiceRow). Rounds+ piece 2, Part A2.
  ///
  /// In en, this message translates to:
  /// **'How nudges sound.'**
  String get nudgeVoiceDetail;

  /// Nudge voice: the line under its title (V2NudgeVoice). Rounds+ piece 2, Part A2.
  ///
  /// In en, this message translates to:
  /// **'How {app} words its nudges in {group}.'**
  String nudgeVoiceIntro(String app, String group);

  /// Nudge voice: what a screen reader calls the three sample nudges (V2NudgeVoice). Rounds+ piece 2, Part A2.
  ///
  /// In en, this message translates to:
  /// **'How nudges sound'**
  String get nudgeVoiceSamplesLabel;

  /// Nudge voice: the made-up event the three sample nudges are about, their title (V2NudgeVoice). Rounds+ piece 2, Part A2.
  ///
  /// In en, this message translates to:
  /// **'Game night'**
  String get nudgeVoiceSampleEvent;

  /// Nudge voice: the made-up thing to bring in the third sample nudge (V2NudgeVoice: Ice still needs someone.). Rounds+ piece 2, Part A2.
  ///
  /// In en, this message translates to:
  /// **'Ice'**
  String get nudgeVoiceSampleItem;

  /// Nudge voice: the first voice, the words nudges always had (V2NudgeVoice), and the row's value in Group settings. Rounds+ piece 2, Part A2.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get nudgeVoiceStandard;

  /// Nudge voice: the line under Standard (V2NudgeVoice). Rounds+ piece 2, Part A2.
  ///
  /// In en, this message translates to:
  /// **'The words you know'**
  String get nudgeVoiceStandardDetail;

  /// Nudge voice: the second voice (V2NudgeVoicePlayful), and the row's value in Group settings. Rounds+ piece 2, Part A2.
  ///
  /// In en, this message translates to:
  /// **'Playful'**
  String get nudgeVoicePlayful;

  /// Nudge voice: the line under Playful (V2NudgeVoice). Rounds+ piece 2, Part A2.
  ///
  /// In en, this message translates to:
  /// **'A little silly'**
  String get nudgeVoicePlayfulDetail;

  /// Nudge voice: the third voice (V2NudgeVoiceDry), and the row's value in Group settings. Rounds+ piece 2, Part A2.
  ///
  /// In en, this message translates to:
  /// **'Dry'**
  String get nudgeVoiceDry;

  /// Nudge voice: the line under Dry (V2NudgeVoice). Rounds+ piece 2, Part A2.
  ///
  /// In en, this message translates to:
  /// **'Straight to the point'**
  String get nudgeVoiceDryDetail;

  /// Nudge voice: what a screen reader hears for a voice that isn't on. name is the voice, detail the line under it. Rounds+ piece 2, Part A2.
  ///
  /// In en, this message translates to:
  /// **'{name}. {detail}'**
  String nudgeVoiceSpoken(String name, String detail);

  /// Nudge voice: what a screen reader hears for the voice that is on. name is the voice, detail the line under it. Rounds+ piece 2, Part A2.
  ///
  /// In en, this message translates to:
  /// **'{name}, on now. {detail}'**
  String nudgeVoiceSpokenOn(String name, String detail);

  /// Nudge voice: the line under the three voices (V2NudgeVoice). Rounds+ piece 2, Part A2.
  ///
  /// In en, this message translates to:
  /// **'Everyone in {group} gets nudges this way. Only the owner can change it.'**
  String nudgeVoiceFoot(String group);

  /// Nudge voice: the toast when the pick didn't save, beside Retry; the check and the words have gone back (V2NudgeVoiceFailed). Rounds+ piece 2, Part A2.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t change the voice. Try again.'**
  String get nudgeVoiceFailed;

  /// Nudge voice: the error state's title when the group's voice can't be read. No board draws it. Rounds+ piece 2, Part A2.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the voice'**
  String get nudgeVoiceLoadFailedTitle;

  /// Nudge voice: the error state's message when the group's voice can't be read. No board draws it. Rounds+ piece 2, Part A2.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get nudgeVoiceLoadFailedMessage;

  /// Notifications: a nudge sent in the Playful or Dry voice: the event's title, then the sentence its push had (plus-plan.md, Decided 26: Game night · Sam is saving you a spot. Are you in?). Rounds+ piece 2, Part A2.
  ///
  /// In en, this message translates to:
  /// **'{title} · {sentence}'**
  String nudgeVoiceBell(String title, String sentence);

  /// Push, the group's Rounds+ pass was split and you're in it (pass_split): the push's title, the group's name (data.group_name) (V2PlusSplitPush). Sent to everyone in the split but the buyer, unless their balance reminders are off or the group is muted, and not to a phone older than pass_split_min_app_version. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-3 Part N.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushPassSplitTitle(String title);

  /// Push, the group's Rounds+ pass was split and you're in it: the buyer's first name, how many people are in the split, the buyer too when they are, and your own share. send-push writes the amount from cents as the money screens do: $3.57, or $3 for whole dollars (V2PlusSplitPush). Tapping it opens Settle up with the buyer. Sent by send-push, which reads it from push_words.json (Sprint 6, decision 4): plain {placeholders} only, no plurals. plus-3 Part N.
  ///
  /// In en, this message translates to:
  /// **'{name} split Rounds+ among {count} of you. Your share is {share}.'**
  String pushPassSplitBody(String name, String count, String share);

  /// The magnifying glass on the Events tab, for a screen reader (V2SearchFromEvents). Only a group with Rounds+ has it. Search piece 1, Part B: its words go under this one, all starting search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchGlass;

  /// The back label of a page opened from a search result (V2SearchFoundEvent).
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchBack;

  /// Search: the field's words before anything is typed, with the group's name (V2SearchEmpty: Search The Usuals).
  ///
  /// In en, this message translates to:
  /// **'Search {group}'**
  String searchFieldHint(String group);

  /// Search: closes search, beside the field (V2SearchEmpty).
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get searchCancel;

  /// Search: the round x in the field, for a screen reader. Empties the field (V2SearchTyping).
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get searchClear;

  /// Search: the events row before typing, and the heading over the events found (V2SearchEmpty, V2SearchResults).
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get searchKindEvents;

  /// Search: the messages row before typing, and the heading over the messages found (V2SearchEmpty, V2SearchResults).
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get searchKindMessages;

  /// Search: the places row before typing, and the heading over the places found (V2SearchEmpty, V2SearchResults).
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get searchKindPlaces;

  /// Search, before typing: what it finds among events (V2SearchEmpty).
  ///
  /// In en, this message translates to:
  /// **'By name or place, past ones too'**
  String get searchIntroEvents;

  /// Search, before typing: where it finds messages (V2SearchEmpty).
  ///
  /// In en, this message translates to:
  /// **'In the crew chat and event chats'**
  String get searchIntroMessages;

  /// Search, before typing: what it finds among places (V2SearchEmpty).
  ///
  /// In en, this message translates to:
  /// **'Anywhere the group has been'**
  String get searchIntroPlaces;

  /// Search: beside a heading with more than three found, shows them all (V2SearchResults: Show all 5).
  ///
  /// In en, this message translates to:
  /// **'Show all {count}'**
  String searchShowAll(int count);

  /// Search: beside the heading while all of one kind show, goes back to three of each (V2SearchAll).
  ///
  /// In en, this message translates to:
  /// **'Show fewer'**
  String get searchShowFewer;

  /// Search: under all of one kind when there are more than it shows (V2SearchMore).
  ///
  /// In en, this message translates to:
  /// **'Showing the newest {count}. Add another word to find older ones.'**
  String searchNewestOnly(int count);

  /// Search: nothing found, with what was typed (V2SearchNothing).
  ///
  /// In en, this message translates to:
  /// **'Nothing for “{query}”'**
  String searchNothingTitle(String query);

  /// Search: under the nothing found title (V2SearchNothing).
  ///
  /// In en, this message translates to:
  /// **'Try fewer letters or another word. Messages that have cleared can’t be found.'**
  String get searchNothingBody;

  /// Search with no connection (V2SearchOffline).
  ///
  /// In en, this message translates to:
  /// **'Search needs a connection'**
  String get searchOfflineTitle;

  /// Search with no connection: under the title (V2SearchOffline).
  ///
  /// In en, this message translates to:
  /// **'Your words stay here. It searches when you’re back.'**
  String get searchOfflineBody;

  /// Search: the search failed (V2SearchFailed).
  ///
  /// In en, this message translates to:
  /// **'That search didn’t load'**
  String get searchFailedTitle;

  /// Search: under the failed title (V2SearchFailed).
  ///
  /// In en, this message translates to:
  /// **'Your words are still here.'**
  String get searchFailedBody;

  /// Search: searches again after a failure (V2SearchFailed).
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get searchFailedRetry;

  /// Search: an event's day on this phone's calendar, in its row (V2SearchResults: Fri, Jan 1), in the phone's region's order.
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String searchEventDay(DateTime day);

  /// Search: the same for an event in an earlier year, with its year, so it can't be taken for this year's.
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String searchEventDayOfYear(DateTime day);

  /// Search: the name on a message the person wrote themselves (V2SearchResults).
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get searchMessageYou;

  /// Search: the name on a message whose writer has left the group.
  ///
  /// In en, this message translates to:
  /// **'Someone'**
  String get searchMessageSomeone;

  /// Search: under a message found in the crew chat, where it was written (V2SearchResults). A message in an event's chat shows the event's name there.
  ///
  /// In en, this message translates to:
  /// **'Crew chat'**
  String get searchMessageCrewChat;

  /// Search: when a message of the last week was written (V2SearchResults: Tuesday).
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String searchMessageWeekday(DateTime day);

  /// Search: when an older message of this year was written (V2SearchResults: Jul 19).
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String searchMessageDay(DateTime day);

  /// Search: when a message of an earlier year was written, with its year.
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String searchMessageDayOfYear(DateTime day);

  /// Search: a found message, for a screen reader: who wrote it, when, what it says and where.
  ///
  /// In en, this message translates to:
  /// **'{name}, {when}. {words} {where}'**
  String searchMessageSpoken(
    String name,
    String when,
    String words,
    String where,
  );

  /// Search: how many events were at a place, at the end of its row (V2SearchResults: 2 events).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 event} other{{count} events}}'**
  String searchPlaceEvents(int count);

  /// Search, a place's sheet: opens the phone's maps app with directions to it (V2SearchPlace).
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get searchPlaceDirections;

  /// Search, a place's sheet: the heading over the latest event there (V2SearchPlace).
  ///
  /// In en, this message translates to:
  /// **'Latest here'**
  String get searchPlaceLatest;

  /// Search, a place's sheet: how many other events were there, at the end of the latest one's line (V2SearchPlace: 1 more event here).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more event here} other{{count} more events here}}'**
  String searchPlaceMore(int count);

  /// Search: the toast over the results when a found message was tapped and has been deleted, cleared or blocked since (V2SearchGone). The results stay as they are. Search piece 1, Part C: its words go under this one.
  ///
  /// In en, this message translates to:
  /// **'That message isn’t there anymore'**
  String get searchMessageGone;

  /// Chat: what a screen reader hears for the round arrow over the message box of a chat a search result opened on an old message (V2SearchFoundCrew, Motion 77). Tapping it takes the chat to its newest messages. Search piece 1, Part C.
  ///
  /// In en, this message translates to:
  /// **'Go to the newest messages'**
  String get searchToNewest;

  /// Group settings' Theme row, and the title of the picker it opens (V2ThemeSettings, V2ThemePick). Only a group with Rounds+ has either.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get groupThemeTitle;

  /// The app's own look, as Group settings and the theme picker name it (V2ThemePick).
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get groupThemeOriginal;

  /// A theme a group can wear (themes-1): deep blue on a sky blue page.
  ///
  /// In en, this message translates to:
  /// **'Ocean'**
  String get groupThemeOcean;

  /// A theme a group can wear (themes-1): dark green on a sage page.
  ///
  /// In en, this message translates to:
  /// **'Forest'**
  String get groupThemeForest;

  /// A theme a group can wear (themes-1): burnt orange on a peach page.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get groupThemeSunset;

  /// A theme a group can wear (themes-1): black, white and gray.
  ///
  /// In en, this message translates to:
  /// **'Mono'**
  String get groupThemeMono;

  /// Theme picker: the line under the title (V2ThemePick).
  ///
  /// In en, this message translates to:
  /// **'How Rounds looks for everyone in {group}.'**
  String groupThemeIntro(String group);

  /// Theme picker: the line under Original (V2ThemePick).
  ///
  /// In en, this message translates to:
  /// **'The look everyone has'**
  String get groupThemeOriginalDetail;

  /// Theme picker: the line under Ocean (V2ThemePick).
  ///
  /// In en, this message translates to:
  /// **'Deep blue with a sandy accent'**
  String get groupThemeOceanDetail;

  /// Theme picker: the line under Forest (V2ThemePick).
  ///
  /// In en, this message translates to:
  /// **'Dark green with a clay accent'**
  String get groupThemeForestDetail;

  /// Theme picker: the line under Sunset (V2ThemePick).
  ///
  /// In en, this message translates to:
  /// **'Burnt orange with soft pink'**
  String get groupThemeSunsetDetail;

  /// Theme picker: the line under Mono (V2ThemePick).
  ///
  /// In en, this message translates to:
  /// **'Black, white and gray'**
  String get groupThemeMonoDetail;

  /// Theme picker, screen readers: the row of the theme the group wears now.
  ///
  /// In en, this message translates to:
  /// **'{theme}, on now'**
  String groupThemeOnNow(String theme);

  /// Theme picker: the note under the themes (V2ThemePick). Only a group with Rounds+ reads it.
  ///
  /// In en, this message translates to:
  /// **'Themes come with Rounds+. If it ends, the group goes back to Original.'**
  String get groupThemeFoot;

  /// Theme picker: the toast when a pick couldn't be saved and the look has gone back (V2ThemeFailed).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t change the theme. Try again.'**
  String get groupThemeFailed;

  /// Group settings, member, in a group with Rounds+: the note under the group's rows (V2ThemeMember). Without Rounds+ it is manageOnlyOwner.
  ///
  /// In en, this message translates to:
  /// **'Only the owner can rename the group, change its photo or theme, or remove members.'**
  String get groupThemeOnlyOwner;

  /// The yellow line in the Leave group, Delete group and Delete account sheets, shown only to the person who pays Apple for the group's pass while it still renews (V2PlusLeave, V2PlusDelete, V2PlusDeleteAccount). plus-1, Part D: its words go under this one.
  ///
  /// In en, this message translates to:
  /// **'Apple keeps charging you'**
  String get plusLeavingTitle;

  /// Under “Apple keeps charging you” when a group you pay for is deleted (V2PlusDelete), and when you leave one whose last payment didn't go through. {appName} is the app config's name. plus-1, Part D.
  ///
  /// In en, this message translates to:
  /// **'{appName} can’t stop it. Turn off renewal first.'**
  String plusLeavingDetail(String appName);

  /// Under “Apple keeps charging you” when you leave a group you pay for (V2PlusLeave). {appName} is the app config's name; {date} is the end of what is paid for, such as Jan 9, with its year when that is a year away. plus-1, Part D.
  ///
  /// In en, this message translates to:
  /// **'{appName} can’t stop it. Turn off renewal first. {groupName} keeps Rounds+ until {date}.'**
  String plusLeavingDetailKeeps(String appName, String groupName, String date);

  /// Under “Apple keeps charging you” when you delete your account (V2PlusDeleteAccount): You pay for The Usuals and 2 more. {groupName} is the group you have paid for longest, {more} how many others you pay for, {appName} the app config's name. plus-1, Part D.
  ///
  /// In en, this message translates to:
  /// **'{more, plural, =0{You pay for {groupName}.} other{You pay for {groupName} and {more} more.}} {appName} can’t stop it, so turn off renewal first.'**
  String plusLeavingAccountDetail(int more, String groupName, String appName);

  /// The button on the “Apple keeps charging you” line: opens Apple's own page for your subscriptions, where renewal is turned off. iPhone only. plus-1, Part D.
  ///
  /// In en, this message translates to:
  /// **'Open Apple'**
  String get plusLeavingOpen;

  /// Buy screen: its title, the plus in sunny (V2PlusBuy). Rounds+ piece 1, Part B: its words go under this one.
  ///
  /// In en, this message translates to:
  /// **'Rounds+'**
  String get plusBuyTitle;

  /// Buy screen: finds a Rounds+ this Apple account already paid for (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get plusBuyRestore;

  /// Buy screen: the line under its title (V2PlusBuy). No board draws a group of one or two.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You pay, everyone who joins {group} gets it.} =2{One of you pays, both of {group} get it.} other{One of you pays, all {count} of {group} get it.}}'**
  String plusBuyWho(int count, String group);

  /// Buy screen: the line under its title once someone else has bought it (V2PlusTaken).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{It’s on for {group}.} =2{It’s on for both of {group}.} other{It’s on for all {count} of {group}.}}'**
  String plusBuyWhoTaken(int count, String group);

  /// Buy screen: the line under its title after Rounds+ has ended (V2PlusBuyAgain).
  ///
  /// In en, this message translates to:
  /// **'It ended on {day}. Everything’s still here.'**
  String plusBuyWhoEnded(String day);

  /// Buy screen on a phone that can’t buy: the line under its title (V2PlusDroidBuy).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You get it, everyone who joins {group} has it.} =2{One of you gets it, both of {group} have it.} other{One of you gets it, all {count} of {group} have it.}}'**
  String plusBuyWhoOnlyIphone(int count, String group);

  /// Buy screen: what a screen reader calls the list of what Rounds+ brings (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'What you get'**
  String get plusBuyGets;

  /// Buy screen, what you get (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'Photos on every event'**
  String get plusBuyGetsPhotos;

  /// Buy screen, what you get: the line under “Photos on every event” (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'Past ones too, all kept in one album.'**
  String get plusBuyGetsPhotosDetail;

  /// Buy screen, what you get (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'A theme for the group'**
  String get plusBuyGetsTheme;

  /// Buy screen, what you get: the line under “A theme for the group” (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'Ocean, Forest, Sunset or Mono.'**
  String get plusBuyGetsThemeDetail;

  /// Buy screen, what you get (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'Chats that stay longer'**
  String get plusBuyGetsChats;

  /// Buy screen, what you get: the line under “Chats that stay longer” (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'A month for events. The crew chat is kept.'**
  String get plusBuyGetsChatsDetail;

  /// Buy screen, what you get (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get plusBuyGetsSearch;

  /// Buy screen, what you get: the line under “Search” (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'Find an address, an old plan or a message.'**
  String get plusBuyGetsSearchDetail;

  /// Buy screen, what you get (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'Room for more'**
  String get plusBuyGetsRoom;

  /// Buy screen, what you get: the line under “Room for more” (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'Any emoji, longer wishlists, bigger polls.'**
  String get plusBuyGetsRoomDetail;

  /// Buy screen, what you get (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'App icons and nudge voices'**
  String get plusBuyGetsExtras;

  /// Buy screen, what you get: the line under “App icons and nudge voices” (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'Small extras for all of you.'**
  String get plusBuyGetsExtrasDetail;

  /// Buy screen: what a screen reader calls the two plans (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'How to pay'**
  String get plusBuyPlans;

  /// Buy screen: the plan paid once a year (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get plusBuyYearly;

  /// Buy screen: the plan paid once a month (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get plusBuyMonthly;

  /// Buy screen: after the yearly plan’s price (V2PlusBuy: $24.99 a year).
  ///
  /// In en, this message translates to:
  /// **'a year'**
  String get plusBuyAYear;

  /// Buy screen: after the monthly plan’s price (V2PlusBuy: $2.99 a month).
  ///
  /// In en, this message translates to:
  /// **'a month'**
  String get plusBuyAMonth;

  /// Buy screen: what yearly saves over monthly, worked out from Apple’s two prices (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'Save {percent}%'**
  String plusBuySave(int percent);

  /// Buy screen: its button with the yearly plan picked; the price is Apple’s own words (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'Get Rounds+ for {price} a year'**
  String plusBuyGetYearly(String price);

  /// Buy screen: its button with the monthly plan picked; the price is Apple’s own words (V2PlusBuyMonthly).
  ///
  /// In en, this message translates to:
  /// **'Get Rounds+ for {price} a month'**
  String plusBuyGetMonthly(String price);

  /// Buy screen: its button while Apple is asked for the two prices. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'Getting the prices'**
  String get plusBuyAsking;

  /// Buy screen: its button from the tap until Rounds+ is on (V2PlusBuying).
  ///
  /// In en, this message translates to:
  /// **'Turning on Rounds+'**
  String get plusBuyTurningOn;

  /// Buy screen: the small print with the yearly plan picked (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'Renews every year until you turn it off, in your Apple account. Apple takes the payment.'**
  String get plusBuyRenewsYearly;

  /// Buy screen: the small print with the monthly plan picked (V2PlusBuyMonthly).
  ///
  /// In en, this message translates to:
  /// **'Renews every month until you turn it off, in your Apple account. Apple takes the payment.'**
  String get plusBuyRenewsMonthly;

  /// Buy screen: the end of the small print, with the two pages’ links in it (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'{terms} and {privacy}.'**
  String plusBuyPages(String terms, String privacy);

  /// Buy screen: opens the terms, in the small print (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'Terms'**
  String get plusBuyTerms;

  /// Buy screen: opens the privacy policy, in the small print (V2PlusBuy).
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get plusBuyPrivacy;

  /// Buy screen: over the plans when a purchase fails (V2PlusBuyFailed).
  ///
  /// In en, this message translates to:
  /// **'That didn’t go through. You weren’t charged.'**
  String get plusBuyFailed;

  /// Buy screen: in place of the plans when Apple gives no prices, or over them when Restore can’t ask. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t reach the App Store.'**
  String get plusBuyNoStore;

  /// Buy screen: over the plans when Restore finds nothing for this group (V2PlusRestoreNone).
  ///
  /// In en, this message translates to:
  /// **'No Rounds+ found on this Apple account.'**
  String get plusBuyNoneFound;

  /// Buy screen: its button when Apple gave no prices. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get plusBuyTryAgain;

  /// Buy screen: ten seconds after paying, with Rounds+ not on yet (V2PlusBuySlow).
  ///
  /// In en, this message translates to:
  /// **'You’ve paid, and it’s on its way'**
  String get plusBuySlowTitle;

  /// Buy screen: under “You’ve paid, and it’s on its way” (V2PlusBuySlow).
  ///
  /// In en, this message translates to:
  /// **'Rounds+ turns on by itself. You can close this.'**
  String get plusBuySlowDetail;

  /// Buy screen: under Close while a paid Rounds+ is on its way (V2PlusBuySlow).
  ///
  /// In en, this message translates to:
  /// **'Still not on in an hour? Tap Restore, or email {email}.'**
  String plusBuySlowHelp(String email);

  /// Buy screen: a child’s purchase waits for a parent (V2PlusBuyPending).
  ///
  /// In en, this message translates to:
  /// **'Waiting for a yes'**
  String get plusBuyPendingTitle;

  /// Buy screen: under “Waiting for a yes” (V2PlusBuyPending).
  ///
  /// In en, this message translates to:
  /// **'Apple asked your parent or guardian. Rounds+ turns on once they approve it.'**
  String get plusBuyPendingDetail;

  /// Buy screen: someone else in the group has bought it (V2PlusTaken).
  ///
  /// In en, this message translates to:
  /// **'Rounds+ is on {name}'**
  String plusBuyTaken(String name);

  /// Buy screen: the signed-in person has bought it already. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'Rounds+ is on you'**
  String get plusBuyTakenYou;

  /// Buy screen: the group has it, and who bought it isn’t known. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'Rounds+ is already on'**
  String get plusBuyTakenAlready;

  /// Buy screen: under “Rounds+ is on Jordan”, just after they bought it (V2PlusTaken).
  ///
  /// In en, this message translates to:
  /// **'They got it a minute ago, so there’s nothing to pay.'**
  String get plusBuyTakenNow;

  /// Buy screen: under “Rounds+ is on Jordan”, later the same day. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'They got it today, so there’s nothing to pay.'**
  String get plusBuyTakenToday;

  /// Buy screen: under “Rounds+ is on Jordan”, from the next day on. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'They got it on {day}, so there’s nothing to pay.'**
  String plusBuyTakenOn(String day);

  /// Buy screen: under “Rounds+ is already on” and “Rounds+ is on you”. No board draws it.
  ///
  /// In en, this message translates to:
  /// **'It’s paid for, so there’s nothing to pay.'**
  String get plusBuyTakenPaid;

  /// Buy screen on a phone that can’t buy (V2PlusDroidBuy).
  ///
  /// In en, this message translates to:
  /// **'Buy on an iPhone for now'**
  String get plusBuyOnlyIphoneTitle;

  /// Buy screen on a phone that can’t buy: under “Buy on an iPhone for now” (V2PlusDroidBuy).
  ///
  /// In en, this message translates to:
  /// **'Once anyone in {group} gets it there, it’s on for everyone here too.'**
  String plusBuyOnlyIphoneDetail(String group);

  /// Buy screen, the thank-you: the first line of its title (V2PlusThanks).
  ///
  /// In en, this message translates to:
  /// **'This round’s'**
  String get plusBuyThanksTitle;

  /// Buy screen, the thank-you: the second line of its title, in sunny (V2PlusThanks).
  ///
  /// In en, this message translates to:
  /// **'on you'**
  String get plusBuyThanksTitleEnd;

  /// Buy screen, the thank-you: the line under its title (V2PlusThanks).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Rounds+ is on for {group}.} =2{Rounds+ is on for both of {group}.} other{Rounds+ is on for all {count} of {group}.}}'**
  String plusBuyThanksWho(int count, String group);

  /// Buy screen, the thank-you: what a screen reader hears for the faces (V2PlusThanks).
  ///
  /// In en, this message translates to:
  /// **'Everyone in {group}'**
  String plusBuyThanksFaces(String group);

  /// Buy screen, the thank-you: the heading over what to do first (V2PlusThanks).
  ///
  /// In en, this message translates to:
  /// **'Good first things'**
  String get plusBuyFirst;

  /// Buy screen, the thank-you: opens the last event on its Photos page (V2PlusThanks).
  ///
  /// In en, this message translates to:
  /// **'Add photos to a past event'**
  String get plusBuyFirstPhotos;

  /// Buy screen, the thank-you: which event “Add photos to a past event” opens (V2PlusThanks).
  ///
  /// In en, this message translates to:
  /// **'{event} was your last one.'**
  String plusBuyFirstPhotosDetail(String event);

  /// Buy screen, the thank-you: opens the group's theme picker, for its owner (V2PlusThanks).
  ///
  /// In en, this message translates to:
  /// **'Pick a theme'**
  String get plusBuyFirstTheme;

  /// Buy screen, the thank-you: under “Pick a theme” (V2PlusThanks).
  ///
  /// In en, this message translates to:
  /// **'Everyone in the group sees it.'**
  String get plusBuyFirstThemeDetail;

  /// Buy screen, the thank-you: opens the app icons, on an iPhone (V2PlusThanks).
  ///
  /// In en, this message translates to:
  /// **'Pick your app icon'**
  String get plusBuyFirstIcon;

  /// Buy screen, the thank-you: under “Pick your app icon” (V2PlusThanks).
  ///
  /// In en, this message translates to:
  /// **'Five new ones, just for your phone.'**
  String get plusBuyFirstIconDetail;

  /// Buy screen, the thank-you: where the group sees who pays (V2PlusThanks).
  ///
  /// In en, this message translates to:
  /// **'In Group settings, everyone sees “Rounds+ is on {name}”.'**
  String plusBuyThanksFoot(String name);

  /// Buy screen, the thank-you: closes it (V2PlusThanks).
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get plusBuyDone;

  /// The toast in Group settings after Restore on the Buy screen turned Rounds+ on (V2PlusRestored).
  ///
  /// In en, this message translates to:
  /// **'Rounds+ is back on for {group}.'**
  String plusBuyRestored(String group);

  /// Group settings: the row over the first list, for every member, whether the group has Rounds+ or not (V2PlusManageFree, V2PlusManageOn). The product's name, and all a free group sees of it. Rounds+ piece 1, Part C: its words go under this one.
  ///
  /// In en, this message translates to:
  /// **'Rounds+'**
  String get plusPassRow;

  /// The chip beside Rounds+, on its row in Group settings and on the pass page, while the group has it (V2PlusManageOn, V2PlusPass).
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get plusPassOn;

  /// The Rounds+ row in Group settings: you bought it, with nothing known of when it ends.
  ///
  /// In en, this message translates to:
  /// **'On you'**
  String get plusPassRowYou;

  /// The Rounds+ row in Group settings: you bought it, and Apple renews it that day (V2PlusManageOn).
  ///
  /// In en, this message translates to:
  /// **'On you · renews {date}'**
  String plusPassRowYouRenews(String date);

  /// The Rounds+ row in Group settings: you bought it and turned renewal off.
  ///
  /// In en, this message translates to:
  /// **'On you · ends {date}'**
  String plusPassRowYouEnds(String date);

  /// The Rounds+ row in Group settings, to the person who bought it only: Apple couldn't take the payment and tries again until that day.
  ///
  /// In en, this message translates to:
  /// **'On you · stays on until {date}'**
  String plusPassRowYouStays(String date);

  /// The Rounds+ row in Group settings: who bought it, by first name, with nothing said of when it ends.
  ///
  /// In en, this message translates to:
  /// **'On {name}'**
  String plusPassRowOther(String name);

  /// The Rounds+ row in Group settings: who bought it, and the day Apple renews it (V2PlusManageMember).
  ///
  /// In en, this message translates to:
  /// **'On {name} · renews {date}'**
  String plusPassRowOtherRenews(String name, String date);

  /// The Rounds+ row in Group settings: who bought it, and the day it ends, once renewal is off or they left the group.
  ///
  /// In en, this message translates to:
  /// **'On {name} · ends {date}'**
  String plusPassRowOtherEnds(String name, String date);

  /// The Rounds+ row in Group settings: the day it ends, once the account of the person who bought it is gone.
  ///
  /// In en, this message translates to:
  /// **'Ends {date}'**
  String plusPassRowEnds(String date);

  /// Group settings: the yellow line in the row's place once the group's Rounds+ has ended (V2PlusManageLapsed). The year is in it once it isn't this one.
  ///
  /// In en, this message translates to:
  /// **'Rounds+ ended on {date}'**
  String plusPassEndedOn(String date);

  /// The same yellow line when the day isn't known.
  ///
  /// In en, this message translates to:
  /// **'Rounds+ ended'**
  String get plusPassEnded;

  /// Under Rounds+ ended on Nov 15 (V2PlusManageLapsed).
  ///
  /// In en, this message translates to:
  /// **'Nothing was deleted.'**
  String get plusPassEndedKept;

  /// The button on that yellow line. It opens the Buy screen (V2PlusManageLapsed).
  ///
  /// In en, this message translates to:
  /// **'Renew'**
  String get plusPassRenew;

  /// The pass page's title (V2PlusPass).
  ///
  /// In en, this message translates to:
  /// **'Rounds+'**
  String get plusPassTitle;

  /// The pass page: its error state's title.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this page'**
  String get plusPassLoadFailedTitle;

  /// The pass page: its error state's line.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get plusPassLoadFailedMessage;

  /// The pass page: the yellow chip beside its title once it won't renew (V2PlusPassEnding, V2PlusPassLeft).
  ///
  /// In en, this message translates to:
  /// **'Ends {date}'**
  String plusPassEndsChip(String date);

  /// The pass page: you bought it (V2PlusPass).
  ///
  /// In en, this message translates to:
  /// **'Rounds+ is on you'**
  String get plusPassIsOnYou;

  /// The pass page: who bought it, by first name (V2PlusPassMember).
  ///
  /// In en, this message translates to:
  /// **'Rounds+ is on {name}'**
  String plusPassIsOnName(String name);

  /// The pass page, beside the Rounds mark: the account of the person who bought it is gone.
  ///
  /// In en, this message translates to:
  /// **'Rounds+ is on'**
  String get plusPassIsOnNobody;

  /// The pass page: the day the pass was first bought (V2PlusPassMember).
  ///
  /// In en, this message translates to:
  /// **'Since {date}.'**
  String plusPassSince(String date);

  /// The pass page: the day you first bought it, while it renews (V2PlusPass).
  ///
  /// In en, this message translates to:
  /// **'Since {date}. Thanks for this one.'**
  String plusPassSinceThanks(String date);

  /// The pass page: the person who bought it has left (V2PlusPassLeft).
  ///
  /// In en, this message translates to:
  /// **'{name} left the group. It’s paid until {date}.'**
  String plusPassLeft(String name, String date);

  /// The pass page: the account of the person who bought it is gone.
  ///
  /// In en, this message translates to:
  /// **'It’s paid until {date}.'**
  String plusPassPaidUntil(String date);

  /// The pass page, to the person who bought it: yearly or monthly, at the row's end (V2PlusPass).
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get plusPassPlan;

  /// The pass page: the plan (V2PlusPass).
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get plusPassYearly;

  /// The pass page: the plan.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get plusPassMonthly;

  /// The pass page: the day Apple renews it is at the row's end (V2PlusPass).
  ///
  /// In en, this message translates to:
  /// **'Renews'**
  String get plusPassRenews;

  /// The pass page: the day it ends is at the row's end (V2PlusPassEnding).
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get plusPassEnds;

  /// The pass page, to the person who bought it: the day Apple stops trying to take the payment is at the row's end (V2PlusPassGrace).
  ///
  /// In en, this message translates to:
  /// **'Stays on until'**
  String get plusPassStays;

  /// The pass page, to the person who bought it, on an iPhone: opens Apple's own page for the subscription (V2PlusPass).
  ///
  /// In en, this message translates to:
  /// **'Manage with Apple'**
  String get plusPassManage;

  /// Under Manage with Apple (V2PlusPass).
  ///
  /// In en, this message translates to:
  /// **'Change the plan or turn off renewal.'**
  String get plusPassManageDetail;

  /// The pass page, in Manage with Apple's place once renewal is off (V2PlusPassEnding).
  ///
  /// In en, this message translates to:
  /// **'Keep Rounds+'**
  String get plusPassKeep;

  /// Under Keep Rounds+ (V2PlusPassEnding).
  ///
  /// In en, this message translates to:
  /// **'Turn renewal back on with Apple.'**
  String get plusPassKeepDetail;

  /// The pass page: the yellow line only the person who bought it sees (V2PlusPassGrace).
  ///
  /// In en, this message translates to:
  /// **'Apple couldn’t take the payment'**
  String get plusPassGrace;

  /// Under Apple couldn't take the payment (V2PlusPassGrace).
  ///
  /// In en, this message translates to:
  /// **'Rounds+ stays on until {date}. Only you see this.'**
  String plusPassGraceDetail(String date);

  /// The button on that yellow line. It opens Apple's own page for the subscription (V2PlusPassGrace).
  ///
  /// In en, this message translates to:
  /// **'Fix it'**
  String get plusPassFix;

  /// The pass page: the heading over what Rounds+ gives the group (V2PlusPass).
  ///
  /// In en, this message translates to:
  /// **'What {group} has'**
  String plusPassHas(String group);

  /// The pass page: what Rounds+ gives the group's chats (V2PlusPass).
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get plusPassChats;

  /// Under Chats (V2PlusPass).
  ///
  /// In en, this message translates to:
  /// **'Event chats stay a month. The crew chat is kept.'**
  String get plusPassChatsDetail;

  /// The pass page: searching the group (V2PlusPass).
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get plusPassSearch;

  /// Under Search (V2PlusPass).
  ///
  /// In en, this message translates to:
  /// **'Events, the crew chat, and any address.'**
  String get plusPassSearchDetail;

  /// The pass page: the limits Rounds+ raises (V2PlusPass).
  ///
  /// In en, this message translates to:
  /// **'More room'**
  String get plusPassRoom;

  /// Under More room (V2PlusPass). The numbers are the group's own limits.
  ///
  /// In en, this message translates to:
  /// **'Any emoji, {links} wishlist links, {choices} poll choices, {days} days to find a date.'**
  String plusPassRoomDetail(int links, int choices, int days);

  /// The pass page, under App icon: the icon on this phone now (V2PlusPass).
  ///
  /// In en, this message translates to:
  /// **'Yours is {icon}'**
  String plusPassIconYours(String icon);

  /// The pass page's foot, to everyone but the person who bought it, on an iPhone (V2PlusPassMember).
  ///
  /// In en, this message translates to:
  /// **'{name} pays Apple. Only {name} can change it.'**
  String plusPassOnlyBuyer(String name);

  /// The pass page's foot once the person who bought it has left (V2PlusPassLeft).
  ///
  /// In en, this message translates to:
  /// **'After that, anyone here can get it again. Nothing is deleted.'**
  String get plusPassAfter;

  /// A debug build only, under the Rounds+ row and at the foot of the pass page: gives the group a pass with no purchase.
  ///
  /// In en, this message translates to:
  /// **'Test pass'**
  String get plusPassTest;

  /// Test pass: none.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get plusPassTestOff;

  /// Test pass: on.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get plusPassTestActive;

  /// Test pass: Apple couldn't take the payment.
  ///
  /// In en, this message translates to:
  /// **'Grace'**
  String get plusPassTestGrace;

  /// Test pass: it has ended.
  ///
  /// In en, this message translates to:
  /// **'Lapsed'**
  String get plusPassTestLapsed;

  /// A debug build only: the toast when the server refuses a test pass.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t change the test pass. Its switch may be off on this server.'**
  String get plusPassTestFailed;

  /// The card the event's chat posts the morning after an event, asking for photos (V2ChatPhotoAsk). Photos piece 2, Part A: its words go under this one, all starting photosAsk.
  ///
  /// In en, this message translates to:
  /// **'Got photos from last night?'**
  String get photosAskTitle;

  /// The button over an event's photos that starts a collage, and the title of the screens that make one (V2CollageStart, V2CollagePick, V2CollageGrid). Photos piece 2, Part B: its words go under this one, all starting collage.
  ///
  /// In en, this message translates to:
  /// **'Collage'**
  String get collageTitle;

  /// The row on the new and edit event screens and in the host's menu that sets an event's cover, and the title of picking one (V2CreateCover, V2EventMenuUpcoming, V2CoverPick). Photos piece 2, Part C: its words go under this one, all starting eventCover.
  ///
  /// In en, this message translates to:
  /// **'Event cover'**
  String get eventCoverTitle;

  /// The same card for an event that started before 5 PM, or had no time. No board draws it. Photos piece 2, Part A.
  ///
  /// In en, this message translates to:
  /// **'Got photos from yesterday?'**
  String get photosAskTitleDay;

  /// Under Got photos from last night? (V2ChatPhotoAsk). Photos piece 2, Part A.
  ///
  /// In en, this message translates to:
  /// **'They go on the event, not in the chat, and they stay after the chat clears.'**
  String get photosAskBody;

  /// The card once the event has photos (V2ChatPhotoCount), over how many from whom. Photos piece 2, Part A.
  ///
  /// In en, this message translates to:
  /// **'Photos from last night'**
  String get photosAskCountTitle;

  /// The same for an event that started before 5 PM, or had no time. No board draws it. Photos piece 2, Part A.
  ///
  /// In en, this message translates to:
  /// **'Photos from yesterday'**
  String get photosAskCountTitleDay;

  /// The card's button that opens the event's photos (V2ChatPhotoCount, V2ChatClearsSoon). Photos piece 2, Part A.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get photosAskSeeAll;

  /// The card the event's chat posts three days before its last (V2ChatClearsSoon: This chat clears on Nov 16). day is the last day it can be read, on this phone's calendar. Photos piece 2, Part A.
  ///
  /// In en, this message translates to:
  /// **'This chat clears on {day}'**
  String photosAskClearsTitle(DateTime day);

  /// Under This chat clears on Nov 16 once Rounds+ has ended, when no more can be added. count is everyone's photos on the event. No board draws it. Photos piece 2, Part A.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Your 1 photo stays on the event.} other{Your {count} photos stay on the event.}}'**
  String photosAskClearsStay(int count);

  /// Under This chat clears on Nov 16 (V2ChatClearsSoon). count is everyone's photos on the event. Photos piece 2, Part A.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Your 1 photo stays} other{Your {count} photos stay}} on the event. Still have some on your phone? Add them now.'**
  String photosAskClearsStayAdd(int count);

  /// Under This chat clears on Nov 16 when the event has no photos yet. No board draws it. Photos piece 2, Part A.
  ///
  /// In en, this message translates to:
  /// **'Still have photos on your phone? Add them to the event now, and they stay.'**
  String get photosAskClearsAdd;

  /// The event page's Chat card: the last line when the last message is the card asking for photos. app is the app's name. Photos piece 2, Part A.
  ///
  /// In en, this message translates to:
  /// **'{app} asked for photos'**
  String photosAskCardLine(String app);

  /// The event page's Chat card: the last line when the last message is This chat clears on Nov 16. Photos piece 2, Part A.
  ///
  /// In en, this message translates to:
  /// **'This chat clears soon'**
  String get photosAskCardLineClears;

  /// Notifications: the event's chat asked for photos the morning after (photo_ask), with the event's title. Tapping it opens the chat. No board draws it. Photos piece 2, Part A.
  ///
  /// In en, this message translates to:
  /// **'Got photos from {title} last night? Add them for everyone.'**
  String inboxPhotoAsk(String title);

  /// The same for an event that started before 5 PM, or had no time. No board draws it. Photos piece 2, Part A.
  ///
  /// In en, this message translates to:
  /// **'Got photos from {title} yesterday? Add them for everyone.'**
  String inboxPhotoAskDay(String title);

  /// Push, the morning after an event in a group with Rounds+: the title is the event's (V2PhotosPush: Bonfire night). Photos piece 2, Part A.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushPhotoAskTitle(String title);

  /// Push: the event's chat asks for photos (V2PhotosPush). Tapping it opens the chat. Photos piece 2, Part A.
  ///
  /// In en, this message translates to:
  /// **'Got photos from last night? Add them for everyone.'**
  String get pushPhotoAskBody;

  /// The same for an event that started before 5 PM, or had no time: the event's title. Photos piece 2, Part A.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String pushPhotoAskDayTitle(String title);

  /// The same for an event that started before 5 PM, or had no time. No board draws it. Photos piece 2, Part A.
  ///
  /// In en, this message translates to:
  /// **'Got photos from yesterday? Add them for everyone.'**
  String get pushPhotoAskDayBody;

  /// The top bar's button on the page that picks a collage's photos (V2CollagePick): on to laying them out. Off until one is picked.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get collageNext;

  /// Over the photos to pick from (V2CollagePick). {limit} is six.
  ///
  /// In en, this message translates to:
  /// **'{count} of {limit} picked'**
  String collagePicked(int count, int limit);

  /// The same line once six are picked and the rest have to wait (V2CollagePickFull).
  ///
  /// In en, this message translates to:
  /// **'{count} of {limit} picked. Tap one to swap it out.'**
  String collagePickedAll(int count, int limit);

  /// What a screen reader hears for a picked photo: whose it is (photosEventPhoto and the two after it) and its place in the collage.
  ///
  /// In en, this message translates to:
  /// **'{photo}, number {number}'**
  String collagePhotoPicked(String photo, int number);

  /// Beside the back arrow on the page that lays a collage out, back to picking its photos (V2CollageGrid).
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get collageBack;

  /// What a screen reader hears for the three layouts under a collage, as one group (V2CollageGrid).
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get collageLayouts;

  /// A collage layout: even rows (V2CollageGrid).
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get collageLayoutGrid;

  /// A collage layout: the first photo picked is the big one (V2CollageBig).
  ///
  /// In en, this message translates to:
  /// **'Big one'**
  String get collageLayoutBig;

  /// A collage layout: leaning prints with a white edge (V2CollagePrints).
  ///
  /// In en, this message translates to:
  /// **'Prints'**
  String get collageLayoutPrints;

  /// The event's day on a collage, under its name (V2CollageGrid, “October 17, 2026”).
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String collageDay(DateTime day);

  /// What a screen reader hears for the collage itself.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Collage of 1 photo from {event}} other{Collage of {count} photos from {event}}}'**
  String collageLabel(int count, String event);

  /// The main button under a collage: opens the phone's own share sheet with it (V2CollageGrid, V2CollageShare).
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get collageShare;

  /// On that button while the picture to share is being made.
  ///
  /// In en, this message translates to:
  /// **'Making it…'**
  String get collageMaking;

  /// The shared picture's name, which the phone's share sheet shows and a saved copy keeps (V2CollageShare, “Bonfire night collage”).
  ///
  /// In en, this message translates to:
  /// **'{event} collage'**
  String collageFileName(String event);

  /// A toast with Try again, when one of the photos couldn't be read or the picture couldn't be made or shared.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t make the collage. Check your connection and try again.'**
  String get collageFailed;

  /// The line under Event cover on the new and edit event screens (V2CreateCover). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'On Home and the event.'**
  String get eventCoverRowNote;

  /// The small button on the Event cover row while there is none (V2CreateCover). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get eventCoverAdd;

  /// The small button on the Event cover row once a picture is picked (V2CreateCovered, V2EditCovered). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get eventCoverChange;

  /// The line under Event cover in the host's menu (V2EventMenuUpcoming). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'A picture for Home and the event'**
  String get eventCoverMenuNote;

  /// The line under the event's name in the host's menu on a past event (V2EventMenuPast: Sat, Oct 17 · You hosted). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'{day} · You hosted'**
  String eventCoverPastMenuLine(DateTime day);

  /// The line under Event cover in the host's menu on a past event (V2EventMenuPast). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'Pick the photo on top'**
  String get eventCoverPastMenuNote;

  /// The host's menu on a past event: starts a collage of its photos (V2EventMenuPast). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'Make a collage'**
  String get eventCoverMakeCollage;

  /// The Event cover menu: a photo from the phone's own library (V2CoverChange). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'Choose from your phone'**
  String get eventCoverChoosePhone;

  /// The Event cover menu: one of the photos already on the event (V2CoverChange). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'Use a photo from this event'**
  String get eventCoverChooseEvent;

  /// The Event cover menu: takes the cover off the event (V2CoverChange, V2FreeCoverChange). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'Remove cover'**
  String get eventCoverRemove;

  /// The line under Remove cover while the event has a Photos page (V2CoverChange). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'The photo stays in Photos'**
  String get eventCoverRemoveNote;

  /// The toast after a cover is removed in a group with no Photos page. Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'Cover removed.'**
  String get eventCoverRemoved;

  /// The toast after a cover is removed (V2CoverRemoved). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'Cover removed. The photo stays in Photos.'**
  String get eventCoverRemovedStays;

  /// The toast when a cover couldn't be set or removed, with Retry. Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'The cover didn’t change. Check your connection and try again.'**
  String get eventCoverChangeFailed;

  /// The top bar of picking a cover from the event's photos: keeps the pick (V2CoverPick). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get eventCoverDone;

  /// Over the photos to pick a cover from (V2CoverPick). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'Everyone in the event sees it.'**
  String get eventCoverPickNote;

  /// Beside that line: picks no photo, so the event has no cover (V2CoverPick). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'No cover'**
  String get eventCoverNone;

  /// In place of the day under the event's name while it is on (V2CoverFromEvent: Today · 8 going). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get eventCoverPickToday;

  /// Picking a cover: what a screen reader says for each photo. Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'Photo {position} of {count}'**
  String eventCoverPhotoLabel(int position, int count);

  /// What a screen reader hears for the small ring on a cover on its way up (V2CoverUploading). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'The cover is uploading'**
  String get eventCoverUploading;

  /// On the picture at the top of the event when a new cover didn't go up (V2CoverFailed). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'The cover didn’t upload'**
  String get eventCoverUploadFailed;

  /// Under that line (V2CoverFailed). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'Only you see this.'**
  String get eventCoverUploadFailedNote;

  /// Sends the cover that failed again (V2CoverFailed). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get eventCoverTryAgain;

  /// The host's menu on an open photo (V2PhotoMenuCover). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'Make it the event cover'**
  String get eventCoverMake;

  /// The host's menu on the photo that is the cover (V2PhotoMenuCovered). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'Stop using as cover'**
  String get eventCoverStop;

  /// Under the title of the menu of the photo that is the cover (V2PhotoMenuCovered). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'The event cover'**
  String get eventCoverIs;

  /// Under Remove photo in the menu of the photo that is the cover (V2PhotoMenuCovered). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'The event loses its cover too'**
  String get eventCoverGoesToo;

  /// The toast after a photo becomes the cover, where its event isn't on the screen to show it. Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'It’s the event cover now.'**
  String get eventCoverMade;

  /// Home: the heading over the group's last event, for the week after it (V2HomeCover), when it was on the weekend before. Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'Last weekend'**
  String get eventCoverLastWeekend;

  /// The same, while its weekend is still going. Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'This weekend'**
  String get eventCoverThisWeekend;

  /// The same, for an event on a weekday. Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'This past week'**
  String get eventCoverPastWeek;

  /// Beside that heading: opens the event's Photos page (V2HomeCover). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'See photos'**
  String get eventCoverSeePhotos;

  /// After how many went, on a past event's card and on Home's Last weekend (V2EventsPastCover: 8 went · 24 photos). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo} other{{count} photos}}'**
  String eventCoverPhotoCount(int count);

  /// On the tile of the photo that is the event's cover, on its Photos page before the event is over (V2EventCoverUpcomingPhotos). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'Cover'**
  String get eventCoverMark;

  /// In place of Up next on Home while the event is on (V2HomeOnNow). Photos piece 2, Part C.
  ///
  /// In en, this message translates to:
  /// **'On now'**
  String get eventCoverOnNow;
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
