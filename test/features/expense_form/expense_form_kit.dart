import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/app.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/navigation/app_router.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/expense_form/expense_form_screen.dart';
import 'package:rounds/features/expense_form/split_tile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_circles_repository.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_events_repository.dart';
import '../../support/fake_id_maker.dart';
import '../../support/fake_limits_repository.dart';
import '../../support/fake_money_repository.dart';
import '../../support/fake_online_status.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];
final riley = testPeople[3];

/// The id the phone picks for the first new cost.
const firstNewExpenseId = 'expense-new-1';

/// The test day is Saturday, Nov 28, 2026 (`testToday`).
const friendsgivingDay = CalendarDay(2026, 11, 28);
const marioKartDay = CalendarDay(2026, 12, 3);
const pizzaNightDay = CalendarDay(2026, 11, 12);
const bonfireDay = CalendarDay(2026, 10, 17);

/// Sam signed in, all seven test people in The Usuals, and four events
/// with a day, as MvpExpenseEvent lists them: Friendsgiving today, with
/// Sam, Jordan and Alex going; Pizza + Mario Kart next Thursday; Pizza
/// night two weeks ago, which Jordan and Riley went to; and Bonfire night
/// last month. A cancelled event and an open poll are there too, and are
/// never offered.
class ExpenseWorld {
  ExpenseWorld({bool online = true})
    : auth = FakeAuth.signedInAs(sam),
      clock = FakeClock(testToday),
      limits = FakeLimitsRepository(),
      ids = FakeIdMaker([firstNewExpenseId]),
      network = FakeOnlineStatus(online: online) {
    crew = FakeCrewRepository(caller: () => auth.current?.id, clock: clock)
      ..addGroup(
        name: 'The Usuals',
        members: [for (final person in testPeople) person.id],
      );
    events = FakeEventsRepository.forCrew(
      crew,
      caller: () => auth.current?.id,
      clock: clock,
    );
    money = FakeMoneyRepository(me: () => auth.current?.id, now: clock.now);
    friendsgiving = _add('Friendsgiving', friendsgivingDay);
    marioKart = _add('Pizza + Mario Kart', marioKartDay);
    pizzaNight = _add('Pizza night', pizzaNightDay);
    bonfire = _add('Bonfire night', bonfireDay);
    cancelled = events.addEvent(
      groupId: groupId,
      creatorId: sam.id,
      title: 'Called off',
      start: const StartsOn(CalendarDay(2026, 12, 5)),
      cancelled: true,
    );
    for (final person in [sam, jordan, alex]) {
      events.putAnswer(friendsgiving, person.id, RsvpResponse.going);
    }
    events.putAnswer(friendsgiving, riley.id, RsvpResponse.no);
    for (final person in [jordan, riley]) {
      events.putAnswer(pizzaNight, person.id, RsvpResponse.going);
    }
    for (final id in [friendsgiving, marioKart, pizzaNight, bonfire]) {
      money.eventTitles[id] = events.eventWith(id)!.title;
    }
  }

  final FakeAuth auth;
  final FakeClock clock;
  final FakeLimitsRepository limits;
  final FakeIdMaker ids;
  final FakeOnlineStatus network;
  late final FakeCrewRepository crew;
  late final FakeEventsRepository events;
  late final FakeMoneyRepository money;

  /// Sam's circles, by group id: none unless a test adds some.
  final circles = FakeCirclesRepository();
  late final String friendsgiving;
  late final String marioKart;
  late final String pizzaNight;
  late final String bonfire;
  late final String cancelled;

  String get groupId => crew.groupOf(sam.id)!;

  String _add(String title, CalendarDay day) => events.addEvent(
    groupId: groupId,
    creatorId: sam.id,
    title: title,
    start: StartsOn(day),
  );

  /// Pumps the app on the Money tab, signed in as Sam, on [phone] at
  /// [textScale].
  Future<void> pump(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
  }) async {
    await pumpApp(
      tester,
      auth: auth,
      crew: crew,
      events: events,
      circles: circles,
      limits: limits,
      clock: clock,
      ids: ids,
      money: money,
      online: network,
      phone: phone,
      textScale: textScale,
    );
    routerOf(tester).go(AppRoutes.money);
    await tester.pumpAndSettle();
  }
}

/// No one has been asked for pay links on this phone yet.
void freshPhone([Map<String, Object> saved = const {}]) =>
    SharedPreferences.setMockInitialValues(saved);

/// The app's router.
GoRouter routerOf(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(App)),
).read(routerProvider);

/// Opens Add expense over the Money tab, as its "+" does, or from an
/// event's page with [eventId] filled in.
Future<void> openAdd(WidgetTester tester, {String? eventId}) async {
  routerOf(tester).push(AppRoutes.newExpense(eventId: eventId));
  await tester.pumpAndSettle();
}

/// Opens Change expense for [expenseId] over its Expense screen in the
/// Money tab, as its payer's Change does.
Future<void> openChange(WidgetTester tester, String expenseId) async {
  routerOf(tester).push(AppRoutes.expenseOn(AppRoutes.money, expenseId));
  await tester.pumpAndSettle();
  routerOf(tester).push(AppRoutes.editExpense(expenseId));
  await tester.pumpAndSettle();
}

Finder get formScreen => find.byType(ExpenseFormScreen);

/// The one real field of the amount, unseen over "You paid".
Finder get amountField => find.descendant(
  of: formScreen,
  matching: find.byWidgetPredicate(
    (widget) =>
        widget is EditableText &&
        widget.keyboardType ==
            const TextInputType.numberWithOptions(decimal: true),
  ),
);

Finder get noteField => find.descendant(
  of: find.widgetWithText(AppTextField, strings.expenseFormNoteLabel),
  matching: find.byType(EditableText),
);

Finder get eventRow =>
    find.widgetWithText(AppListRow, strings.expenseFormEventLabel);

/// Add expense, or Save changes: the form's one button.
Finder get mainButton =>
    find.descendant(of: formScreen, matching: find.byType(AppButton));

/// The split tile that says [label].
Finder tileOf(String label) => find.widgetWithText(SplitTile, label);

/// Scrolls the form until its main button is built and in view: at the
/// largest text on a small phone it goes after the parts, and scrolls with
/// them (`PinnedActionBody`).
Future<void> showMainButton(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    mainButton,
    AppSpacing.space8,
    scrollable: find
        .descendant(of: formScreen, matching: find.byType(Scrollable))
        .first,
  );
  await tester.pumpAndSettle();
}

/// Taps Add expense, or Save changes, once it is in view.
Future<void> tapMain(WidgetTester tester) async {
  await showMainButton(tester);
  await tester.tap(mainButton);
  await tester.pumpAndSettle();
}

bool picked(WidgetTester tester, String label) =>
    tester.widget<SplitTile>(tileOf(label)).picked;

bool mainButtonEnabled(WidgetTester tester) =>
    tester.widget<AppButton>(mainButton).onPressed != null;

/// Types [text] as the amount on the phone's number keyboard.
Future<void> typeAmount(WidgetTester tester, String text) async {
  await tester.showKeyboard(amountField);
  await tester.enterText(amountField, text);
  await tester.pump();
}

Future<void> typeNote(WidgetTester tester, String text) async {
  await tester.ensureVisible(noteField);
  await tester.enterText(noteField, text);
  await tester.pump();
}

/// Taps [finder], once it is scrolled into view, and lets it settle.
Future<void> tapShown(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Picks [title] in the Which event? sheet, opened from the Event row.
Future<void> pickEvent(WidgetTester tester, String title) async {
  await tapShown(tester, eventRow);
  await tapShown(tester, find.text(title));
}

/// Fills in $96 for groceries at Friendsgiving.
Future<void> fillIn(WidgetTester tester, ExpenseWorld world) async {
  await typeAmount(tester, '96');
  await typeNote(tester, 'Groceries');
  await pickEvent(tester, 'Friendsgiving');
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}
